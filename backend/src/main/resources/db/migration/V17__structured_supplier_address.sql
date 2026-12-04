-- Endereço estruturado para fornecedores e clientes, mantendo address como compatibilidade.
ALTER TABLE party
    ADD COLUMN IF NOT EXISTS address_street VARCHAR(160),
    ADD COLUMN IF NOT EXISTS address_number VARCHAR(30),
    ADD COLUMN IF NOT EXISTS address_district VARCHAR(120),
    ADD COLUMN IF NOT EXISTS postal_code VARCHAR(12),
    ADD COLUMN IF NOT EXISTS state CHAR(2);

CREATE INDEX IF NOT EXISTS party_supplier_city_idx
    ON party (store_id, lower(city)) WHERE kind = 'SUPPLIER';

CREATE INDEX IF NOT EXISTS party_supplier_brands_idx
    ON party (store_id, lower(brands)) WHERE kind = 'SUPPLIER';
