-- Mon-ticket migration 0003
-- Stock movements are an append-only ledger. Corrections must be compensating entries.

BEGIN;

CREATE OR REPLACE FUNCTION reject_stock_movement_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  RAISE EXCEPTION 'Le journal de stock est immuable : ajoutez un mouvement de contrepassation'
    USING ERRCODE = '55000';
END;
$$;

DROP TRIGGER IF EXISTS trg_stock_movements_immutable ON stock_movements;
CREATE TRIGGER trg_stock_movements_immutable
BEFORE UPDATE OR DELETE ON stock_movements
FOR EACH ROW EXECUTE FUNCTION reject_stock_movement_mutation();

COMMIT;
