-- Mon-ticket migration 0004
-- Commission payouts cannot exceed accrued commissions and are append-only.

BEGIN;

CREATE OR REPLACE FUNCTION guard_commission_payment()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  commission_row commissions%ROWTYPE;
  already_paid bigint;
BEGIN
  SELECT * INTO commission_row
  FROM commissions
  WHERE id = NEW.commission_id
  FOR UPDATE;

  IF NOT FOUND OR commission_row.status = 'reversed' THEN
    RAISE EXCEPTION 'Commission inexistante ou contrepassée'
      USING ERRCODE = '23514';
  END IF;

  SELECT COALESCE(SUM(amount_gnf), 0)
  INTO already_paid
  FROM commission_payments
  WHERE commission_id = NEW.commission_id
    AND id <> COALESCE(NEW.id, gen_random_uuid());

  IF already_paid + NEW.amount_gnf > commission_row.commission_amount_gnf THEN
    RAISE EXCEPTION 'Le règlement dépasse le montant de commission acquis'
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_commission_payment ON commission_payments;
CREATE TRIGGER trg_guard_commission_payment
BEFORE INSERT OR UPDATE OF commission_id, amount_gnf
ON commission_payments
FOR EACH ROW EXECUTE FUNCTION guard_commission_payment();

CREATE OR REPLACE FUNCTION sync_commission_payment_status()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  target_commission_id uuid;
  total_paid bigint;
  total_accrued bigint;
BEGIN
  target_commission_id := COALESCE(NEW.commission_id, OLD.commission_id);

  SELECT commission_amount_gnf
  INTO total_accrued
  FROM commissions
  WHERE id = target_commission_id
  FOR UPDATE;

  SELECT COALESCE(SUM(amount_gnf), 0)
  INTO total_paid
  FROM commission_payments
  WHERE commission_id = target_commission_id;

  UPDATE commissions
  SET status = CASE
    WHEN total_paid = 0 THEN 'accrued'
    WHEN total_paid < total_accrued THEN 'partially_paid'
    ELSE 'paid'
  END
  WHERE id = target_commission_id
    AND status <> 'reversed';

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_commission_payment_status ON commission_payments;
CREATE TRIGGER trg_sync_commission_payment_status
AFTER INSERT OR UPDATE OR DELETE ON commission_payments
FOR EACH ROW EXECUTE FUNCTION sync_commission_payment_status();

CREATE OR REPLACE FUNCTION reject_commission_payment_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  RAISE EXCEPTION 'Historique des règlements de commissions immuable : enregistrez une opération corrective'
    USING ERRCODE = '55000';
END;
$$;

DROP TRIGGER IF EXISTS trg_commission_payments_immutable ON commission_payments;
CREATE TRIGGER trg_commission_payments_immutable
BEFORE UPDATE OR DELETE ON commission_payments
FOR EACH ROW EXECUTE FUNCTION reject_commission_payment_mutation();

COMMIT;
