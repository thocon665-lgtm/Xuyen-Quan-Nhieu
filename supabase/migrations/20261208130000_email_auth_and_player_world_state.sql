-- Email/password accounts and per-user palace state.
-- Keep existing character ownership policies; tighten them to initplan-friendly auth.uid() calls.

create table if not exists public.player_world_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  custom_manors jsonb not null default '[]'::jsonb,
  palace_custom_plots jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  constraint player_world_state_custom_manors_is_array check (jsonb_typeof(custom_manors) = 'array'),
  constraint player_world_state_plots_is_object check (jsonb_typeof(palace_custom_plots) = 'object')
);

alter table public.player_world_state enable row level security;

drop policy if exists "Players can read own world state" on public.player_world_state;
create policy "Players can read own world state"
  on public.player_world_state for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Players can create own world state" on public.player_world_state;
create policy "Players can create own world state"
  on public.player_world_state for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Players can update own world state" on public.player_world_state;
create policy "Players can update own world state"
  on public.player_world_state for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Players can delete own world state" on public.player_world_state;
create policy "Players can delete own world state"
  on public.player_world_state for delete to authenticated
  using ((select auth.uid()) = user_id);

-- Expose only the required tables to the Data API for signed-in users.
grant usage on schema public to authenticated;
revoke all on table public.characters, public.profiles, public.player_world_state from anon;
grant select, insert, update, delete on table public.characters to authenticated;
grant select, update on table public.profiles to authenticated;
grant select, insert, update, delete on table public.player_world_state to authenticated;

-- Character rows remain visible only when public or owned, and mutable only by owner.
drop policy if exists "Members can delete own characters" on public.characters;
create policy "Members can delete own characters"
  on public.characters for delete to authenticated
  using ((select auth.uid()) = owner_id);

drop policy if exists "Members can create own characters" on public.characters;
create policy "Members can create own characters"
  on public.characters for insert to authenticated
  with check ((select auth.uid()) = owner_id);

drop policy if exists "View accessible characters" on public.characters;
create policy "View accessible characters"
  on public.characters for select to authenticated
  using (is_public = true or (select auth.uid()) = owner_id);

drop policy if exists "Members can edit own characters" on public.characters;
create policy "Members can edit own characters"
  on public.characters for update to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

drop policy if exists "Members can view profiles" on public.profiles;
create policy "Members can view profiles"
  on public.profiles for select to authenticated
  using (true);

drop policy if exists "Members can update own profile" on public.profiles;
create policy "Members can update own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create index if not exists characters_owner_created_at_idx
  on public.characters (owner_id, created_at desc);

-- Realtime is used for shared character roster updates and per-user world state.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'player_world_state'
  ) then
    alter publication supabase_realtime add table public.player_world_state;
  end if;
end
$$;

-- These SECURITY DEFINER functions are internal trigger/event-trigger entry points,
-- not callable client RPC endpoints. Existing triggers remain attached.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
