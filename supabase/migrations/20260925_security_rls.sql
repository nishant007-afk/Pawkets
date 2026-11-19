-- ============================================================================
-- PAWKETS / HABIT PET: DATABASE HARDENING & ROW LEVEL SECURITY (RLS)
-- ============================================================================
-- The app authenticates with its own local credentials and talks to Supabase
-- with the public anon key - Supabase Auth (auth.uid()) is NEVER populated.
-- Previous policies of the shape `id = COALESCE(auth.uid(), id)` were therefore
-- always true and let any anon client read or overwrite every row.
--
-- This migration replaces predicate-based RLS with ownership-gated RPCs:
--
--   * A per-account `owner_secret` is derived on device from the user's
--     password (email accounts) or generated randomly at sign-in (Google).
--   * The server stores only bcrypt(owner_hash) in `public.app_owners`.
--   * Every read/write RPC verifies the secret server-side before touching
--     data. Table access itself is revoked from anon/authenticated entirely
--     (user_backups) or limited to public SELECT (leaderboard_entries).
--
-- Apply with: supabase db push (or run in the SQL editor).
-- ============================================================================

create extension if not exists pgcrypto with schema extensions;

-- ----------------------------------------------------------------------------
-- 1. OWNER REGISTRY
-- ----------------------------------------------------------------------------
create table if not exists public.app_owners (
    id text primary key,
    owner_hash text not null,
    created_at timestamptz not null default timezone('utc', now())
);

alter table public.app_owners enable row level security;

drop policy if exists "No direct access to owner registry" on public.app_owners;
-- RLS enabled with no policies: direct table access is denied to everyone.
-- Only the SECURITY DEFINER functions below may touch it.

-- ----------------------------------------------------------------------------
-- 2. LEADERBOARD (public read, ownership-gated write)
-- ----------------------------------------------------------------------------
create table if not exists public.leaderboard_entries (
    id text primary key,
    username text not null,
    country text default 'NP',
    pet_name text default 'Pet',
    pet_species text default 'redPanda',
    pet_level integer default 1 check (pet_level >= 1 and pet_level <= 100),
    weekly_xp integer default 0 check (weekly_xp >= 0),
    rank_tier text default 'bronze',
    updated_at timestamptz not null default timezone('utc', now())
);

alter table public.leaderboard_entries enable row level security;

drop policy if exists "Public leaderboard entries are viewable by everyone"
    on public.leaderboard_entries;
drop policy if exists "Users can insert their own leaderboard entry"
    on public.leaderboard_entries;
drop policy if exists "Users can update their own leaderboard entry"
    on public.leaderboard_entries;
drop policy if exists "Users can delete their own leaderboard entry"
    on public.leaderboard_entries;

create policy "Public leaderboard entries are viewable by everyone"
    on public.leaderboard_entries for select to anon, authenticated
    using (true);

revoke insert, update, delete on public.leaderboard_entries from anon, authenticated;
revoke all on public.leaderboard_entries from public;

-- ----------------------------------------------------------------------------
-- 3. USER BACKUPS (fully private - RPC access only)
-- ----------------------------------------------------------------------------
create table if not exists public.user_backups (
    user_id text primary key,
    profile_data jsonb not null,
    pet_data jsonb not null,
    habits_data jsonb not null,
    updated_at timestamptz not null default timezone('utc', now())
);

alter table public.user_backups enable row level security;

drop policy if exists "Users can view their own backup" on public.user_backups;
drop policy if exists "Users can insert their own backup" on public.user_backups;
drop policy if exists "Users can update their own backup" on public.user_backups;
drop policy if exists "Users can delete their own backup" on public.user_backups;
-- RLS enabled with NO policies: direct reads/writes of backups are denied.
revoke all on public.user_backups from anon, authenticated, public;

create index if not exists idx_leaderboard_weekly_xp
    on public.leaderboard_entries (weekly_xp desc);

-- ----------------------------------------------------------------------------
-- 4. HELPERS
-- ----------------------------------------------------------------------------
-- Ownership check: bcrypt-verify the presented secret against the stored hash.
create or replace function public._owner_ok(p_id text, p_secret text)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
    v_hash text;
begin
    if p_secret is null or length(p_secret) < 16 then
        return false;
    end if;
    select owner_hash into v_hash from app_owners where id = p_id;
    if v_hash is null then
        return false;
    end if;
    return extensions.crypt(p_secret, v_hash) = v_hash;
end;
$$;

-- Claims ownership on first write. Returns true when the caller may write:
-- either no owner exists yet (first writer wins) or the secret matches.
create or replace function public._claim_owner(p_id text, p_secret text)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
    v_hash text;
begin
    if p_secret is null or length(p_secret) < 16 then
        return false;
    end if;
    select owner_hash into v_hash from app_owners where id = p_id for update;
    if v_hash is null then
        insert into app_owners (id, owner_hash)
        values (p_id, extensions.crypt(p_secret, extensions.gen_salt('bf', 12)))
        on conflict (id) do nothing;
        -- Re-read in case of a concurrent claim.
        select owner_hash into v_hash from app_owners where id = p_id;
        return extensions.crypt(p_secret, v_hash) = v_hash;
    end if;
    return extensions.crypt(p_secret, v_hash) = v_hash;
end;
$$;

-- ----------------------------------------------------------------------------
-- 5. BACKUP RPCs
-- ----------------------------------------------------------------------------
create or replace function public.backup_write(
    p_id text,
    p_secret text,
    p_profile jsonb,
    p_pet jsonb,
    p_habits jsonb
)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
    if not _claim_owner(p_id, p_secret) then
        return false;
    end if;
    insert into user_backups (user_id, profile_data, pet_data, habits_data, updated_at)
    values (p_id, p_profile, p_pet, p_habits, timezone('utc', now()))
    on conflict (user_id) do update set
        profile_data = excluded.profile_data,
        pet_data = excluded.pet_data,
        habits_data = excluded.habits_data,
        updated_at = excluded.updated_at;
    return true;
end;
$$;

create or replace function public.backup_read(p_id text, p_secret text)
returns setof public.user_backups
language sql
security definer
set search_path = public, extensions
stable
as $$
    select * from user_backups
    where user_id = p_id and _owner_ok(p_id, p_secret);
$$;

create or replace function public.backup_delete(p_id text, p_secret text)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
    if not _owner_ok(p_id, p_secret) then
        return false;
    end if;
    delete from user_backups where user_id = p_id;
    delete from leaderboard_entries where id = p_id;
    delete from app_owners where id = p_id;
    return true;
end;
$$;

-- ----------------------------------------------------------------------------
-- 6. OWNERSHIP ROTATION (password change)
-- ----------------------------------------------------------------------------
create or replace function public.owner_rotate(
    p_id text,
    p_old_secret text,
    p_new_secret text
)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
    if not _owner_ok(p_id, p_old_secret) then
        return false;
    end if;
    update app_owners
       set owner_hash = extensions.crypt(p_new_secret, extensions.gen_salt('bf', 12))
     where id = p_id;
    return true;
end;
$$;

-- ----------------------------------------------------------------------------
-- 7. LEADERBOARD RPCs
-- ----------------------------------------------------------------------------
create or replace function public.leaderboard_write(
    p_id text,
    p_secret text,
    p_username text,
    p_country text,
    p_pet_name text,
    p_pet_species text,
    p_pet_level integer,
    p_weekly_xp integer,
    p_rank_tier text
)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
    if not _claim_owner(p_id, p_secret) then
        return false;
    end if;
    insert into leaderboard_entries
        (id, username, country, pet_name, pet_species, pet_level, weekly_xp, rank_tier, updated_at)
    values
        (p_id,
         left(coalesce(p_username, 'Adventurer'), 40),
         left(coalesce(p_country, 'NP'), 8),
         left(coalesce(p_pet_name, 'Pet'), 40),
         left(coalesce(p_pet_species, 'redPanda'), 32),
         greatest(1, least(coalesce(p_pet_level, 1), 100)),
         greatest(0, coalesce(p_weekly_xp, 0)),
         left(coalesce(p_rank_tier, 'bronze'), 16),
         timezone('utc', now()))
    on conflict (id) do update set
        username = excluded.username,
        country = excluded.country,
        pet_name = excluded.pet_name,
        pet_species = excluded.pet_species,
        pet_level = excluded.pet_level,
        weekly_xp = excluded.weekly_xp,
        rank_tier = excluded.rank_tier,
        updated_at = excluded.updated_at;
    return true;
end;
$$;

-- ----------------------------------------------------------------------------
-- 8. GRANTS
-- ----------------------------------------------------------------------------
revoke execute on function public._owner_ok(text, text) from public, anon, authenticated;
revoke execute on function public._claim_owner(text, text) from public, anon, authenticated;

grant execute on function public.backup_write(text, text, jsonb, jsonb, jsonb) to anon, authenticated;
grant execute on function public.backup_read(text, text) to anon, authenticated;
grant execute on function public.backup_delete(text, text) to anon, authenticated;
grant execute on function public.owner_rotate(text, text, text) to anon, authenticated;
grant execute on function public.leaderboard_write(text, text, text, text, text, text, integer, integer, text)
    to anon, authenticated;
