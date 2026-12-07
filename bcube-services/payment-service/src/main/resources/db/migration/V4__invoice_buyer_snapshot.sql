-- The buyer as on the invoice, saved when the invoice is issued: an issued invoice must not change
-- when the customer later changes their name or email, and must still be producible after the
-- account was deleted (invoices are kept for 7 years).
ALTER TABLE payments ADD COLUMN buyer_first_name character varying(255);
ALTER TABLE payments ADD COLUMN buyer_last_name character varying(255);
ALTER TABLE payments ADD COLUMN buyer_email character varying(255);
