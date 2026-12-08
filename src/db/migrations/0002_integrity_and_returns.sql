-- Mon-ticket migration 0002
-- Adds return records, stock balance view and transactional integrity checks.
-- No WiFi ticket credentials or individual ticket identifiers are stored.

BEGIN;

CREATE TABLE IF NOT EXISTS ticket_returns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference text NOT NULL UNIQUE,
  seller_id uuid NOT NULL REFERENCES parties(id),
  distributor_id uuid NOT NULL REFERENCES parties(id),
  status text NOT NULL DEFAULT 'submitted'
    CHECK (status IN ('draft', 'submitted', 'approved', 'rejected', 'reversed')),
  returned_at timestamptz NOT NULL DEFAULT now(),
  reason text,
  created_by uuid REFERENCES app_users(id),
  approved_by uuid REFERENCES app_users(id),
  approved_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (seller_id <> distributor_id),
  CHECK (status <> 'approved' OR approved_at IS NOT NULL)
);

CREATE TABLE IF NOT EXISTS ticket_return_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  return_id uuid NOT NULL REFERENCES ticket_returns(id),
  ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
  quantity integer NOT NULL CHECK (quantity > 0),
  UNIQUE (return_id, ticket_type_id)
);

CREATE TABLE IF NOT EXISTS seller_credits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id uuid NOT NULL REFERENCES parties(id),
  source_payment_id uuid NOT NULL REFERENCES payments(id),
  original_amount_gnf bigint NOT NULL CHECK (original_amount_gnf > 0),
  remaining_amount_gnf bigint NOT NULL CHECK (remaining_amount_gnf >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (source_payment_id)
);

CREATE TABLE IF NOT EXISTS stock_adjustments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference text NOT NULL UNIQUE,
  party_id uuid NOT NULL REFERENCES parties(id),
  ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
  direction text NOT NULL CHECK (direction IN ('in', 'out')),
  quantity integer NOT NULL CHECK (quantity > 0),
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'reversed')),
  created_by uuid REFERENCES app_users(id),
  approved_by uuid REFERENCES app_users(id),
  approved_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (status <> 'approved' OR approved_at IS NOT NULL)
);

-- Stock source of truth. Positive movements add physical quantities; negative movements remove them.
CREATE OR REPLACE VIEW v_party_stock AS
SELECT
  sm.party_id,
  p.party_type,
  sm.ticket_type_id,
  tt.name AS ticket_type_name,
  tt.duration_label,
  SUM(
    CASE sm.movement_type
      WHEN 'receipt_in' THEN sm.quantity
      WHEN 'distribution_in' THEN sm.quantity
      WHEN 'return_in' THEN sm.quantity
      WHEN 'adjustment_in' THEN sm.quantity
      WHEN 'distribution_out' THEN -sm.quantity
      WHEN 'sale_out' THEN -sm.quantity
      WHEN 'return_out' THEN -sm.quantity
      WHEN 'adjustment_out' THEN -sm.quantity
      ELSE 0
    END
  )::bigint AS quantity_on_hand
FROM stock_movements sm
JOIN parties p ON p.id = sm.party_id
JOIN ticket_types tt ON tt.id = sm.ticket_type_id
GROUP BY sm.party_id, p.party_type, sm.ticket_type_id, tt.name, tt.duration_label;

CREATE OR REPLACE FUNCTION guard_stock_movement()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  current_quantity bigint;
  delta bigint;
BEGIN
  -- Serialize updates to the same party/type stock bucket.
  PERFORM pg_advisory_xact_lock(hashtextextended(NEW.party_id::text || ':' || NEW.ticket_type_id::text, 0));

  delta := CASE NEW.movement_type
    WHEN 'receipt_in' THEN NEW.quantity
    WHEN 'distribution_in' THEN NEW.quantity
    WHEN 'return_in' THEN NEW.quantity
    WHEN 'adjustment_in' THEN NEW.quantity
    WHEN 'distribution_out' THEN -NEW.quantity
    WHEN 'sale_out' THEN -NEW.quantity
    WHEN 'return_out' THEN -NEW.quantity
    WHEN 'adjustment_out' THEN -NEW.quantity
    ELSE 0
  END;

  SELECT COALESCE(SUM(
    CASE movement_type
      WHEN 'receipt_in' THEN quantity
      WHEN 'distribution_in' THEN quantity
      WHEN 'return_in' THEN quantity
      WHEN 'adjustment_in' THEN quantity
      WHEN 'distribution_out' THEN -quantity
      WHEN 'sale_out' THEN -quantity
      WHEN 'return_out' THEN -quantity
      WHEN 'adjustment_out' THEN -quantity
      ELSE 0
    END
  ), 0)
  INTO current_quantity
  FROM stock_movements
  WHERE party_id = NEW.party_id AND ticket_type_id = NEW.ticket_type_id;

  IF current_quantity + delta < 0 THEN
    RAISE EXCEPTION 'Stock insuffisant pour le partenaire %, type de ticket % (disponible %, mouvement %)',
      NEW.party_id, NEW.ticket_type_id, current_quantity, NEW.quantity
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_stock_movement ON stock_movements;
CREATE TRIGGER trg_guard_stock_movement
BEFORE INSERT ON stock_movements
FOR EACH ROW EXECUTE FUNCTION guard_stock_movement();

-- A payment can only be allocated to validated sales belonging to the same seller.
-- The sum of allocations cannot exceed either the confirmed payment or the sale value.
CREATE OR REPLACE FUNCTION guard_payment_allocation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  payment_row payments%ROWTYPE;
  sale_row sales%ROWTYPE;
  payment_allocated bigint;
  sale_total bigint;
  sale_allocated bigint;
BEGIN
  SELECT * INTO payment_row
  FROM payments
  WHERE id = NEW.payment_id
  FOR UPDATE;

  IF NOT FOUND OR payment_row.status <> 'confirmed' THEN
    RAISE EXCEPTION 'Le versement doit être confirmé avant affectation'
      USING ERRCODE = '23514';
  END IF;

  SELECT * INTO sale_row
  FROM sales
  WHERE id = NEW.sale_id
  FOR UPDATE;

  IF NOT FOUND OR sale_row.status <> 'validated' THEN
    RAISE EXCEPTION 'Le versement ne peut être affecté qu'à une vente validée'
      USING ERRCODE = '23514';
  END IF;

  IF payment_row.seller_id <> sale_row.seller_id THEN
    RAISE EXCEPTION 'Le vendeur du versement ne correspond pas au vendeur de la vente'
      USING ERRCODE = '23514';
  END IF;

  SELECT COALESCE(SUM(allocated_amount_gnf), 0)
  INTO payment_allocated
  FROM payment_allocations
  WHERE payment_id = NEW.payment_id AND id <> COALESCE(NEW.id, gen_random_uuid());

  IF payment_allocated + NEW.allocated_amount_gnf > payment_row.amount_gnf THEN
    RAISE EXCEPTION 'Le total affecté dépasse le montant du versement'
      USING ERRCODE = '23514';
  END IF;

  SELECT COALESCE(SUM(quantity::bigint * unit_price_gnf), 0)
  INTO sale_total
  FROM sale_items
  WHERE sale_id = NEW.sale_id;

  SELECT COALESCE(SUM(allocated_amount_gnf), 0)
  INTO sale_allocated
  FROM payment_allocations
  WHERE sale_id = NEW.sale_id AND id <> COALESCE(NEW.id, gen_random_uuid());

  IF sale_allocated + NEW.allocated_amount_gnf > sale_total THEN
    RAISE EXCEPTION 'Le total affecté dépasse le chiffre d''affaires de la vente'
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_payment_allocation ON payment_allocations;
CREATE TRIGGER trg_guard_payment_allocation
BEFORE INSERT OR UPDATE OF payment_id, sale_id, allocated_amount_gnf
ON payment_allocations
FOR EACH ROW EXECUTE FUNCTION guard_payment_allocation();

CREATE INDEX IF NOT EXISTS ticket_returns_seller_date_idx
  ON ticket_returns(seller_id, returned_at DESC);
CREATE INDEX IF NOT EXISTS stock_adjustments_party_status_idx
  ON stock_adjustments(party_id, status);

COMMIT;

-- Important: application services must post the related stock_movements and business
-- records in the SAME database transaction. FIFO allocation, commission accrual,
-- return approval, transfer approval, RLS and reversal routines are separate next steps.
