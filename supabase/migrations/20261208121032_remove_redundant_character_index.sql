-- The existing owner_id and created_at indexes already cover the current access paths.
drop index if exists public.characters_owner_created_at_idx;
