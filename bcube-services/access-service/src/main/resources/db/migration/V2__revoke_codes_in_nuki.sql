-- A code is revoked in Nuki, not only here: revoke_requested_at marks a cancelled code (no longer
-- shown), nuki_removed_at says it is gone from the lock (also for codes past their validity, so the
-- keypad's limited code list does not fill up). Rows stay as history.
ALTER TABLE access_permissions ADD COLUMN revoke_requested_at timestamp(6) with time zone;
ALTER TABLE access_permissions ADD COLUMN nuki_removed_at timestamp(6) with time zone;
CREATE INDEX access_permissions_booking_id_idx ON access_permissions (booking_id);
