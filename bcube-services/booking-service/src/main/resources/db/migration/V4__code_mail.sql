-- When the mail with the door code went out (shortly before the start); null = not yet.
ALTER TABLE bookings ADD COLUMN code_mail_sent_at timestamp(6) with time zone;
