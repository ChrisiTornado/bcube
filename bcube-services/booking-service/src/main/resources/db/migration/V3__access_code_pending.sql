-- A paid booking whose door code could not be put on the lock yet (Nuki unreachable): it stays
-- confirmed and the code is retried in the background; the team is alerted once if it keeps failing.
ALTER TABLE bookings ADD COLUMN access_pending_since timestamp(6) with time zone;
ALTER TABLE bookings ADD COLUMN access_alert_sent_at timestamp(6) with time zone;
CREATE INDEX bookings_access_pending_idx ON bookings (access_pending_since) WHERE access_pending_since IS NOT NULL;
