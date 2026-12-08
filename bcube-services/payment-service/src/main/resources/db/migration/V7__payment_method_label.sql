-- How a payment was made (card brand + last digits, or Apple/Google Pay), shown on the invoice.
ALTER TABLE payments ADD COLUMN payment_method_label character varying(80);
