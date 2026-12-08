-- Invoices carry the buyer's name and address only; company and VAT ID are not asked for.
ALTER TABLE payments DROP COLUMN buyer_company;
ALTER TABLE payments DROP COLUMN buyer_vat_id;
