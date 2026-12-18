-- 수학 기출 오답노트: 선생님 관리 화면용. SQL Editor 에 통째로 붙여 넣고 Run 하세요.
-- (supabase-setup.sql 을 먼저 실행한 뒤에 실행)

-- 학생 비밀번호 바꾸기 (선생님만)
create or replace function public.ohdap_reset_pw(p_sid text, p_pw text) returns void
  language plpgsql security definer set search_path = public, extensions, auth as $$
begin
  if not public.ohdap_is_teacher() then raise exception '선생님 계정만 할 수 있어요'; end if;
  if length(coalesce(p_pw,'')) < 6 then raise exception '비밀번호는 6자 이상이에요'; end if;
  update auth.users set encrypted_password = extensions.crypt(p_pw, extensions.gen_salt('bf')), updated_at = now()
   where email = 's' || p_sid || '@ohdap.school';
  if not found then raise exception '그 학번 계정이 없어요'; end if;
end $$;

-- 학생 계정 지우기 (오답노트도 함께 지워짐, 선생님만, 선생님 계정은 못 지움)
create or replace function public.ohdap_delete_student(p_sid text) returns void
  language plpgsql security definer set search_path = public, auth as $$
declare uid uuid;
begin
  if not public.ohdap_is_teacher() then raise exception '선생님 계정만 할 수 있어요'; end if;
  select id into uid from auth.users where email = 's' || p_sid || '@ohdap.school';
  if uid is null then raise exception '그 학번 계정이 없어요'; end if;
  if exists (select 1 from public.ohdap_profile where user_id = uid and is_teacher) then raise exception '선생님 계정은 여기서 지울 수 없어요'; end if;
  delete from auth.users where id = uid;
end $$;

revoke all on function public.ohdap_reset_pw(text, text) from public, anon;
revoke all on function public.ohdap_delete_student(text) from public, anon;
grant execute on function public.ohdap_reset_pw(text, text) to authenticated;
grant execute on function public.ohdap_delete_student(text) to authenticated;
