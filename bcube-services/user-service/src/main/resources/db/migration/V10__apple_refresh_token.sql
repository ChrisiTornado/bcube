-- Sign in with Apple: Apple's refresh token (encrypted) and its client, revoked when the account is
-- deleted (App Store Review Guideline 5.1.1(v)).
ALTER TABLE users ADD COLUMN apple_refresh_token VARCHAR(1000);
ALTER TABLE users ADD COLUMN apple_client_id VARCHAR(100);
