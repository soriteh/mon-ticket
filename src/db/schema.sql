-- Mon-ticket — PostgreSQL initial schema
-- IMPORTANT: this application manages physical ticket stock and cash operations only.
-- It MUST NOT create, generate, import, or store WiFi access codes/ticket credentials.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS app_users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name text NOT NULL,
  email text NOT NULL UNIQUE,
  role text NOT NULL CHECK (role IN ('admin','supplier_receiver','distributor','seller','accountant')),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS parties (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  party_type text NOT NULL CHECK (party_type IN ('supplier_receiver','distributor','seller')),
  display_name text NOT NULL,
  phone text,
  address text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS ticket_types (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  duration_label text,
  unit_price_gnf bigint NOT NULL CHECK (unit_price_gnf > 0),
  description text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (name, duration_label)
);

CREATE TABLE IF NOT EXISTS commission_rules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  beneficiary_type text NOT NULL CHECK (beneficiary_type IN ('supplier_receiver','seller')),
  rate numeric(5,2) NOT NULL CHECK (rate >= 0 AND rate <= 100),
  calculation_basis text NOT NULL CHECK (calculation_basis IN ('allocated_collected_amount','validated_sales_amount')),
  effective_from date NOT NULL DEFAULT CURRENT_DATE,
  effective_to date,
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid REFERENCES app_users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
CREATE UNIQUE INDEX IF NOT EXISTS commission_rules_one_active_type
  ON commission_rules(beneficiary_type) WHERE is_active = true;

CREATE TABLE IF NOT EXISTS ticket_receipts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference text NOT NULL UNIQUE,
  supplier_receiver_id uuid NOT NULL REFERENCES parties(id),
  distributor_id uuid NOT NULL REFERENCES parties(id),
  received_at timestamptz NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'confirmed' CHECK (status IN ('draft','confirmed','cancelled')),
  notes text,
  created_by uuid REFERENCES app_users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS ticket_receipt_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  receipt_id uuid NOT NULL REFERENCES ticket_receipts(id),
  ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
  quantity integer NOT NULL CHECK (quantity > 0),
  unit_price_gnf bigint NOT NULL CHECK (unit_price_gnf > 0),
  UNIQUE (receipt_id, ticket_type_id)
);

CREATE TABLE IF NOT EXISTS distributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference text NOT NULL UNIQUE,
  distributor_id uuid NOT NULL REFERENCES parties(id),
  seller_id uuid NOT NULL REFERENCES parties(id),
  distributed_at timestamptz NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'confirmed' CHECK (status IN ('draft','confirmed','cancelled')),
  notes text,
  created_by uuid REFERENCES app_users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (distributor_id <> seller_id)
);

CREATE TABLE IF NOT EXISTS distribution_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  distribution_id uuid NOT NULL REFERENCES distributions(id),
  ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
  quantity integer NOT NULL CHECK (quantity > 0),
  UNIQUE (distribution_id, ticket_type_id)
);

CREATE TABLE IF NOT EXISTS sales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference text NOT NULL UNIQUE,
  seller_id uuid NOT NULL REFERENCES parties(id),
  sold_at timestamptz NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'submitted' CHECK (status IN ('draft','submitted','validated','rejected','reversed')),
  declared_by uuid REFERENCES app_users(id),
  validated_by uuid REFERENCES app_users(id),
  validated_at timestamptz,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK ((status <> 'validated') OR (validated_at IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS sale_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sale_id uuid NOT NULL REFERENCES sales(id),
  ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
  quantity integer NOT NULL CHECK (quantity > 0),
  unit_price_gnf bigint NOT NULL CHECK (unit_price_gnf > 0),
  UNIQUE (sale_id, ticket_type_id)
);

CREATE TABLE IF NOT EXISTS payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference text NOT NULL UNIQUE,
  seller_id uuid NOT NULL REFERENCES parties(id),
  amount_gnf bigint NOT NULL CHECK (amount_gnf > 0),
  payment_method text NOT NULL CHECK (payment_method IN ('cash','mobile_money','bank_transfer','other')),
  paid_at timestamptz NOT NULL DEFAULT now(),
  received_by uuid REFERENCES app_users(id),
  status text NOT NULL DEFAULT 'confirmed' CHECK (status IN ('pending','confirmed','cancelled')),
  receipt_note text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS payment_allocations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_id uuid NOT NULL REFERENCES payments(id),
  sale_id uuid NOT NULL REFERENCES sales(id),
  allocated_amount_gnf bigint NOT NULL CHECK (allocated_amount_gnf > 0),
  allocated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (payment_id, sale_id)
);

CREATE TABLE IF NOT EXISTS commissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  beneficiary_type text NOT NULL CHECK (beneficiary_type IN ('supplier_receiver','seller')),
  beneficiary_id uuid NOT NULL REFERENCES parties(id),
  source_type text NOT NULL CHECK (source_type IN ('payment_allocation','validated_sale')),
  source_id uuid NOT NULL,
  calculation_basis text NOT NULL CHECK (calculation_basis IN ('allocated_collected_amount','validated_sales_amount')),
  base_amount_gnf bigint NOT NULL CHECK (base_amount_gnf >= 0),
  rate numeric(5,2) NOT NULL CHECK (rate >= 0 AND rate <= 100),
  commission_amount_gnf bigint NOT NULL CHECK (commission_amount_gnf >= 0),
  status text NOT NULL DEFAULT 'accrued' CHECK (status IN ('accrued','partially_paid','paid','reversed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (beneficiary_type, source_type, source_id)
);

CREATE TABLE IF NOT EXISTS commission_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  commission_id uuid NOT NULL REFERENCES commissions(id),
  amount_gnf bigint NOT NULL CHECK (amount_gnf > 0),
  paid_at timestamptz NOT NULL DEFAULT now(),
  payment_method text NOT NULL CHECK (payment_method IN ('cash','mobile_money','bank_transfer','other')),
  reference text,
  paid_by uuid REFERENCES app_users(id)
);

CREATE TABLE IF NOT EXISTS stock_movements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
  party_id uuid NOT NULL REFERENCES parties(id),
  movement_type text NOT NULL CHECK (movement_type IN ('receipt_in','distribution_out','distribution_in','sale_out','return_in','return_out','adjustment_in','adjustment_out','reversal')),
  quantity integer NOT NULL CHECK (quantity > 0),
  source_table text NOT NULL,
  source_id uuid NOT NULL,
  occurred_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES app_users(id),
  note text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (source_table, source_id, party_id, ticket_type_id, movement_type)
);
CREATE INDEX IF NOT EXISTS stock_movements_party_type_idx ON stock_movements(party_id, ticket_type_id, occurred_at);
CREATE INDEX IF NOT EXISTS sales_seller_date_idx ON sales(seller_id, sold_at);
CREATE INDEX IF NOT EXISTS payments_seller_date_idx ON payments(seller_id, paid_at);

CREATE TABLE IF NOT EXISTS audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id uuid REFERENCES app_users(id),
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id uuid,
  before_data jsonb,
  after_data jsonb,
  ip_address inet,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Default commission rules. Effective dates are stored so historical rates can be preserved.
INSERT INTO commission_rules (beneficiary_type, rate, calculation_basis, effective_from, is_active)
VALUES
  ('supplier_receiver', 50.00, 'allocated_collected_amount', CURRENT_DATE, true),
  ('seller', 5.00, 'validated_sales_amount', CURRENT_DATE, true)
ON CONFLICT DO NOTHING;

-- Production hardening still required before enabling writes:
-- 1. Transactional procedures/triggers to post stock movements only on confirmed operations.
-- 2. Enforce stock non-negativity under row/advisory locks.
-- 3. Enforce payment allocations <= payment amount and <= sale outstanding balance.
-- 4. FIFO allocation of partial payments; excess payments remain seller credit.
-- 5. Commission generation idempotency and payment ceiling validation.
-- 6. RLS/authorization policies, audit triggers, reversal workflows and integration tests.
