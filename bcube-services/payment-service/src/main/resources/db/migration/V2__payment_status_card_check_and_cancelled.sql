-- The baseline's check was taken before REQUIRES_CARD_VERIFICATION existed: a welcome-voucher card
-- check could not be saved. CANCELLED: an unpaid booking that expired or was left.
ALTER TABLE payments DROP CONSTRAINT payments_status_check;
ALTER TABLE payments ADD CONSTRAINT payments_status_check CHECK (status IN (
    'PENDING', 'REQUIRES_PAYMENT', 'REQUIRES_CARD_VERIFICATION', 'SUCCEEDED', 'FAILED', 'FREE',
    'REFUNDED', 'PARTIALLY_REFUNDED', 'CANCELLED'
));
