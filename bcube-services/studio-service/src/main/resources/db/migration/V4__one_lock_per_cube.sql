-- A lock belongs to at most one cube, and a new cube has none until it is added on the lock page.
ALTER TABLE public.studios ALTER COLUMN smartlock_id DROP NOT NULL;
-- Cubes that shared a lock: the oldest keeps it.
UPDATE public.studios s SET smartlock_id = NULL
WHERE EXISTS (SELECT 1 FROM public.studios o WHERE o.smartlock_id = s.smartlock_id AND o.id < s.id);
ALTER TABLE public.studios ADD CONSTRAINT uq_studios_smartlock UNIQUE (smartlock_id);
