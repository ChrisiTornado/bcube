-- Locks we own that are on no cube (taken off one, or its cube was deleted). Only these can be deleted.
CREATE TABLE public.spare_locks (
    smartlock_id bigint PRIMARY KEY
);
