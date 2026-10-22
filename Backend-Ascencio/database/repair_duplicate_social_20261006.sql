-- One-off repair of the confirmed legacy duplicate. No provider credentials stored.
BEGIN;
LOCK TABLE customers IN SHARE ROW EXCLUSIVE MODE;
DO $$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM customers a JOIN customers b ON lower(a.email)=lower(b.email)
    WHERE a.id=11 AND b.id=17 AND a.name=b.name
      AND a.document_number=b.document_number AND a.document_number<>''
      AND coalesce(a.password_hash,'')='' AND coalesce(b.password_hash,'')<>''
      AND a.status='active' AND b.status='active'
  ) THEN RAISE EXCEPTION 'The confirmed duplicate no longer matches; aborting'; END IF;
END $$;
CREATE SCHEMA IF NOT EXISTS auth_repair_backup_20261006;
CREATE TABLE auth_repair_backup_20261006.customers AS SELECT * FROM customers WHERE id IN (11,17);
CREATE TABLE auth_repair_backup_20261006.identities AS SELECT * FROM customer_social_identities WHERE customer_id IN (11,17);
CREATE TEMP TABLE legacy_social_email ON COMMIT DROP AS SELECT google_email FROM customers WHERE id=11;
UPDATE customers SET google_email=NULL WHERE id=11;
UPDATE customers SET google_email=(SELECT google_email FROM legacy_social_email),
  first_name=coalesce(nullif(first_name,''),(SELECT first_name FROM customers WHERE id=11)),
  last_name=coalesce(nullif(last_name,''),(SELECT last_name FROM customers WHERE id=11)),
  document_type=coalesce(nullif(document_type,''),'DNI'),updated_at=now()
WHERE id=17;
UPDATE customer_social_identities SET customer_id=17 WHERE customer_id=11;
DELETE FROM customers WHERE id=11;
COMMIT;
