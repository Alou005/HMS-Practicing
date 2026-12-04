-- =====================================================================
--  HMS Daily Practice — Database Schema (Supabase / PostgreSQL)
--  ວິທີໃຊ້: ເປີດ Supabase Dashboard → SQL Editor → ວາງໄຟລ໌ນີ້ທັງໝົດ → Run
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1) ການຕັ້ງຄ່າລວມຂອງວົງ (ມີແຖວດຽວ)
-- ---------------------------------------------------------------------
create table if not exists public.app_settings (
  id                      int primary key default 1 check (id = 1),
  team_name               text    not null default 'Hmong Mountains Song',
  timezone                text    not null default 'Asia/Vientiane',
  completion_threshold    numeric not null default 0.9 check (completion_threshold between 0.5 and 1),
  points_per_practice     int     not null default 10 check (points_per_practice >= 0),
  streak_bonus_every      int     not null default 7  check (streak_bonus_every > 0),
  streak_bonus_points     int     not null default 20 check (streak_bonus_points >= 0),
  freezes_per_month       int     not null default 2  check (freezes_per_month between 0 and 10),
  auto_pick_count         int     not null default 3  check (auto_pick_count between 1 and 10),
  admin_alert_missed_days int     not null default 3  check (admin_alert_missed_days between 1 and 30),
  admin_alert_time        time    not null default '09:00',
  default_reminder_time   time    not null default '08:00',
  default_danger_time     time    not null default '21:00',
  last_processed_date     date,
  updated_at              timestamptz not null default now()
);
insert into public.app_settings (id) values (1) on conflict do nothing;
alter table public.app_settings add column if not exists signup_enabled boolean not null default true;
alter table public.app_settings add column if not exists signup_code text;
-- ຈຳນວນຄັ້ງທີ່ຕ້ອງຊ້ອມຕໍ່ມື້ (Admin ປ່ຽນໄດ້ໃນແອັບ ບໍ່ຕ້ອງອັບເດດແອັບ)
alter table public.app_settings add column if not exists sessions_per_day int not null default 1;
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'app_settings_sessions_per_day_check') then
    alter table public.app_settings add constraint app_settings_sessions_per_day_check check (sessions_per_day between 1 and 5);
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 2) ສະມາຊິກ
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id             uuid primary key references auth.users(id) on delete cascade,
  username       text not null unique,
  display_name   text not null,
  avatar_url     text,
  role           text not null default 'member' check (role in ('admin','member')),
  active         boolean not null default true,
  notify_enabled boolean not null default true,
  reminder_time  time,   -- null = ໃຊ້ຄ່າ default ຂອງວົງ
  danger_time    time,
  created_at     timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 3) ຄລິບຝຶກ ແລະ ຕາຕະລາງປະຈຳມື້
-- ---------------------------------------------------------------------
create table if not exists public.exercises (
  id           uuid primary key default gen_random_uuid(),
  title        text not null check (length(title) between 1 and 120),
  youtube_id   text not null check (youtube_id ~ '^[A-Za-z0-9_-]{11}$'),
  category     text not null default 'warmup'
               check (category in ('warmup','breathing','scale','diction','song','cooldown')),
  duration_sec int  not null check (duration_sec between 10 and 7200),
  description  text,
  active       boolean not null default true,
  created_by   uuid references public.profiles(id) on delete set null,
  created_at   timestamptz not null default now()
);

create table if not exists public.daily_schedule (
  practice_date date not null,
  position      int  not null default 0,
  exercise_id   uuid not null references public.exercises(id) on delete cascade,
  primary key (practice_date, position)
);

-- ---------------------------------------------------------------------
-- 4) ບັນທຶກການຊ້ອມ, Streak, Badge, Cheer
-- ---------------------------------------------------------------------
create table if not exists public.practice_logs (
  id               bigserial primary key,
  user_id          uuid not null references public.profiles(id) on delete cascade,
  practice_date    date not null,
  completed_at     timestamptz not null default now(),
  exercise_ids     uuid[] not null,
  watched_seconds  int not null,
  required_seconds int not null,
  points           int not null default 0
);
create index if not exists practice_logs_date_idx on public.practice_logs (practice_date);
-- session_no = ຄັ້ງທີເທົ່າໃດຂອງມື້, day_complete = ຄັ້ງທີ່ເຮັດໃຫ້ຄົບຈຳນວນຂອງມື້ນັ້ນ
alter table public.practice_logs add column if not exists session_no int not null default 1;
alter table public.practice_logs add column if not exists day_complete boolean not null default true;
alter table public.practice_logs drop constraint if exists practice_logs_user_id_practice_date_key;
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'practice_logs_user_date_session_key') then
    alter table public.practice_logs add constraint practice_logs_user_date_session_key unique (user_id, practice_date, session_no);
  end if;
end $$;

create table if not exists public.practice_notes (
  user_id       uuid not null references public.profiles(id) on delete cascade,
  practice_date date not null,
  mood          smallint check (mood between 1 and 5),
  note          text check (length(note) <= 500),
  updated_at    timestamptz not null default now(),
  primary key (user_id, practice_date)
);

create table if not exists public.streaks (
  user_id          uuid primary key references public.profiles(id) on delete cascade,
  current_streak   int  not null default 0,
  best_streak      int  not null default 0,
  last_active_date date,          -- ມື້ສຸດທ້າຍທີ່ນັບ (ຊ້ອມ ຫຼື ໃຊ້ Freeze)
  freezes_left     int  not null default 0,
  freezes_month    date,          -- ວັນທີ 1 ຂອງເດືອນທີ່ freezes_left ເປັນຂອງ
  total_points     int  not null default 0,
  total_practices  int  not null default 0,
  updated_at       timestamptz not null default now()
);

create table if not exists public.freeze_usage (
  user_id  uuid not null references public.profiles(id) on delete cascade,
  used_for date not null,
  primary key (user_id, used_for)
);

create table if not exists public.badges (
  code        text primary key,
  name        text not null,
  description text not null,
  emoji       text not null,
  kind        text not null check (kind in ('streak','total')),
  threshold   int  not null,
  sort        int  not null default 0
);

create table if not exists public.user_badges (
  user_id    uuid not null references public.profiles(id) on delete cascade,
  badge_code text not null references public.badges(code) on delete cascade,
  earned_at  timestamptz not null default now(),
  primary key (user_id, badge_code)
);

create table if not exists public.cheers (
  id            bigserial primary key,
  from_user     uuid not null references public.profiles(id) on delete cascade,
  to_user       uuid not null references public.profiles(id) on delete cascade,
  practice_date date not null,
  emoji         text not null check (emoji in ('👏','🔥','💪','🎤','❤️','⭐')),
  created_at    timestamptz not null default now(),
  unique (from_user, to_user, practice_date),
  check (from_user <> to_user)
);

-- ---------------------------------------------------------------------
-- 5) ແຈ້ງເຕືອນ
-- ---------------------------------------------------------------------
create table if not exists public.device_tokens (
  token      text primary key,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  platform   text,
  updated_at timestamptz not null default now()
);

create table if not exists public.notification_queue (
  id         bigserial primary key,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  kind       text not null,
  title      text not null,
  body       text not null,
  created_at timestamptz not null default now(),
  send_after timestamptz not null default now(),  -- ບໍ່ສົ່ງກ່ອນເວລານີ້ (ບໍ່ລົບກວນຕອນເດິກ)
  sent_at    timestamptz,
  error      text
);
create index if not exists notification_queue_unsent_idx
  on public.notification_queue (id) where sent_at is null;

alter table public.notification_queue add column if not exists send_after timestamptz not null default now();

create table if not exists public.notification_log (
  user_id  uuid not null references public.profiles(id) on delete cascade,
  kind     text not null,
  for_date date not null,
  primary key (user_id, kind, for_date)
);

-- ---------------------------------------------------------------------
-- 6) Badge ເລີ່ມຕົ້ນ
-- ---------------------------------------------------------------------
insert into public.badges (code, name, description, emoji, kind, threshold, sort) values
  ('first',     'ກ້າວທຳອິດ',      'ຊ້ອມຄັ້ງທຳອິດ',          '🌱', 'total',  1,   1),
  ('streak3',   'ເລີ່ມຕິດໃຈ',      'ຊ້ອມ 3 ມື້ຕິດຕໍ່ກັນ',     '🔥', 'streak', 3,   2),
  ('streak7',   'ໜຶ່ງອາທິດເຕັມ',   'ຊ້ອມ 7 ມື້ຕິດຕໍ່ກັນ',     '⭐', 'streak', 7,   3),
  ('streak14',  'ສອງອາທິດ',        'ຊ້ອມ 14 ມື້ຕິດຕໍ່ກັນ',    '🌟', 'streak', 14,  4),
  ('streak30',  'ນັກຮ້ອງຂະຫຍັນ',   'ຊ້ອມ 30 ມື້ຕິດຕໍ່ກັນ',    '🏅', 'streak', 30,  5),
  ('streak60',  'ສຽງເຫຼັກ',         'ຊ້ອມ 60 ມື້ຕິດຕໍ່ກັນ',    '🥈', 'streak', 60,  6),
  ('streak100', 'ຮ້ອຍມື້ບໍ່ຢຸດ',    'ຊ້ອມ 100 ມື້ຕິດຕໍ່ກັນ',   '🥇', 'streak', 100, 7),
  ('streak365', 'ໜຶ່ງປີເຕັມ',       'ຊ້ອມ 365 ມື້ຕິດຕໍ່ກັນ',   '👑', 'streak', 365, 8),
  ('total10',   'ຊ້ອມ 10 ຄັ້ງ',     'ຊ້ອມສຳເລັດຄົບ 10 ຄັ້ງ',   '🎵', 'total',  10,  9),
  ('total50',   'ຊ້ອມ 50 ຄັ້ງ',     'ຊ້ອມສຳເລັດຄົບ 50 ຄັ້ງ',   '🎶', 'total',  50,  10),
  ('total100',  'ຊ້ອມ 100 ຄັ້ງ',    'ຊ້ອມສຳເລັດຄົບ 100 ຄັ້ງ',  '🎤', 'total',  100, 11),
  ('total200',  'ຊ້ອມ 200 ຄັ້ງ',    'ຊ້ອມສຳເລັດຄົບ 200 ຄັ້ງ',  '🏆', 'total',  200, 12)
on conflict (code) do nothing;

-- =====================================================================
-- FUNCTIONS
-- =====================================================================

-- ມື້ນີ້ຕາມເວລາລາວ (ບໍ່ໃຊ້ໂມງຂອງມືຖື ເພື່ອກັນການໂກງ)
create or replace function public.app_today() returns date
language sql stable security definer set search_path = public as $$
  select (now() at time zone (select timezone from app_settings where id = 1))::date
$$;

create or replace function public.app_now_local() returns timestamp
language sql stable security definer set search_path = public as $$
  select now() at time zone (select timezone from app_settings where id = 1)
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin' and active)
$$;

-- ສ້າງ Profile ອັດຕະໂນມັດເມື່ອມີການສ້າງ User ໃໝ່
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_username text := lower(coalesce(nullif(new.raw_user_meta_data->>'username',''), split_part(new.email, '@', 1)));
  v_name     text := coalesce(nullif(new.raw_user_meta_data->>'display_name',''), v_username);
  v_role     text := coalesce(nullif(new.raw_app_meta_data->>'role',''), 'member');
  v_freezes  int;
begin
  if v_role not in ('admin','member') then v_role := 'member'; end if;
  insert into profiles (id, username, display_name, role) values (new.id, v_username, v_name, v_role);
  select freezes_per_month into v_freezes from app_settings where id = 1;
  insert into streaks (user_id, freezes_left, freezes_month)
  values (new.id, v_freezes, date_trunc('month', app_today())::date);
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- ຊຸດຄລິບຂອງມື້ (Admin ກຳນົດ ຫຼື ສຸ່ມອັດຕະໂນມັດ — ທຸກຄົນໄດ້ຊຸດດຽວກັນ)
-- ---------------------------------------------------------------------
create or replace function public.get_practice_set(p_date date default null)
returns table (pos int, id uuid, title text, youtube_id text, category text, duration_sec int, description text, is_auto boolean)
language plpgsql stable security definer set search_path = public as $$
declare
  d date := coalesce(p_date, app_today());
  n int;
begin
  if exists (select 1 from daily_schedule s join exercises e on e.id = s.exercise_id
             where s.practice_date = d and e.active) then
    return query
      select s.position, e.id, e.title, e.youtube_id, e.category, e.duration_sec, e.description, false
      from daily_schedule s join exercises e on e.id = s.exercise_id
      where s.practice_date = d and e.active
      order by s.position;
  else
    select auto_pick_count into n from app_settings where app_settings.id = 1;
    -- ເລືອກ 1 ຄລິບຕໍ່ໝວດ ຕາມລຳດັບ ວອມ → ຫາຍໃຈ → Scale → ... (ປ່ຽນທຸກມື້ແບບຄົງທີ່)
    return query
      with ranked as (
        select e.*, row_number() over (partition by e.category order by md5(d::text || e.id::text)) as rk
        from exercises e where e.active
      ), firsts as (
        select r.*, array_position(array['warmup','breathing','scale','diction','song','cooldown'], r.category) as cat_order
        from ranked r where r.rk = 1
      ), extra as (
        select r.*, 100 + row_number() over (order by md5(d::text || r.id::text)) as cat_order
        from ranked r where r.rk > 1
      ), allc as (
        select * from firsts union all select * from extra
      )
      select (row_number() over (order by a.cat_order) - 1)::int, a.id, a.title, a.youtube_id, a.category, a.duration_sec, a.description, true
      from allc a
      order by a.cat_order
      limit n;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- ປະມວນຜົນທ້າຍມື້: ໃຊ້ Freeze ອັດຕະໂນມັດ ຫຼື ຣີເຊັດ Streak
-- ---------------------------------------------------------------------
create or replace function public.process_day_end(p_day date) returns void
language plpgsql security definer set search_path = public as $$
declare
  st app_settings;
  r  record;
  v_month date := date_trunc('month', p_day)::date;
  v_morning timestamptz;
begin
  select * into st from app_settings where id = 1;
  -- ຂໍ້ຄວາມທ້າຍມື້ ສົ່ງຕອນເຊົ້າມື້ຖັດໄປ ແທນທີ່ຈະສົ່ງຕອນທ່ຽງຄືນ
  v_morning := ((p_day + 1) + st.default_reminder_time) at time zone st.timezone;

  -- ເຕີມ Freeze ເມື່ອຂຶ້ນເດືອນໃໝ່
  update streaks set freezes_left = st.freezes_per_month, freezes_month = v_month, updated_at = now()
  where freezes_month is null or freezes_month < v_month;

  for r in
    select s.*, p.display_name from streaks s join profiles p on p.id = s.user_id
    where p.active and s.current_streak > 0
      and (s.last_active_date is null or s.last_active_date < p_day)
    for update of s
  loop
    if r.last_active_date = p_day - 1 and r.freezes_left > 0 then
      update streaks set freezes_left = freezes_left - 1, last_active_date = p_day, updated_at = now()
      where user_id = r.user_id;
      insert into freeze_usage (user_id, used_for) values (r.user_id, p_day) on conflict do nothing;
      insert into notification_queue (user_id, kind, title, body, send_after) values (
        r.user_id, 'freeze_used', '🧊 ໃຊ້ Streak Freeze ໃຫ້ແລ້ວ',
        format('ມື້ວານບໍ່ໄດ້ຊ້ອມ ແຕ່ Streak 🔥 %s ມື້ຍັງຢູ່! ເຫຼືອ Freeze %s ຄັ້ງໃນເດືອນນີ້ — ມື້ນີ້ຢ່າລືມຊ້ອມເດີ້',
               r.current_streak, r.freezes_left - 1), v_morning);
    else
      update streaks set current_streak = 0, updated_at = now() where user_id = r.user_id;
      insert into notification_queue (user_id, kind, title, body, send_after) values (
        r.user_id, 'streak_lost', '💪 ບໍ່ເປັນຫຍັງເດີ້',
        format('Streak %s ມື້ຂາດໄປແລ້ວ ແຕ່ມື້ນີ້ເລີ່ມໃໝ່ໄດ້ສະເໝີ. ມາຊ້ອມກັນເລີຍ 🎤', r.current_streak), v_morning);
    end if;
  end loop;
end $$;

-- ປະມວນຜົນທຸກມື້ທີ່ຍັງຄ້າງ (ເອີ້ນເອງຈາກ cron ແລະ ຈາກແອັບ)
create or replace function public.process_pending_days() returns void
language plpgsql security definer set search_path = public as $$
declare
  d  date := app_today();
  lp date;
begin
  -- ກວດແບບໄວກ່ອນ (ບໍ່ລັອກ) — ສ່ວນຫຼາຍປະມວນຜົນແລ້ວ
  if (select last_processed_date from app_settings where id = 1) >= d - 1 then return; end if;
  select last_processed_date into lp from app_settings where id = 1 for update;
  if lp is null then
    update app_settings set last_processed_date = d - 1 where id = 1;
    return;
  end if;
  while lp < d - 1 loop
    lp := lp + 1;
    perform process_day_end(lp);
  end loop;
  update app_settings set last_processed_date = lp where id = 1 and last_processed_date is distinct from lp;
end $$;

-- ---------------------------------------------------------------------
-- ໝາຍວ່າຊ້ອມສຳເລັດ (ກວດເວລາທີ່ເບິ່ງແທ້ຢູ່ຝັ່ງ Server)
-- p_watched = {"<exercise_id>": ວິນາທີທີ່ເບິ່ງ, ...}
-- ---------------------------------------------------------------------
create or replace function public.complete_practice(p_watched jsonb)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  uid   uuid := auth.uid();
  d     date;
  st    app_settings;
  r     record;
  s     streaks;
  w     int;
  v_req int := 0;
  v_wat int := 0;
  v_ids uuid[] := '{}';
  v_new int;
  v_pts int;
  v_badges jsonb := '[]'::jsonb;
  v_missing text[] := '{}';
  v_done int;
  v_session int;
  v_complete boolean;
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  if not exists (select 1 from profiles where id = uid and active) then raise exception 'inactive_user'; end if;

  perform process_pending_days();
  d := app_today();
  select * into st from app_settings where id = 1;

  -- ມື້ນີ້ຄົບແລ້ວ
  if exists (select 1 from practice_logs where user_id = uid and practice_date = d and day_complete) then
    select * into s from streaks where user_id = uid;
    return jsonb_build_object('already', true, 'day_complete', true, 'streak', s.current_streak, 'best', s.best_streak,
                              'points', 0, 'total_points', s.total_points, 'new_badges', '[]'::jsonb,
                              'sessions_done', st.sessions_per_day, 'sessions_required', st.sessions_per_day);
  end if;

  for r in select * from get_practice_set(d) loop
    w := least(greatest(coalesce((p_watched->>r.id::text)::numeric, 0), 0), r.duration_sec)::int;
    if w < floor(r.duration_sec * st.completion_threshold) then
      v_missing := v_missing || r.title;
    end if;
    v_req := v_req + r.duration_sec;
    v_wat := v_wat + w;
    v_ids := v_ids || r.id;
  end loop;

  if cardinality(v_ids) = 0 then raise exception 'no_exercises'; end if;
  if cardinality(v_missing) > 0 then
    raise exception 'not_complete: %', array_to_string(v_missing, ', ');
  end if;

  insert into streaks (user_id, freezes_left, freezes_month)
  values (uid, st.freezes_per_month, date_trunc('month', d)::date) on conflict do nothing;
  select * into s from streaks where user_id = uid for update;   -- ລັອກ ກັນກົດຊ້ຳພ້ອມກັນ

  select count(*) into v_done from practice_logs where user_id = uid and practice_date = d;
  v_session := v_done + 1;
  v_complete := v_session >= st.sessions_per_day;
  v_pts := st.points_per_practice;

  if v_complete then
    if s.last_active_date = d - 1 then v_new := s.current_streak + 1;
    elsif s.last_active_date = d then v_new := greatest(s.current_streak, 1);
    else v_new := 1;
    end if;
    v_pts := v_pts + case when v_new % st.streak_bonus_every = 0 then st.streak_bonus_points else 0 end;
  end if;

  insert into practice_logs (user_id, practice_date, exercise_ids, watched_seconds, required_seconds, points,
                             session_no, day_complete)
  values (uid, d, v_ids, v_wat, v_req, v_pts, v_session, v_complete);

  if v_complete then
    update streaks set
      current_streak   = v_new,
      best_streak      = greatest(best_streak, v_new),
      last_active_date = d,
      total_points     = total_points + v_pts,
      total_practices  = total_practices + 1,
      updated_at       = now()
    where user_id = uid
    returning * into s;

    with ins as (
      insert into user_badges (user_id, badge_code)
      select uid, b.code from badges b
      where (b.kind = 'streak' and b.threshold <= s.current_streak)
         or (b.kind = 'total'  and b.threshold <= s.total_practices)
      on conflict do nothing
      returning badge_code
    )
    select coalesce(jsonb_agg(jsonb_build_object('code', b.code, 'name', b.name, 'emoji', b.emoji,
                                                 'description', b.description) order by b.sort), '[]'::jsonb)
    into v_badges
    from ins join badges b on b.code = ins.badge_code;
  else
    update streaks set total_points = total_points + v_pts, updated_at = now()
    where user_id = uid
    returning * into s;
  end if;

  return jsonb_build_object('already', false, 'day_complete', v_complete,
                            'sessions_done', v_session, 'sessions_required', st.sessions_per_day,
                            'streak', s.current_streak, 'best', s.best_streak,
                            'points', v_pts, 'total_points', s.total_points,
                            'total_practices', s.total_practices, 'new_badges', v_badges);
end $$;

-- ---------------------------------------------------------------------
-- ຂໍ້ມູນໜ້າຫຼັກ (ເອີ້ນຄັ້ງດຽວ ໄວສຳລັບເນັດຊ້າ)
-- ---------------------------------------------------------------------
create or replace function public.get_home() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  d   date;
  p   profiles;
  s   streaks;
  st  app_settings;
  v_log practice_logs;
  v_set jsonb;
  v_team_done int;
  v_team_total int;
  v_sessions int;
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  perform process_pending_days();
  d := app_today();
  select * into p from profiles where id = uid;
  select * into s from streaks where user_id = uid;
  select * into st from app_settings where id = 1;
  select * into v_log from practice_logs where user_id = uid and practice_date = d and day_complete;
  select count(*) into v_sessions from practice_logs where user_id = uid and practice_date = d;

  select coalesce(jsonb_agg(to_jsonb(x) order by x.pos), '[]'::jsonb) into v_set from get_practice_set(d) x;

  select count(*) filter (where l.id is not null), count(*)
  into v_team_done, v_team_total
  from profiles pr left join practice_logs l on l.user_id = pr.id and l.practice_date = d and l.day_complete
  where pr.active;

  return jsonb_build_object(
    'today', d,
    'now_local', app_now_local(),
    'profile', jsonb_build_object('id', p.id, 'username', p.username, 'display_name', p.display_name,
                                  'role', p.role, 'active', p.active, 'notify_enabled', p.notify_enabled,
                                  'reminder_time', coalesce(p.reminder_time, st.default_reminder_time),
                                  'danger_time', coalesce(p.danger_time, st.default_danger_time)),
    'done', v_log.id is not null,
    'sessions_done', least(v_sessions, st.sessions_per_day),
    'sessions_required', st.sessions_per_day,
    'completed_at', v_log.completed_at,
    'streak', jsonb_build_object(
        'current', coalesce(s.current_streak, 0),
        'best', coalesce(s.best_streak, 0),
        'freezes_left', coalesce(s.freezes_left, 0),
        'total_points', coalesce(s.total_points, 0),
        'total_practices', coalesce(s.total_practices, 0)),
    'set', v_set,
    'threshold', st.completion_threshold,
    'team_name', st.team_name,
    'team', jsonb_build_object('done', v_team_done, 'total', v_team_total)
  );
end $$;

-- ---------------------------------------------------------------------
-- Dashboard ທີມ
-- ---------------------------------------------------------------------
create or replace function public.team_today()
returns table (user_id uuid, display_name text, avatar_url text, role text, done boolean,
               completed_at timestamptz, current_streak int, cheers_count int, i_cheered boolean)
language sql stable security definer set search_path = public as $$
  select p.id, p.display_name, p.avatar_url, p.role,
         l.id is not null, l.completed_at,
         coalesce(s.current_streak, 0),
         (select count(*)::int from cheers c where c.to_user = p.id and c.practice_date = app_today()),
         exists (select 1 from cheers c where c.to_user = p.id and c.from_user = auth.uid()
                 and c.practice_date = app_today())
  from profiles p
  left join practice_logs l on l.user_id = p.id and l.practice_date = app_today() and l.day_complete
  left join streaks s on s.user_id = p.id
  where p.active and auth.uid() is not null
  order by (l.id is not null) desc, l.completed_at asc nulls last, p.display_name
$$;

create or replace function public.leaderboard(p_period text default 'week')
returns table (user_id uuid, display_name text, avatar_url text, points int, days int, current_streak int)
language sql stable security definer set search_path = public as $$
  with bounds as (
    select case when p_period = 'month' then date_trunc('month', app_today())::date
                else app_today() - (extract(isodow from app_today())::int - 1) end as start_d,
           app_today() as end_d
  )
  select p.id, p.display_name, p.avatar_url,
         coalesce(sum(l.points), 0)::int, (count(l.id) filter (where l.day_complete))::int, coalesce(max(s.current_streak), 0)::int
  from profiles p
  cross join bounds b
  left join practice_logs l on l.user_id = p.id and l.practice_date between b.start_d and b.end_d
  left join streaks s on s.user_id = p.id
  where p.active and auth.uid() is not null
  group by p.id, p.display_name, p.avatar_url
  order by 4 desc, 6 desc, p.display_name
$$;

-- ອັດຕາການຊ້ອມຂອງທີມ ອາທິດນີ້ (ນັບແຕ່ວັນຈັນ ຫາ ມື້ນີ້)
create or replace function public.team_stats() returns jsonb
language sql stable security definer set search_path = public as $$
  with b as (
    select app_today() - (extract(isodow from app_today())::int - 1) as start_d, app_today() as end_d
  ), m as (
    select p.id, greatest(b.start_d, (p.created_at at time zone (select timezone from app_settings where id=1))::date) as from_d, b.end_d
    from profiles p, b where p.active
  ), poss as (
    select coalesce(sum(greatest(end_d - from_d + 1, 0)), 0) as possible from m
  ), done as (
    select count(*) as done from practice_logs l join m on m.id = l.user_id
    where l.practice_date between m.from_d and m.end_d and l.day_complete
  )
  select jsonb_build_object(
    'week_possible', poss.possible,
    'week_done', done.done,
    'week_rate', case when poss.possible = 0 then 0 else round(done.done::numeric * 100 / poss.possible) end)
  from poss, done
  where auth.uid() is not null
$$;

-- ຂໍ້ມູນສະມາຊິກ 1 ຄົນ (ສຳລັບໜ້າ Profile)
create or replace function public.member_stats(p_user uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  uid uuid := coalesce(p_user, auth.uid());
  p profiles; s streaks;
begin
  if auth.uid() is null then raise exception 'not_authenticated'; end if;
  select * into p from profiles where id = uid;
  if p.id is null then raise exception 'not_found'; end if;
  select * into s from streaks where user_id = uid;
  return jsonb_build_object(
    'profile', jsonb_build_object('id', p.id, 'display_name', p.display_name, 'username', p.username,
                                  'role', p.role, 'avatar_url', p.avatar_url, 'created_at', p.created_at),
    'streak', jsonb_build_object('current', coalesce(s.current_streak,0), 'best', coalesce(s.best_streak,0),
                                 'freezes_left', coalesce(s.freezes_left,0),
                                 'total_points', coalesce(s.total_points,0),
                                 'total_practices', coalesce(s.total_practices,0)),
    'badges', (select coalesce(jsonb_agg(jsonb_build_object(
                   'code', b.code, 'name', b.name, 'emoji', b.emoji, 'description', b.description,
                   'earned_at', ub.earned_at) order by b.sort), '[]'::jsonb)
               from badges b left join user_badges ub on ub.badge_code = b.code and ub.user_id = uid),
    'freezes', (select coalesce(jsonb_agg(used_for order by used_for), '[]'::jsonb)
                from freeze_usage where user_id = uid and used_for > app_today() - 400),
    'today', app_today()
  );
end $$;

-- ---------------------------------------------------------------------
-- ໃຫ້ກຳລັງໃຈ (Cheer)
-- ---------------------------------------------------------------------
create or replace function public.send_cheer(p_to uuid, p_emoji text default '👏') returns void
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  d date := app_today();
  v_name text;
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  if uid = p_to then raise exception 'cannot_cheer_self'; end if;
  if not exists (select 1 from practice_logs where user_id = p_to and practice_date = d and day_complete) then
    raise exception 'not_practiced_yet';
  end if;
  insert into cheers (from_user, to_user, practice_date, emoji) values (uid, p_to, d, p_emoji)
  on conflict (from_user, to_user, practice_date) do nothing;
  if found then
    select display_name into v_name from profiles where id = uid;
    insert into notification_queue (user_id, kind, title, body)
    values (p_to, 'cheer', format('%s %s ໃຫ້ກຳລັງໃຈເຈົ້າ', p_emoji, v_name), 'ຊ້ອມເກັ່ງຫຼາຍ! ສູ້ຕໍ່ໄປເດີ້ 🎤');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- ລົງທະບຽນເຄື່ອງ ສຳລັບ Push Notification
-- ---------------------------------------------------------------------
create or replace function public.register_device(p_token text, p_platform text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not_authenticated'; end if;
  insert into device_tokens (token, user_id, platform, updated_at)
  values (p_token, auth.uid(), p_platform, now())
  on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
end $$;

create or replace function public.unregister_device(p_token text) returns void
language sql security definer set search_path = public as $$
  delete from device_tokens where token = p_token and user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------
-- ຫາການແຈ້ງເຕືອນທີ່ຮອດເວລາ (ເອີ້ນທຸກ 5 ນາທີ ຈາກ Edge Function)
-- ---------------------------------------------------------------------
create or replace function public.enqueue_due_notifications() returns int
language plpgsql security definer set search_path = public as $$
declare
  st   app_settings;
  t    timestamp;
  d    date;
  n    int := 0;
  k    int;
  v_hours int;
  v_minutes int;
  v_names text;
  v_cnt int;
  a    record;
begin
  perform process_pending_days();
  select * into st from app_settings where id = 1;
  t := app_now_local();
  d := t::date;
  v_hours := greatest(1, ceil(extract(epoch from (d + 1)::timestamp - t) / 3600.0)::int);
  select coalesce(round(sum(duration_sec) / 60.0), 0)::int into v_minutes from get_practice_set(d);

  -- (ກ) ແຈ້ງເຕືອນທຳມະດາ (ເຊົ້າ/ທ່ຽງ)
  with due as (
    select p.id from profiles p
    where p.active and p.notify_enabled
      and t::time >= coalesce(p.reminder_time, st.default_reminder_time)
      and t::time <  coalesce(p.danger_time, st.default_danger_time)
      and not exists (select 1 from practice_logs l where l.user_id = p.id and l.practice_date = d and l.day_complete)
  ), logged as (
    insert into notification_log (user_id, kind, for_date)
    select id, 'reminder', d from due
    on conflict do nothing
    returning user_id
  )
  insert into notification_queue (user_id, kind, title, body)
  select user_id, 'reminder',
         (array['🎤 ມາວອມສຽງກັນເນາະ!', '🎶 ເຖິງເວລາຊ້ອມສຽງແລ້ວ', '🎤 ສຽງຂອງເຈົ້າລໍຖ້າຢູ່'])[1 + floor(random() * 3)::int],
         format('ມື້ນີ້ຍັງບໍ່ທັນຊ້ອມເທື່ອ — ໃຊ້ເວລາພຽງ %s ນາທີເທົ່ານັ້ນ', greatest(v_minutes, 1))
  from logged;
  get diagnostics k = row_count; n := n + k;

  -- (ຂ) ແຈ້ງເຕືອນ Streak ໃກ້ຫາຍ
  with due as (
    select p.id, coalesce(s.current_streak, 0) as cs from profiles p
    left join streaks s on s.user_id = p.id
    where p.active and p.notify_enabled
      and t::time >= coalesce(p.danger_time, st.default_danger_time)
      and not exists (select 1 from practice_logs l where l.user_id = p.id and l.practice_date = d and l.day_complete)
  ), logged as (
    insert into notification_log (user_id, kind, for_date)
    select id, 'danger', d from due
    on conflict do nothing
    returning user_id
  )
  insert into notification_queue (user_id, kind, title, body)
  select due.id, 'danger',
         case when due.cs > 0 then format('⚠️ Streak 🔥 %s ມື້ ກຳລັງຈະຫາຍ!', due.cs)
              else '🎤 ຍັງທັນຢູ່ ມື້ນີ້!' end,
         case when due.cs > 0 then format('ເຫຼືອອີກປະມານ %s ຊົ່ວໂມງກ່ອນໝົດມື້. ຮີບຊ້ອມດຽວນີ້!', v_hours)
              else 'ຊ້ອມມື້ນີ້ເພື່ອເລີ່ມ Streak ໃໝ່ 🔥 ໃຊ້ເວລາບໍ່ດົນ' end
  from due join logged on logged.user_id = due.id;
  get diagnostics k = row_count; n := n + k;

  -- (ຄ) ແຈ້ງ Admin ເມື່ອມີສະມາຊິກຂາດຊ້ອມຕິດຕໍ່ກັນຫຼາຍມື້
  if t::time >= st.admin_alert_time then
    select string_agg(p.display_name, ', ' order by p.display_name), count(*)
    into v_names, v_cnt
    from profiles p
    where p.active
      and (p.created_at at time zone st.timezone)::date <= d - st.admin_alert_missed_days
      and not exists (select 1 from practice_logs l where l.user_id = p.id
                      and l.practice_date >= d - st.admin_alert_missed_days);
    if v_cnt > 0 then
      for a in select id from profiles where role = 'admin' and active loop
        insert into notification_log (user_id, kind, for_date) values (a.id, 'admin_alert', d)
        on conflict do nothing;
        if found then
          insert into notification_queue (user_id, kind, title, body)
          values (a.id, 'admin_alert', format('📋 ມີ %s ຄົນຂາດຊ້ອມ %s ມື້ຂຶ້ນໄປ', v_cnt, st.admin_alert_missed_days),
                  left(v_names, 300));
          n := n + 1;
        end if;
      end loop;
    end if;
  end if;

  -- ລຶບ log ເກົ່າ
  delete from notification_log where for_date < d - 60;
  delete from notification_queue where sent_at is not null and created_at < now() - interval '30 days';
  return n;
end $$;

-- ---------------------------------------------------------------------
-- ສຳລັບ Admin
-- ---------------------------------------------------------------------
create or replace function public.admin_update_member(p_user uuid, p_role text default null,
                                                     p_active boolean default null,
                                                     p_display_name text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin_only'; end if;
  if p_user = auth.uid() and (p_role = 'member' or p_active = false) then
    raise exception 'cannot_demote_self';
  end if;
  update profiles set
    role = coalesce(p_role, role),
    active = coalesce(p_active, active),
    display_name = coalesce(nullif(trim(p_display_name), ''), display_name)
  where id = p_user;
end $$;

create or replace function public.admin_set_schedule(p_date date, p_exercise_ids uuid[]) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin_only'; end if;
  delete from daily_schedule where practice_date = p_date;
  insert into daily_schedule (practice_date, position, exercise_id)
  select p_date, (u.ord - 1)::int, u.eid
  from unnest(p_exercise_ids) with ordinality as u(eid, ord);
end $$;

create or replace function public.admin_report(p_from date, p_to date)
returns table (user_id uuid, display_name text, username text, days_practiced int, possible_days int,
               rate int, points int, current_streak int, best_streak int, freezes_used int,
               last_practice date)
language plpgsql stable security definer set search_path = public as $$
declare tz text;
begin
  if not is_admin() then raise exception 'admin_only'; end if;
  select timezone into tz from app_settings where id = 1;
  return query
    with m as (
      select p.*, greatest(p_from, (p.created_at at time zone tz)::date) as from_d,
             least(p_to, app_today()) as to_d
      from profiles p where p.active
    )
    select m.id, m.display_name, m.username,
           (select count(*)::int from practice_logs l where l.user_id = m.id and l.day_complete and l.practice_date between p_from and p_to),
           greatest(m.to_d - m.from_d + 1, 0)::int,
           case when m.to_d - m.from_d + 1 <= 0 then 0
                else round((select count(*) from practice_logs l where l.user_id = m.id and l.day_complete
                            and l.practice_date between m.from_d and m.to_d) * 100.0
                           / (m.to_d - m.from_d + 1))::int end,
           (select coalesce(sum(l.points),0)::int from practice_logs l where l.user_id = m.id and l.practice_date between p_from and p_to),
           coalesce(s.current_streak, 0), coalesce(s.best_streak, 0),
           (select count(*)::int from freeze_usage f where f.user_id = m.id and f.used_for between p_from and p_to),
           (select max(l.practice_date) from practice_logs l where l.user_id = m.id and l.day_complete)
    from m left join streaks s on s.user_id = m.id
    order by 6 desc, m.display_name;
end $$;

-- =====================================================================
-- ROW LEVEL SECURITY
-- =====================================================================
alter table public.app_settings       enable row level security;
alter table public.profiles           enable row level security;
alter table public.exercises          enable row level security;
alter table public.daily_schedule     enable row level security;
alter table public.practice_logs      enable row level security;
alter table public.practice_notes     enable row level security;
alter table public.streaks            enable row level security;
alter table public.freeze_usage       enable row level security;
alter table public.badges             enable row level security;
alter table public.user_badges        enable row level security;
alter table public.cheers             enable row level security;
alter table public.device_tokens      enable row level security;
alter table public.notification_queue enable row level security;
alter table public.notification_log   enable row level security;

-- ລ້າງ policy ເກົ່າ (ກໍລະນີ Run ຊ້ຳ)
do $$ declare r record; begin
  for r in select policyname, tablename from pg_policies where schemaname = 'public' loop
    execute format('drop policy if exists %I on public.%I', r.policyname, r.tablename);
  end loop;
end $$;

create policy settings_read  on public.app_settings for select to authenticated using (true);
create policy settings_admin on public.app_settings for update to authenticated using (is_admin()) with check (is_admin());

create policy profiles_read on public.profiles for select to authenticated using (true);
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

create policy exercises_read  on public.exercises for select to authenticated using (true);
create policy exercises_admin on public.exercises for all to authenticated using (is_admin()) with check (is_admin());

create policy schedule_read  on public.daily_schedule for select to authenticated using (true);
create policy schedule_admin on public.daily_schedule for all to authenticated using (is_admin()) with check (is_admin());

create policy logs_read on public.practice_logs for select to authenticated using (true);

create policy notes_read  on public.practice_notes for select to authenticated using (user_id = auth.uid() or is_admin());
create policy notes_write on public.practice_notes for insert to authenticated with check (user_id = auth.uid());
create policy notes_update on public.practice_notes for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy streaks_read on public.streaks for select to authenticated using (true);
create policy freeze_read  on public.freeze_usage for select to authenticated using (true);
create policy badges_read  on public.badges for select to authenticated using (true);
create policy ubadges_read on public.user_badges for select to authenticated using (true);
create policy cheers_read  on public.cheers for select to authenticated using (true);
create policy tokens_read  on public.device_tokens for select to authenticated using (user_id = auth.uid());
-- notification_queue / notification_log: ບໍ່ມີ policy = ມີແຕ່ Server ເທົ່ານັ້ນທີ່ເຂົ້າເຖິງໄດ້

-- ໃຫ້ສິດເຂົ້າເຖິງຕາຕະລາງຢ່າງຊັດເຈນ (ເຖິງແມ່ນປິດ "Grant API access to new tables automatically")
-- ຄວາມປອດໄພແທ້ຄວບຄຸມດ້ວຍ RLS policy ຂ້າງເທິງ
grant usage on schema public to anon, authenticated, service_role;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant all on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to authenticated, service_role;
revoke all on all tables in schema public from anon;

-- ສະມາຊິກແກ້ໄດ້ສະເພາະບາງຊ່ອງຂອງຕົນເອງ (ບໍ່ສາມາດປ່ຽນ role ເອງໄດ້)
revoke update on public.profiles from authenticated, anon;
grant update (display_name, avatar_url, notify_enabled, reminder_time, danger_time)
  on public.profiles to authenticated;

-- ບໍ່ໃຫ້ຄົນທີ່ບໍ່ໄດ້ login ເອີ້ນ function ໃດໆ
revoke execute on all functions in schema public from public, anon;
grant execute on function
  public.app_today(), public.app_now_local(), public.is_admin(), public.get_practice_set(date),
  public.complete_practice(jsonb), public.get_home(), public.team_today(), public.leaderboard(text),
  public.team_stats(), public.member_stats(uuid), public.send_cheer(uuid, text),
  public.register_device(text, text), public.unregister_device(text),
  public.admin_update_member(uuid, text, boolean, text), public.admin_set_schedule(date, uuid[]),
  public.admin_report(date, date)
to authenticated;
-- ຟັງຊັນພາຍໃນ: ໃຫ້ແຕ່ service_role (Edge Function) ເອີ້ນ
revoke execute on function public.process_day_end(date), public.enqueue_due_notifications(),
  public.process_pending_days(), public.handle_new_user() from authenticated;
grant execute on function public.enqueue_due_notifications(), public.process_pending_days() to service_role;
