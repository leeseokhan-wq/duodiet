-- DuoDiet Supabase schema
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (display_name in ('석한','서현')),
  created_at timestamptz not null default now()
);
create table if not exists public.couples (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.couple_members (
  couple_id uuid not null references public.couples(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key(couple_id,user_id),
  unique(user_id)
);
create table if not exists public.foods (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  name text not null,
  portion text not null default '1회',
  kcal numeric not null default 0 check(kcal>=0),
  carbs_g numeric not null default 0 check(carbs_g>=0),
  protein_g numeric not null default 0 check(protein_g>=0),
  fat_g numeric not null default 0 check(fat_g>=0),
  created_by uuid not null references auth.users(id),
  updated_at timestamptz not null default now(),
  unique(couple_id,name)
);
create table if not exists public.meals (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references public.couples(id) on delete cascade,
  user_id uuid not null references auth.users(id),
  person_key text not null check(person_key in ('me','partner')),
  eaten_on date not null default current_date,
  meal_type text not null,
  food_name text not null,
  portion text not null default '1회',
  kcal numeric not null default 0 check(kcal>=0),
  carbs_g numeric not null default 0 check(carbs_g>=0),
  protein_g numeric not null default 0 check(protein_g>=0),
  fat_g numeric not null default 0 check(fat_g>=0),
  memo text,
  photo_url text,
  created_at timestamptz not null default now()
);
create table if not exists public.body_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  measured_on date not null default current_date,
  weight_kg numeric not null check(weight_kg>0),
  body_fat_pct numeric,
  skeletal_muscle_kg numeric,
  body_fat_mass_kg numeric,
  bmi numeric,
  visceral_fat_level numeric,
  memo text,
  created_at timestamptz not null default now()
);
create table if not exists public.goals (
  user_id uuid primary key references auth.users(id) on delete cascade,
  sex text,
  age integer,
  height_cm numeric,
  current_weight_kg numeric,
  target_weight_kg numeric,
  kcal numeric not null default 0,
  carbs_g numeric not null default 0,
  protein_g numeric not null default 0,
  fat_g numeric not null default 0,
  updated_at timestamptz not null default now()
);

create or replace function public.is_couple_member(cid uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.couple_members where couple_id=cid and user_id=auth.uid()); $$;

create or replace function public.create_couple(p_name text,p_code text)
returns uuid language plpgsql security definer set search_path=public
as $$
declare cid uuid;
begin
 if auth.uid() is null then raise exception '로그인이 필요합니다.'; end if;
 if exists(select 1 from public.couple_members where user_id=auth.uid()) then raise exception '이미 커플 공간에 연결되어 있습니다.'; end if;
 insert into public.couples(name,invite_code) values(p_name,upper(p_code)) returning id into cid;
 insert into public.couple_members(couple_id,user_id) values(cid,auth.uid());
 return cid;
end $$;

create or replace function public.join_couple(p_code text)
returns uuid language plpgsql security definer set search_path=public
as $$
declare cid uuid;
begin
 if auth.uid() is null then raise exception '로그인이 필요합니다.'; end if;
 if exists(select 1 from public.couple_members where user_id=auth.uid()) then raise exception '이미 커플 공간에 연결되어 있습니다.'; end if;
 select id into cid from public.couples where invite_code=upper(trim(p_code));
 if cid is null then raise exception '초대코드가 올바르지 않습니다.'; end if;
 if (select count(*) from public.couple_members where couple_id=cid)>=2 then raise exception '이 공간은 이미 두 명이 연결되어 있습니다.'; end if;
 insert into public.couple_members(couple_id,user_id) values(cid,auth.uid());
 return cid;
end $$;

alter table public.profiles enable row level security;
alter table public.couples enable row level security;
alter table public.couple_members enable row level security;
alter table public.foods enable row level security;
alter table public.meals enable row level security;
alter table public.body_records enable row level security;
alter table public.goals enable row level security;

create policy "profile own select" on public.profiles for select using(id=auth.uid());
create policy "profile own insert" on public.profiles for insert with check(id=auth.uid());
create policy "profile own update" on public.profiles for update using(id=auth.uid()) with check(id=auth.uid());

create policy "members can see own couple" on public.couples for select using(public.is_couple_member(id));
create policy "members can see membership" on public.couple_members for select using(public.is_couple_member(couple_id));

create policy "members read foods" on public.foods for select using(public.is_couple_member(couple_id));
create policy "members insert foods" on public.foods for insert with check(public.is_couple_member(couple_id) and created_by=auth.uid());
create policy "members update foods" on public.foods for update using(public.is_couple_member(couple_id)) with check(public.is_couple_member(couple_id));
create policy "members delete foods" on public.foods for delete using(public.is_couple_member(couple_id));

create policy "members read meals" on public.meals for select using(public.is_couple_member(couple_id));
create policy "members insert meals" on public.meals for insert with check(public.is_couple_member(couple_id) and user_id=auth.uid());
create policy "owner update meals" on public.meals for update using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "owner delete meals" on public.meals for delete using(user_id=auth.uid());

create policy "own body records" on public.body_records for all using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "own goals" on public.goals for all using(user_id=auth.uid()) with check(user_id=auth.uid());

-- Couple members can read each other's personal nutrition goals.
create policy "couple members can view goals" on public.goals
for select to authenticated
using (
  exists (
    select 1
    from public.couple_members viewer
    join public.couple_members owner
      on owner.couple_id = viewer.couple_id
    where viewer.user_id = auth.uid()
      and owner.user_id = goals.user_id
  )
);

-- Photo bucket. Public URLs are used in this first version; use private bucket + signed URLs for stricter privacy.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('meal-photos','meal-photos',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do nothing;
create policy "couple members upload meal photos" on storage.objects for insert to authenticated
with check(bucket_id='meal-photos' and public.is_couple_member((storage.foldername(name))[1]::uuid));
create policy "authenticated read meal photos" on storage.objects for select to authenticated
using(bucket_id='meal-photos' and public.is_couple_member((storage.foldername(name))[1]::uuid));

-- Share measurement values only with the signed-in user and their linked partner.
-- No memo, profile, or write permissions are exposed by this function.
create or replace function public.get_couple_body_trends()
returns table (
  id uuid, user_id uuid, measured_on date, weight_kg numeric,
  body_fat_pct numeric, skeletal_muscle_kg numeric, body_fat_mass_kg numeric,
  bmi numeric, visceral_fat_level numeric, created_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
  select r.id, r.user_id, r.measured_on, r.weight_kg, r.body_fat_pct,
         r.skeletal_muscle_kg, r.body_fat_mass_kg, r.bmi,
         r.visceral_fat_level, r.created_at
  from public.body_records r
  where auth.uid() is not null
    and (r.user_id = auth.uid() or exists (
      select 1 from public.couple_members viewer
      join public.couple_members owner on owner.couple_id = viewer.couple_id
      where viewer.user_id = auth.uid() and owner.user_id = r.user_id
    ))
  order by r.measured_on desc, r.created_at desc;
$$;

revoke execute on function public.get_couple_body_trends() from public, anon;
grant execute on function public.get_couple_body_trends() to authenticated;

