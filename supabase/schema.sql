-- Nhịp: shared task table for a small team.
-- This starter uses an intentionally public shared board, protected by RLS policies
-- that allow the Supabase anon/publishable key to read and edit rows. Do not store
-- confidential data. Add Supabase Auth and membership-based policies before using
-- this for sensitive company work.
create extension if not exists pgcrypto;

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 300),
  owner text not null default '',
  priority text not null default 'med' check (priority in ('high', 'med', 'low')),
  due_date date not null default current_date,
  status text not null default 'todo' check (status in ('todo', 'progress', 'done')),
  category text not null default 'Khác',
  repeat text not null default 'none' check (repeat in ('none', 'daily', 'weekly', 'monthly')),
  note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.tasks enable row level security;
drop policy if exists "Shared board can read tasks" on public.tasks;
drop policy if exists "Shared board can add tasks" on public.tasks;
drop policy if exists "Shared board can update tasks" on public.tasks;
drop policy if exists "Shared board can delete tasks" on public.tasks;
create policy "Shared board can read tasks" on public.tasks for select to anon, authenticated using (true);
create policy "Shared board can add tasks" on public.tasks for insert to anon, authenticated with check (true);
create policy "Shared board can update tasks" on public.tasks for update to anon, authenticated using (true) with check (true);
create policy "Shared board can delete tasks" on public.tasks for delete to anon, authenticated using (true);

create index if not exists tasks_due_date_idx on public.tasks (due_date);
create index if not exists tasks_status_idx on public.tasks (status);

-- Supabase projects may require explicit grants depending on their defaults.
grant select, insert, update, delete on public.tasks to anon, authenticated;
