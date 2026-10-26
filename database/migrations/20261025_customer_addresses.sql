-- Also applied idempotently by the ecommerce service on startup.
CREATE TABLE IF NOT EXISTS customer_addresses (
 id BIGSERIAL PRIMARY KEY,
 customer_id BIGINT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
 label TEXT NOT NULL,
 street TEXT NOT NULL,
 number TEXT NOT NULL,
 apartment TEXT NOT NULL DEFAULT '',
 district TEXT NOT NULL,
 city TEXT NOT NULL,
 region TEXT NOT NULL,
 reference TEXT NOT NULL DEFAULT '',
 is_default BOOLEAN NOT NULL DEFAULT false
);
CREATE UNIQUE INDEX IF NOT EXISTS customer_addresses_one_default
 ON customer_addresses(customer_id) WHERE is_default;
CREATE INDEX IF NOT EXISTS customer_addresses_owner ON customer_addresses(customer_id,id);
