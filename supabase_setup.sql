-- WORKDAY CLOUD: chạy toàn bộ trong Supabase SQL Editor
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  role text not null default 'employee' check (role in ('admin','employee')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles(id,email,display_name,role)
  values(new.id,new.email,coalesce(new.raw_user_meta_data->>'display_name',''), 'employee')
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_workday_admin()
returns boolean language sql stable security definer set search_path = public
as $$
  select exists(select 1 from public.profiles where id=auth.uid() and role='admin');
$$;

create table if not exists public.attendance (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 work_date date not null,
 clock_in timestamptz,
 clock_out timestamptz,
 note text default '',
 photo_paths text[] not null default '{}',
 created_at timestamptz not null default now(),
 unique(user_id,work_date),
 check(clock_out is null or clock_in is null or clock_out >= clock_in)
);
create table if not exists public.meals (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 meal_date date not null,
 meal_type text not null,
 status text not null check(status in ('Đã ăn','Đã đăng ký','Không ăn')),
 cost integer not null default 0 check(cost >= 0),
 note text default '',
 photo_paths text[] not null default '{}',
 created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.attendance enable row level security;
alter table public.meals enable row level security;

drop policy if exists "profiles read self or admin" on public.profiles;
create policy "profiles read self or admin" on public.profiles for select to authenticated
using (id=auth.uid() or public.is_workday_admin());
drop policy if exists "profiles update self" on public.profiles;
create policy "profiles update self" on public.profiles for update to authenticated
using (id=auth.uid()) with check (id=auth.uid() and role='employee');

drop policy if exists "attendance read own or admin" on public.attendance;
create policy "attendance read own or admin" on public.attendance for select to authenticated
using (user_id=auth.uid() or public.is_workday_admin());
drop policy if exists "attendance insert own" on public.attendance;
create policy "attendance insert own" on public.attendance for insert to authenticated
with check(user_id=auth.uid());
drop policy if exists "attendance update own or admin" on public.attendance;
create policy "attendance update own or admin" on public.attendance for update to authenticated
using(user_id=auth.uid() or public.is_workday_admin())
with check(user_id=auth.uid() or public.is_workday_admin());

drop policy if exists "meals read own or admin" on public.meals;
create policy "meals read own or admin" on public.meals for select to authenticated
using(user_id=auth.uid() or public.is_workday_admin());
drop policy if exists "meals insert own" on public.meals;
create policy "meals insert own" on public.meals for insert to authenticated
with check(user_id=auth.uid());
drop policy if exists "meals update own or admin" on public.meals;
create policy "meals update own or admin" on public.meals for update to authenticated
using(user_id=auth.uid() or public.is_workday_admin())
with check(user_id=auth.uid() or public.is_workday_admin());

-- Kho ảnh riêng tư, không public.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('workday-photos','workday-photos',false,8388608,array['image/jpeg','image/png','image/webp','image/heic'])
on conflict(id) do update set public=false,file_size_limit=8388608;

drop policy if exists "workday upload own folder" on storage.objects;
create policy "workday upload own folder" on storage.objects for insert to authenticated
with check(bucket_id='workday-photos' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "workday read own or admin photos" on storage.objects;
create policy "workday read own or admin photos" on storage.objects for select to authenticated
using(bucket_id='workday-photos' and ((storage.foldername(name))[1]=auth.uid()::text or public.is_workday_admin()));

-- Cho dashboard cập nhật realtime nếu muốn bật publication.
do $$ begin
  alter publication supabase_realtime add table public.attendance;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
do $$ begin
  alter publication supabase_realtime add table public.meals;
exception when duplicate_object then null;
when undefined_object then null;
end $$;

-- SAU KHI TẠO 2 TÀI KHOẢN VÀ XÁC NHẬN EMAIL:
-- Thay email admin bằng email của bạn rồi chạy câu lệnh:
-- update public.profiles set role='admin', display_name='Admin' where email='email-cua-ban@example.com';
-- Tài khoản người chấm công giữ role='employee'.
