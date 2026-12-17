-- Stub local de Supabase Auth para el Postgres de Docker (SOLO local).
--
-- Las migraciones del backend asumen el esquema `auth` de Supabase:
-- FKs a auth.users(id), políticas RLS con auth.uid() y grants a los
-- roles authenticated/service_role. En un postgres:17 vainilla nada
-- de eso existe y la primera migración revienta (schema "auth" does
-- not exist). Este script SOLO corre en la inicialización de un
-- volumen nuevo de Docker (docker-entrypoint-initdb.d): en Supabase
-- de verdad no se aplica nunca (allí auth ya existe).
--
-- Qué crea:
--   * roles authenticated (RLS) y service_role (BYPASSRLS), los dos
--     que `withRls()` asume con SET LOCAL ROLE;
--   * esquema auth con una tabla users(id) vacía —las cuentas reales
--     viven en Supabase Cloud; aquí solo hacen falta las FK—;
--   * auth.uid() leyendo los GUC request.jwt.claim.sub / claims que
--     ya fija `withRls()` en cada transacción, como el de Supabase;
--   * un trigger genérico (vía event trigger sobre CREATE TABLE) que,
--     al insertar en cualquier tabla pública, crea antes la fila en
--     auth.users para cada id de usuario presente (user_id,
--     requester_id, addressee_id, sender_id, recipient_id,
--     created_by). Así un registro hecho contra Supabase Cloud puede
--     insertar su perfil en la BD local sin violar la FK.

create role authenticated nologin;
create role service_role nologin bypassrls;

create schema if not exists auth;

create table if not exists auth.users (
	id uuid primary key
);

grant usage on schema auth to authenticated, service_role;
grant select, insert, update, delete on auth.users to authenticated, service_role;

create or replace function auth.uid() returns uuid
language sql stable
as $$
	select coalesce(
		nullif(current_setting('request.jwt.claim.sub', true), '')::uuid,
		(nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')::uuid
	)
$$;

-- Rellena auth.users desde cualquier fila que traiga ids de usuario.
create or replace function public.local_auth_stub_fill() returns trigger
language plpgsql
as $$
declare
	record_json jsonb := to_jsonb(NEW);
	candidate text;
	uid uuid;
begin
	foreach candidate in array array[
		record_json ->> 'user_id',
		record_json ->> 'requester_id',
		record_json ->> 'addressee_id',
		record_json ->> 'sender_id',
		record_json ->> 'recipient_id',
		record_json ->> 'created_by'
	]
	loop
		if candidate is not null and candidate ~ '^[0-9a-fA-F-]{36}$' then
			uid := candidate::uuid;
			insert into auth.users (id) values (uid)
			on conflict (id) do nothing;
		end if;
	end loop;
	return NEW;
end;
$$;

-- Al crear cada tabla pública (las migraciones), le cuelga el trigger.
-- Ojo: pg_event_trigger_ddl_commands() no trae object_name; el nombre
-- se saca de pg_class por objid.
create or replace function public.local_auth_stub_attach() returns event_trigger
language plpgsql
as $$
declare
	obj record;
begin
	for obj in
		select n.nspname as schema_name, c.relname as table_name
		from pg_event_trigger_ddl_commands() d
		join pg_class c on c.oid = d.objid
		join pg_namespace n on n.oid = c.relnamespace
		where d.command_tag = 'CREATE TABLE' and n.nspname = 'public'
	loop
		execute format(
			'drop trigger if exists trg_local_auth_stub on %I.%I',
			obj.schema_name, obj.table_name
		);
		execute format(
			'create trigger trg_local_auth_stub before insert or update on %I.%I '
			|| 'for each row execute function public.local_auth_stub_fill()',
			obj.schema_name, obj.table_name
		);
	end loop;
end;
$$;

drop event trigger if exists trg_local_auth_stub_attach;
create event trigger trg_local_auth_stub_attach
	on ddl_command_end
	execute function public.local_auth_stub_attach();

-- Privilegios como en Supabase: allí authenticated/service_role los
-- traen por defectos de la plataforma; en un postgres vainilla hay
-- que darlos (si no, el ranking con service_role da 42501). Los
-- DEFAULT PRIVILEGES cubren las tablas que crean las migraciones
-- después de este init.
grant usage on schema public to authenticated, service_role;
grant all on all tables in schema public to service_role;
grant select, insert, update, delete on all tables in schema public to authenticated;
-- (Sin FOR ROLE: el rol que crea las tablas al migrar es el mismo
-- superusuario que ejecuta este init.)
alter default privileges in schema public
	grant all on tables to service_role;
alter default privileges in schema public
	grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema public
	grant usage, select on sequences to authenticated, service_role;
