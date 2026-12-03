-- Nhịp v2: accounts, workspaces, invitations, and private task rows.
-- Export/back up the old shared board before running this migration.

create table if not exists public.profiles(id uuid primary key references auth.users(id) on delete cascade, full_name text not null default '', created_at timestamptz not null default now());
create table if not exists public.workspaces(id uuid primary key default gen_random_uuid(), name text not null check(char_length(name) between 1 and 80), created_by uuid not null references auth.users(id), created_at timestamptz not null default now());
create table if not exists public.workspace_members(workspace_id uuid not null references public.workspaces(id) on delete cascade, user_id uuid not null references auth.users(id) on delete cascade, role text not null default 'member' check(role in ('owner','admin','member')), joined_at timestamptz not null default now(), primary key(workspace_id,user_id));
create table if not exists public.workspace_invites(id uuid primary key default gen_random_uuid(), workspace_id uuid not null references public.workspaces(id) on delete cascade, code_hash text not null unique, created_by uuid not null references auth.users(id), expires_at timestamptz not null default(now()+interval '7 days'), max_uses integer not null default 20 check(max_uses between 1 and 100), uses integer not null default 0, created_at timestamptz not null default now());
alter table public.tasks add column if not exists workspace_id uuid references public.workspaces(id) on delete cascade;
create index if not exists tasks_workspace_due_idx on public.tasks(workspace_id,due_date);
create index if not exists members_user_idx on public.workspace_members(user_id);

create or replace function public.is_workspace_member(target uuid) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.workspace_members m where m.workspace_id=target and m.user_id=(select auth.uid())) $$;
create or replace function public.has_workspace_role(target uuid, allowed text[]) returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.workspace_members m where m.workspace_id=target and m.user_id=(select auth.uid()) and m.role=any(allowed)) $$;
revoke all on function public.is_workspace_member(uuid) from public;
revoke all on function public.has_workspace_role(uuid,text[]) from public;
grant execute on function public.is_workspace_member(uuid) to authenticated;
grant execute on function public.has_workspace_role(uuid,text[]) to authenticated;

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path='' as $$ begin insert into public.profiles(id,full_name) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','')) on conflict(id) do nothing; return new; end $$;
drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile after insert on auth.users for each row execute procedure public.handle_new_user();
insert into public.profiles(id,full_name) select id,coalesce(raw_user_meta_data->>'full_name','') from auth.users on conflict(id) do nothing;

create or replace function public.create_workspace(workspace_name text) returns uuid language plpgsql security definer set search_path='' as $$ declare new_id uuid; begin if auth.uid() is null then raise exception 'Authentication required'; end if; if char_length(trim(workspace_name)) not between 1 and 80 then raise exception 'Workspace name must be 1-80 characters'; end if; insert into public.workspaces(name,created_by) values(trim(workspace_name),auth.uid()) returning id into new_id; insert into public.workspace_members(workspace_id,user_id,role) values(new_id,auth.uid(),'owner'); update public.tasks set workspace_id=new_id where workspace_id is null; return new_id; end $$;
create or replace function public.create_workspace_invite(target_workspace uuid, validity_days integer default 7) returns text language plpgsql security definer set search_path='' as $$ declare invite_code text; begin if not public.has_workspace_role(target_workspace,array['owner','admin']) then raise exception 'Only workspace admins can create invites'; end if; invite_code:=upper(replace(gen_random_uuid()::text,'-','')); insert into public.workspace_invites(workspace_id,code_hash,created_by,expires_at) values(target_workspace,md5(invite_code),auth.uid(),now()+make_interval(days=>greatest(1,least(validity_days,30)))); return invite_code; end $$;
create or replace function public.join_workspace(invite_code text) returns uuid language plpgsql security definer set search_path='' as $$ declare target uuid; begin if auth.uid() is null then raise exception 'Authentication required'; end if; update public.workspace_invites i set uses=uses+1 where i.code_hash=md5(upper(trim(invite_code))) and i.expires_at>now() and i.uses<i.max_uses returning i.workspace_id into target; if target is null then raise exception 'Invite code is invalid, expired, or full'; end if; insert into public.workspace_members(workspace_id,user_id,role) values(target,auth.uid(),'member') on conflict do nothing; return target; end $$;
revoke all on function public.create_workspace(text) from public;
revoke all on function public.create_workspace_invite(uuid,integer) from public;
revoke all on function public.join_workspace(text) from public;
grant execute on function public.create_workspace(text) to authenticated;
grant execute on function public.create_workspace_invite(uuid,integer) to authenticated;
grant execute on function public.join_workspace(text) to authenticated;

alter table public.tasks enable row level security;
alter table public.profiles enable row level security;
alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.workspace_invites enable row level security;
drop policy if exists "Shared board can read tasks" on public.tasks;
drop policy if exists "Shared board can add tasks" on public.tasks;
drop policy if exists "Shared board can update tasks" on public.tasks;
drop policy if exists "Shared board can delete tasks" on public.tasks;
drop policy if exists tasks_member_select on public.tasks;
drop policy if exists tasks_member_insert on public.tasks;
drop policy if exists tasks_member_update on public.tasks;
drop policy if exists tasks_admin_delete on public.tasks;
create policy tasks_member_select on public.tasks for select to authenticated using(public.is_workspace_member(workspace_id));
create policy tasks_member_insert on public.tasks for insert to authenticated with check(public.is_workspace_member(workspace_id));
create policy tasks_member_update on public.tasks for update to authenticated using(public.is_workspace_member(workspace_id)) with check(public.is_workspace_member(workspace_id));
create policy tasks_admin_delete on public.tasks for delete to authenticated using(public.has_workspace_role(workspace_id,array['owner','admin']));

drop policy if exists profiles_member_select on public.profiles;
drop policy if exists profiles_self_update on public.profiles;
create policy profiles_member_select on public.profiles for select to authenticated using(id=(select auth.uid()) or exists(select 1 from public.workspace_members a join public.workspace_members b on b.workspace_id=a.workspace_id where a.user_id=(select auth.uid()) and b.user_id=id));
create policy profiles_self_update on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));
drop policy if exists workspaces_member_select on public.workspaces;
create policy workspaces_member_select on public.workspaces for select to authenticated using(public.is_workspace_member(id));
drop policy if exists members_member_select on public.workspace_members;
drop policy if exists members_admin_update on public.workspace_members;
drop policy if exists members_admin_delete on public.workspace_members;
create policy members_member_select on public.workspace_members for select to authenticated using(public.is_workspace_member(workspace_id));
create policy members_admin_update on public.workspace_members for update to authenticated using(public.has_workspace_role(workspace_id,array['owner','admin']) and role<>'owner') with check(public.has_workspace_role(workspace_id,array['owner','admin']) and role in ('admin','member'));
create policy members_admin_delete on public.workspace_members for delete to authenticated using(public.has_workspace_role(workspace_id,array['owner','admin']) and role<>'owner');
drop policy if exists invites_admin_select on public.workspace_invites;
create policy invites_admin_select on public.workspace_invites for select to authenticated using(public.has_workspace_role(workspace_id,array['owner','admin']));
grant select,insert,update,delete on public.tasks to authenticated;
grant select,update on public.profiles to authenticated;
grant select on public.workspaces,public.workspace_members,public.workspace_invites to authenticated;

-- Old tasks keep workspace_id NULL, and become inaccessible under the new RLS.
-- Export the old board first; create a workspace and re-import rows you need.
