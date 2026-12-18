-- 수학 기출 오답노트: Supabase SQL Editor 에 통째로 붙여 넣고 Run 하세요.
create table if not exists public.ohdap_profile (
  user_id uuid primary key references auth.users on delete cascade default auth.uid(),
  sid text not null default '',
  name text not null default '',
  tries jsonb not null default '{}'::jsonb,
  is_teacher boolean not null default false,
  updated_at timestamptz not null default now()
);
create table if not exists public.ohdap_notes (
  user_id uuid not null references auth.users on delete cascade default auth.uid(),
  pid text not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, pid)
);
alter table public.ohdap_profile enable row level security;
alter table public.ohdap_notes enable row level security;

create or replace function public.ohdap_is_teacher() returns boolean
  language sql security definer stable set search_path = public as
  $$ select coalesce((select is_teacher from public.ohdap_profile where user_id = auth.uid()), false) $$;
-- 학생은 자기 것만 읽고 쓴다
create policy "own profile" on public.ohdap_profile for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id and (is_teacher = false or public.ohdap_is_teacher()));
create policy "own notes" on public.ohdap_notes for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 선생님(is_teacher = true)은 모든 학생 것을 읽을 수 있다 (나중에 선생님 화면용)
create policy "teacher reads profiles" on public.ohdap_profile for select using (public.ohdap_is_teacher());
create policy "teacher reads notes" on public.ohdap_notes for select using (public.ohdap_is_teacher());

-- 로그인한 학생이 페이지에서 표를 읽고 쓸 수 있게 허락 (어느 행인지는 위 RLS 규칙이 막아 줌)
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.ohdap_profile, public.ohdap_notes to authenticated;
grant execute on function public.ohdap_is_teacher() to authenticated;

-- 선생님 관리 화면 기능은 teacher-setup.sql 에 있어요.
