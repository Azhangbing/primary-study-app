-- 修复 Supabase 新版默认权限：显式授予 anon/authenticated 最小必要表权限
grant usage on schema public to anon, authenticated;

grant select on
  public.textbook_versions,
  public.curriculum_nodes,
  public.knowledge_points,
  public.questions,
  public.app_releases
to anon, authenticated;

grant select, insert, update, delete on
  public.practice_sessions,
  public.practice_attempts,
  public.wrong_book
to authenticated;
