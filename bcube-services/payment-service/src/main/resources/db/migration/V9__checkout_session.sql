-- Payment on Stripe's hosted page (Checkout): the session, until its payment or card check is known.
ALTER TABLE payments ADD COLUMN stripe_checkout_session_id VARCHAR(255);
