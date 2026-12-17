-- APSSI – BolaID
-- BATCH 01: core_extensions_and_schemas
-- STATUS: LOCAL MIGRATION - NOT YET EXECUTED.
-- Target: disposable local Supabase stack only. Never production.

begin;

-- gen_random_uuid() is provided by supported PostgreSQL versions;
-- do not install an extension unless a concrete dependency requires it.

create schema if not exists private;
create schema if not exists audit;
create schema if not exists reporting;

-- Internal schemas must not be exposed to API roles.
revoke all on schema private from public;
revoke all on schema audit from public;
revoke all on schema reporting from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on schema private from anon';
    execute 'revoke all on schema audit from anon';
    execute 'revoke all on schema reporting from anon';
  end if;

  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'revoke all on schema private from authenticated';
    execute 'revoke all on schema audit from authenticated';
    execute 'revoke all on schema reporting from authenticated';
  end if;
end
$$;

-- Shared timestamp trigger. Keep it SECURITY INVOKER (default).
create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = pg_catalog
as $function$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$function$;

-- No direct API execution is granted.
revoke all on function private.set_updated_at() from public;

commit;