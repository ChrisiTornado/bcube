-- The company and VAT rate as of each invoice (JSON), so that changing INVOICE_* later never
-- alters an invoice already issued (§ 11 UStG). Older invoices render with the current settings.
ALTER TABLE payments ADD COLUMN invoice_seller TEXT;
