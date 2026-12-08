-- The address is part of the profile (asked at registration, editable in the profile) and is
-- the one on the invoice; company and VAT ID are not asked for.
ALTER TABLE users RENAME COLUMN billing_street TO street;
ALTER TABLE users RENAME COLUMN billing_plz TO plz;
ALTER TABLE users RENAME COLUMN billing_city TO city;
ALTER TABLE users RENAME COLUMN billing_country TO country;
ALTER TABLE users DROP COLUMN billing_company;
ALTER TABLE users DROP COLUMN billing_vat_id;
