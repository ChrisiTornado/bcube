-- 1. One Stripe customer per user: saved cards are stored at Stripe under it (never here).
CREATE TABLE public.stripe_customers (
    user_id bigint PRIMARY KEY,
    stripe_customer_id character varying(255) NOT NULL UNIQUE,
    created_at timestamp(6) with time zone NOT NULL
);

-- 2. The buyer's billing details as of the invoice (company, VAT ID, address), next to the
--    name/email snapshot of V4.
ALTER TABLE public.payments
    ADD COLUMN buyer_company character varying(100),
    ADD COLUMN buyer_vat_id character varying(20),
    ADD COLUMN buyer_street character varying(100),
    ADD COLUMN buyer_plz character varying(10),
    ADD COLUMN buyer_city character varying(60),
    ADD COLUMN buyer_country character varying(60);
