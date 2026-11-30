-- NS 짐 PT 예약 DB (Supabase > SQL Editor 에 붙여넣고 Run)
-- 관리자 "시간 관리"(가능 시간 바꾸기·시간 막기)를 쓰려면 이 파일 다음에 time_settings.sql 도 실행
create table if not exists bookings (
  id uuid primary key default gen_random_uuid(),
  trainer text not null,
  date date not null,
  time text not null,
  name text not null check (char_length(name) between 1 and 20),
  phone text not null check (phone ~ '^01[0-9]-?[0-9]{3,4}-?[0-9]{4}$'),
  kind text not null,
  memo text check (char_length(memo) <= 200),
  status text not null default '대기' check (status in ('대기','승인','거절')),
  created_at timestamptz not null default now()
);
-- 같은 트레이너·날짜·시간에 살아있는 예약은 하나만
create unique index if not exists one_active_slot on bookings (trainer, date, time) where status <> '거절';

alter table bookings enable row level security;
-- 누구나(로그인 없이) 예약 신청만 가능. 상태는 '대기'로만
create policy "anyone can book" on bookings for insert to anon with check (status = '대기');
-- 로그인한 관리자만 목록 보기·승인/거절
create policy "admin read" on bookings for select to authenticated using (true);
create policy "admin update" on bookings for update to authenticated using (true);

-- 회원 화면용: 이름·연락처 없이 '이미 찬 시간'만 알려주는 함수
create or replace function taken_slots(p_trainer text, p_date date)
returns setof text language sql security definer set search_path = public as $$
  select time from bookings where trainer = p_trainer and date = p_date and status <> '거절';
$$;
grant execute on function taken_slots(text, date) to anon;

-- 표 사용 권한 (새 Supabase 프로젝트는 자동으로 안 줘서 직접 줌. 실제 허용 범위는 위 정책이 정함)
grant usage on schema public to anon, authenticated;
grant insert on table bookings to anon;
grant select, update on table bookings to authenticated;
