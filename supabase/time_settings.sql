-- NS 짐 PT 예약: 관리자 '시간 관리' 기능용 표
-- schema.sql 을 이미 실행한 뒤, 이 파일 전체를 Supabase > SQL Editor 에 붙여넣고 Run 한 번.
-- 여러 번 실행해도 괜찮아요 (이미 있는 건 건너뜀). 기존 예약 데이터는 건드리지 않아요.

-- 1) 요일별 PT 가능 시간 (weekday: 0=일 1=월 ... 6=토, times: ['07:00','08:00',...], 빈 목록이면 쉬는 날)
create table if not exists trainer_hours (
  trainer text not null,
  weekday smallint not null check (weekday between 0 and 6),
  times text[] not null default '{}',
  updated_at timestamptz not null default now(),
  primary key (trainer, weekday)
);

-- 2) 특정 날짜·시간 막기 (time 이 비어 있으면 하루 전체). 풀 때는 지우지 않고 active=false 로 바꿈
create table if not exists blocked_slots (
  id uuid primary key default gen_random_uuid(),
  trainer text not null,
  date date not null,
  time text check (time is null or time ~ '^[0-2][0-9]:[0-5][0-9]$'),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create unique index if not exists one_active_block on blocked_slots (trainer, date, coalesce(time, 'ALL')) where active;

alter table trainer_hours enable row level security;
alter table blocked_slots enable row level security;

-- 정책: 가능 시간은 누구나 읽기(개인정보 없음), 바꾸기는 로그인한 관리자만.
--       막은 시간 표는 관리자만 보고 바꿈. 회원 화면은 아래 blocked_times 함수로 '막힌 시간'만 받음
do $$ begin
  if not exists (select 1 from pg_policies where tablename = 'trainer_hours' and policyname = 'anyone read hours') then
    create policy "anyone read hours" on trainer_hours for select to anon, authenticated using (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'trainer_hours' and policyname = 'admin insert hours') then
    create policy "admin insert hours" on trainer_hours for insert to authenticated with check (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'trainer_hours' and policyname = 'admin update hours') then
    create policy "admin update hours" on trainer_hours for update to authenticated using (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'blocked_slots' and policyname = 'admin read blocks') then
    create policy "admin read blocks" on blocked_slots for select to authenticated using (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'blocked_slots' and policyname = 'admin insert blocks') then
    create policy "admin insert blocks" on blocked_slots for insert to authenticated with check (true);
  end if;
  if not exists (select 1 from pg_policies where tablename = 'blocked_slots' and policyname = 'admin update blocks') then
    create policy "admin update blocks" on blocked_slots for update to authenticated using (true);
  end if;
end $$;

-- 회원 화면용: 그 날 막힌 시간만 알려주는 함수 (하루 전체면 'ALL')
create or replace function blocked_times(p_trainer text, p_date date)
returns setof text language sql security definer set search_path = public as $$
  select coalesce(time, 'ALL') from blocked_slots where active and trainer = p_trainer and date = p_date;
$$;

-- 화면을 거치지 않고 막힌 시간·쉬는 요일에 예약을 넣는 것도 DB에서 막음
create or replace function check_slot_open() returns trigger
language plpgsql security definer set search_path = public as $$
declare allowed text[];
begin
  if exists (select 1 from blocked_slots
             where active and trainer = new.trainer and date = new.date and (time is null or time = new.time)) then
    raise exception 'closed_slot';
  end if;
  select times into allowed from trainer_hours where trainer = new.trainer and weekday = extract(dow from new.date)::int;
  if found and not (new.time = any(allowed)) then
    raise exception 'closed_slot';
  end if;
  return new;
end $$;
create or replace trigger bookings_slot_open before insert on bookings
  for each row execute function check_slot_open();

-- 권한 (실제 허용 범위는 위 정책이 정함)
grant select on table trainer_hours to anon, authenticated;
grant insert, update on table trainer_hours to authenticated;
grant select, insert, update on table blocked_slots to authenticated;
grant execute on function blocked_times(text, date) to anon, authenticated;
