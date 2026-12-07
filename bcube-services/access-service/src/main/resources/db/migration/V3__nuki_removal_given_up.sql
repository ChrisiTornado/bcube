-- A code that still could not be removed from its lock 7 days after it should have been is no
-- longer retried (logged once as an error instead of a warning every few minutes).
ALTER TABLE access_permissions ADD COLUMN nuki_removal_given_up_at timestamp(6) with time zone;
