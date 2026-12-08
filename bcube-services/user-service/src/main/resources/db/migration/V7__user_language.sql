-- The language the user last used bcube in (web/app send it as Accept-Language): emails go out
-- in it, also those sent later without a request (reminders, payment notices).
ALTER TABLE users ADD COLUMN language VARCHAR(2) NOT NULL DEFAULT 'de';
