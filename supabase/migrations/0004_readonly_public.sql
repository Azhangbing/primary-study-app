-- 切换为纯公开只读云端模式：收回学习记录表所有客户端权限与策略，仅保留公开题库/目录/版本只读。
drop policy if exists "auth_manage_sessions" on public.practice_sessions;
drop policy if exists "auth_manage_attempts" on public.practice_attempts;
drop policy if exists "auth_manage_wrong_book" on public.wrong_book;

revoke all on public.practice_sessions from anon, authenticated;
revoke all on public.practice_attempts from anon, authenticated;
revoke all on public.wrong_book from anon, authenticated;

-- 同时清理此前 API 冒烟测试产生的临时匿名账号（如有），不影响任何业务表
delete from auth.users where is_anonymous = true;
