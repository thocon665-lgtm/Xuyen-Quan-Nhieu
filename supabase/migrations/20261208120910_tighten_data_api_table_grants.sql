-- Keep the Data API surface least-privileged. RLS remains enabled on all exposed tables.
revoke all on table public.characters, public.profiles, public.player_world_state from authenticated;
revoke all on table public.characters, public.profiles, public.player_world_state from anon;
grant usage on schema public to authenticated;
grant select, insert, update, delete on table public.characters to authenticated;
grant select, update on table public.profiles to authenticated;
grant select, insert, update, delete on table public.player_world_state to authenticated;
