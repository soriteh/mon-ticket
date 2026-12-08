-- Mon-ticket migration 0005
-- Transactional posting for physical ticket receipts, seller distributions,
-- returns and stock adjustments. No WiFi credentials or individual ticket codes.
-- Run only after schema.sql and migrations 0002-0004 have been applied and reviewed.

BEGIN;

-- Operations must start as drafts and enter the immutable stock ledger only
-- through the confirmation/approval functions below.
ALTER TABLE ticket_receipts ALTER COLUMN status SET DEFAULT 'draft';
ALTER TABLE distributions ALTER COLUMN status SET DEFAULT 'draft';
ALTER TABLE ticket_returns ALTER COLUMN status SET DEFAULT 'draft';

CREATE OR REPLACE FUNCTION confirm_ticket_receipt(
  p_receipt_id uuid,
  p_actor_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  r ticket_receipts%ROWTYPE;
  item record;
BEGIN
  SELECT * INTO r FROM ticket_receipts WHERE id = p_receipt_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Réception introuvable' USING ERRCODE = 'P0002'; END IF;
  IF r.status <> 'draft' THEN RAISE EXCEPTION 'Seule une réception en brouillon peut être confirmée'; END IF;

  IF NOT EXISTS (SELECT 1 FROM parties WHERE id = r.supplier_receiver_id AND party_type = 'supplier_receiver' AND is_active)
     OR NOT EXISTS (SELECT 1 FROM parties WHERE id = r.distributor_id AND party_type = 'distributor' AND is_active) THEN
    RAISE EXCEPTION 'Le fournisseur-receveur ou le distributeur est invalide/inactif';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM ticket_receipt_items WHERE receipt_id = r.id) THEN
    RAISE EXCEPTION 'Une réception doit contenir au moins une ligne';
  END IF;

  UPDATE ticket_receipts
  SET status = 'confirmed'
  WHERE id = r.id;

  FOR item IN
    SELECT ticket_type_id, quantity
    FROM ticket_receipt_items
    WHERE receipt_id = r.id
    ORDER BY ticket_type_id
  LOOP
    INSERT INTO stock_movements (
      ticket_type_id, party_id, movement_type, quantity,
      source_table, source_id, created_by, note
    ) VALUES (
      item.ticket_type_id, r.distributor_id, 'receipt_in', item.quantity,
      'ticket_receipts', r.id, COALESCE(p_actor_id, r.created_by), 'Réception ' || r.reference
    );
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION confirm_ticket_distribution(
  p_distribution_id uuid,
  p_actor_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  d distributions%ROWTYPE;
  item record;
BEGIN
  SELECT * INTO d FROM distributions WHERE id = p_distribution_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Bordereau de distribution introuvable' USING ERRCODE = 'P0002'; END IF;
  IF d.status <> 'draft' THEN RAISE EXCEPTION 'Seule une distribution en brouillon peut être confirmée'; END IF;

  IF NOT EXISTS (SELECT 1 FROM parties WHERE id = d.distributor_id AND party_type = 'distributor' AND is_active)
     OR NOT EXISTS (SELECT 1 FROM parties WHERE id = d.seller_id AND party_type = 'seller' AND is_active) THEN
    RAISE EXCEPTION 'Le distributeur ou le vendeur est invalide/inactif';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM distribution_items WHERE distribution_id = d.id) THEN
    RAISE EXCEPTION 'Une distribution doit contenir au moins une ligne';
  END IF;

  -- The stock guard serializes each distributor/type bucket and rejects
  -- an allocation that would make the distributor stock negative.
  UPDATE distributions SET status = 'confirmed' WHERE id = d.id;

  FOR item IN
    SELECT ticket_type_id, quantity
    FROM distribution_items
    WHERE distribution_id = d.id
    ORDER BY ticket_type_id
  LOOP
    INSERT INTO stock_movements (
      ticket_type_id, party_id, movement_type, quantity,
      source_table, source_id, created_by, note
    ) VALUES
    (
      item.ticket_type_id, d.distributor_id, 'distribution_out', item.quantity,
      'distributions', d.id, COALESCE(p_actor_id, d.created_by), 'Sortie vers vendeur · ' || d.reference
    ),
    (
      item.ticket_type_id, d.seller_id, 'distribution_in', item.quantity,
      'distributions', d.id, COALESCE(p_actor_id, d.created_by), 'Attribution reçue · ' || d.reference
    );
  END LOOP;
END;
$$;


CREATE OR REPLACE FUNCTION submit_ticket_return(p_return_id uuid)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  r ticket_returns%ROWTYPE;
BEGIN
  SELECT * INTO r FROM ticket_returns WHERE id = p_return_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Retour introuvable' USING ERRCODE = 'P0002'; END IF;
  IF r.status <> 'draft' THEN RAISE EXCEPTION 'Seul un retour en brouillon peut être soumis'; END IF;
  IF NOT EXISTS (SELECT 1 FROM ticket_return_items WHERE return_id = r.id) THEN
    RAISE EXCEPTION 'Un retour doit contenir au moins une ligne';
  END IF;
  UPDATE ticket_returns SET status = 'submitted' WHERE id = r.id;
END;
$$;

CREATE OR REPLACE FUNCTION approve_ticket_return(
  p_return_id uuid,
  p_actor_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  r ticket_returns%ROWTYPE;
  item record;
BEGIN
  SELECT * INTO r FROM ticket_returns WHERE id = p_return_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Retour introuvable' USING ERRCODE = 'P0002'; END IF;
  IF r.status <> 'submitted' THEN RAISE EXCEPTION 'Seul un retour soumis peut être approuvé'; END IF;

  IF NOT EXISTS (SELECT 1 FROM parties WHERE id = r.seller_id AND party_type = 'seller' AND is_active)
     OR NOT EXISTS (SELECT 1 FROM parties WHERE id = r.distributor_id AND party_type = 'distributor' AND is_active) THEN
    RAISE EXCEPTION 'Le vendeur ou le distributeur est invalide/inactif';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM ticket_return_items WHERE return_id = r.id) THEN
    RAISE EXCEPTION 'Un retour doit contenir au moins une ligne';
  END IF;

  UPDATE ticket_returns
  SET status = 'approved', approved_by = p_actor_id, approved_at = now()
  WHERE id = r.id;

  FOR item IN
    SELECT ticket_type_id, quantity
    FROM ticket_return_items
    WHERE return_id = r.id
    ORDER BY ticket_type_id
  LOOP
    INSERT INTO stock_movements (
      ticket_type_id, party_id, movement_type, quantity,
      source_table, source_id, created_by, note
    ) VALUES
    (
      item.ticket_type_id, r.seller_id, 'return_out', item.quantity,
      'ticket_returns', r.id, COALESCE(p_actor_id, r.created_by), 'Retour vendeur · ' || r.reference
    ),
    (
      item.ticket_type_id, r.distributor_id, 'return_in', item.quantity,
      'ticket_returns', r.id, COALESCE(p_actor_id, r.created_by), 'Retour reçu · ' || r.reference
    );
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION approve_stock_adjustment(
  p_adjustment_id uuid,
  p_actor_id uuid DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  a stock_adjustments%ROWTYPE;
  movement text;
BEGIN
  SELECT * INTO a FROM stock_adjustments WHERE id = p_adjustment_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Régularisation introuvable' USING ERRCODE = 'P0002'; END IF;
  IF a.status <> 'pending' THEN RAISE EXCEPTION 'Seule une régularisation en attente peut être approuvée'; END IF;
  IF NOT EXISTS (SELECT 1 FROM parties WHERE id = a.party_id AND is_active) THEN
    RAISE EXCEPTION 'Partenaire invalide ou inactif';
  END IF;

  movement := CASE a.direction WHEN 'in' THEN 'adjustment_in' ELSE 'adjustment_out' END;
  UPDATE stock_adjustments
  SET status = 'approved', approved_by = p_actor_id, approved_at = now()
  WHERE id = a.id;

  INSERT INTO stock_movements (
    ticket_type_id, party_id, movement_type, quantity,
    source_table, source_id, created_by, note
  ) VALUES (
    a.ticket_type_id, a.party_id, movement, a.quantity,
    'stock_adjustments', a.id, COALESCE(p_actor_id, a.created_by), a.reason
  );
END;
$$;

-- Child rows cannot be altered after the parent operation leaves draft state.
CREATE OR REPLACE FUNCTION guard_receipt_item_draft()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE parent_id uuid;
BEGIN
  parent_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.receipt_id ELSE NEW.receipt_id END;
  IF EXISTS (SELECT 1 FROM ticket_receipts WHERE id = parent_id AND status <> 'draft') THEN
    RAISE EXCEPTION 'Les lignes d''une réception confirmée sont verrouillées';
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_receipt_item_draft ON ticket_receipt_items;
CREATE TRIGGER trg_receipt_item_draft
BEFORE INSERT OR UPDATE OR DELETE ON ticket_receipt_items
FOR EACH ROW EXECUTE FUNCTION guard_receipt_item_draft();

CREATE OR REPLACE FUNCTION guard_distribution_item_draft()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE parent_id uuid;
BEGIN
  parent_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.distribution_id ELSE NEW.distribution_id END;
  IF EXISTS (SELECT 1 FROM distributions WHERE id = parent_id AND status <> 'draft') THEN
    RAISE EXCEPTION 'Les lignes d''une distribution confirmée sont verrouillées';
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_distribution_item_draft ON distribution_items;
CREATE TRIGGER trg_distribution_item_draft
BEFORE INSERT OR UPDATE OR DELETE ON distribution_items
FOR EACH ROW EXECUTE FUNCTION guard_distribution_item_draft();

CREATE OR REPLACE FUNCTION guard_return_item_draft()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE parent_id uuid;
BEGIN
  parent_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.return_id ELSE NEW.return_id END;
  IF EXISTS (SELECT 1 FROM ticket_returns WHERE id = parent_id AND status NOT IN ('draft','submitted')) THEN
    RAISE EXCEPTION 'Les lignes d''un retour approuvé sont verrouillées';
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_return_item_draft ON ticket_return_items;
CREATE TRIGGER trg_return_item_draft
BEFORE INSERT OR UPDATE OR DELETE ON ticket_return_items
FOR EACH ROW EXECUTE FUNCTION guard_return_item_draft();

CREATE INDEX IF NOT EXISTS ticket_receipts_distributor_date_idx
  ON ticket_receipts(distributor_id, received_at DESC);
CREATE INDEX IF NOT EXISTS distributions_seller_date_idx
  ON distributions(seller_id, distributed_at DESC);

COMMIT;
