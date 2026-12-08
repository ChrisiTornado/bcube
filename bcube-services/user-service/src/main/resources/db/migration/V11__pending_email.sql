-- A new address from the profile waits here until its code is entered; the old one stays in use.
ALTER TABLE users ADD COLUMN pending_email VARCHAR(255);
