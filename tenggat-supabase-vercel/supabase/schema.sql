create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '' check (char_length(full_name) <= 80),
  created_at timestamptz not null default now()
);
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 120),
  deadline date,
  done boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index on public.tasks (user_id);
create table public.audit_log (
  id bigint generated always as identity primary key,
  user_id uuid not null,  -- tanpa FK: log tetap ada setelah akun dihapus
  task_id uuid not null,
  action text not null,
  at timestamptz not null default now()
);

-- Zero trust: cabut semua, lalu beri izin minimum (tabel dan kolom)
revoke all on public.profiles, public.tasks, public.audit_log from anon, authenticated;
grant select on public.profiles, public.tasks, public.audit_log to authenticated;
grant update (full_name) on public.profiles to authenticated;
grant insert (title, deadline), update (title, deadline, done), delete on public.tasks to authenticated;

alter table public.profiles enable row level security;
alter table public.profiles force row level security;
alter table public.tasks enable row level security;
alter table public.tasks force row level security;
alter table public.audit_log enable row level security;
alter table public.audit_log force row level security;

create policy profiles_read on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy profiles_edit on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy tasks_read on public.tasks for select to authenticated
  using (user_id = (select auth.uid()));
create policy tasks_add on public.tasks for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy tasks_edit on public.tasks for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy tasks_remove on public.tasks for delete to authenticated
  using (user_id = (select auth.uid()));
create policy audit_read on public.audit_log for select to authenticated
  using (user_id = (select auth.uid()));

-- Trigger 1: profil otomatis saat daftar
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, left(coalesce(new.raw_user_meta_data->>'full_name',''), 80));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Trigger 2: updated_at otomatis
create function public.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end $$;
create trigger tasks_touch before update on public.tasks
  for each row execute function public.touch_updated_at();

-- Trigger 3: audit yang tidak bisa ditulis dari klien
create function public.log_task_change() returns trigger
language plpgsql security definer set search_path = '' as $$
declare r public.tasks;
begin
  if tg_op = 'DELETE' then r := old; else r := new; end if;
  insert into public.audit_log (user_id, task_id, action) values (r.user_id, r.id, tg_op);
  return null;
end $$;
create trigger tasks_audit after insert or update or delete on public.tasks
  for each row execute function public.log_task_change();

revoke execute on function public.handle_new_user(), public.touch_updated_at(),
  public.log_task_change() from public, anon, authenticated;
