-- Share measurement values only with the signed-in user and their linked partner.
-- No memo, profile, or write permissions are exposed by this function.
begin;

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

commit;
