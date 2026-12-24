-- When the door code was first entered (from the lock's log).
ALTER TABLE bookings ADD COLUMN door_entry_at timestamp(6) with time zone;
-- Invoices are issued after the check-out. What is over already got its invoice at payment time.
ALTER TABLE bookings ADD COLUMN invoiced_at timestamp(6) with time zone;
UPDATE bookings SET invoiced_at = now() WHERE status IN ('DONE', 'CANCELLED', 'FAILED');
