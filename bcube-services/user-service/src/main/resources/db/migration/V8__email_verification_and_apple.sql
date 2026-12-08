-- E-mail sign-ups confirm their address with a 6-digit code before they can book. Accounts that
-- exist already count as confirmed; Google and Apple confirm the address themselves.
ALTER TABLE users ADD COLUMN email_verified_at timestamp(6) with time zone;
UPDATE users SET email_verified_at = created_at;
ALTER TABLE users ADD COLUMN email_code_hash character varying(100);
ALTER TABLE users ADD COLUMN email_code_expires_at timestamp(6) with time zone;
ALTER TABLE users ADD COLUMN email_code_attempts integer NOT NULL DEFAULT 0;

-- Sign in with Apple.
ALTER TABLE users DROP CONSTRAINT users_auth_provider_check;
ALTER TABLE users ADD CONSTRAINT users_auth_provider_check
    CHECK (auth_provider IN ('LOCAL', 'GOOGLE', 'APPLE'));
