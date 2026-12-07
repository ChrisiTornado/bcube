-- One account per email address, whatever its case. The application checks first; this closes the
-- gap of two registrations at the same moment. Fails if such duplicates already exist: merge or
-- rename one of them, then start again.
CREATE UNIQUE INDEX users_email_lower_key ON users (lower(email));
