-- شغّل هذا الملف كاملاً في Supabase: SQL Editor ثم Run
create table if not exists content (id int primary key, data jsonb not null default '{}'::jsonb);
create table if not exists profiles (id uuid primary key references auth.users on delete cascade, is_admin boolean not null default false);
create table if not exists progress (user_id uuid references auth.users on delete cascade, unit_id text not null, primary key (user_id, unit_id));
create table if not exists reports (id bigint generated always as identity primary key, user_id uuid references auth.users on delete set null, message text not null, created_at timestamptz not null default now());

insert into content (id, data) values (1, '{"tracks":[]}') on conflict (id) do nothing;

create or replace function handle_new_user() returns trigger language plpgsql security definer as $$
begin insert into profiles (id) values (new.id); return new; end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

create or replace function is_admin() returns boolean language sql security definer stable as $$
  select coalesce((select is_admin from profiles where id = auth.uid()), false);
$$;

alter table content enable row level security;
alter table profiles enable row level security;
alter table progress enable row level security;
alter table reports enable row level security;

create policy "read content" on content for select to authenticated using (true);
create policy "admin writes content" on content for all to authenticated using (is_admin()) with check (is_admin());
create policy "own profile" on profiles for select to authenticated using (id = auth.uid());
create policy "own progress" on progress for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "send reports" on reports for insert to authenticated with check (user_id = auth.uid());
create policy "admin reads reports" on reports for select to authenticated using (is_admin());

-- لجعل حسابك مديراً: بعد ما تسجل حساب، غيّر الإيميل هنا وشغّل السطر
-- update profiles set is_admin = true where id = (select id from auth.users where email = 'your@email.com');
