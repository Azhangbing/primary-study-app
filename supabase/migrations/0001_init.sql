-- 小学学习宝 (primary-study-app) Supabase PostgreSQL 初始化脚本
-- 在 Supabase SQL Editor 中执行，或通过 Supabase 插件/CLI 推送 migration。

-- 1. 教材版本
create table if not exists public.textbook_versions (
  id text primary key,                 -- 例如: tongbian_2026_zh, renjiao_2026_math, pep_2026_en
  subject text not null check (subject in ('chinese', 'math', 'english')),
  publisher text not null,
  edition_year int not null,
  display_name text not null,
  created_at timestamptz not null default now()
);

-- 2. 课程树节点（年级 → 学期 → 单元 → 课 → 知识点容器）
create table if not exists public.curriculum_nodes (
  id text primary key,                 -- 例如: math_g4a_u4
  edition_id text not null references public.textbook_versions(id) on delete cascade,
  grade int not null check (grade between 1 and 6),
  semester text not null check (semester in ('up', 'down')),
  subject text not null check (subject in ('chinese', 'math', 'english')),
  parent_id text references public.curriculum_nodes(id) on delete cascade,
  node_type text not null check (node_type in ('unit', 'lesson', 'section')),
  title text not null,
  subtitle text default '',
  sort_order int not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists idx_curriculum_lookup
  on public.curriculum_nodes (grade, semester, subject, sort_order);

-- 3. 知识点讲解
create table if not exists public.knowledge_points (
  id text primary key,                 -- 例如: math_g4a_u4_kp01
  edition_id text not null references public.textbook_versions(id) on delete cascade,
  node_id text not null references public.curriculum_nodes(id) on delete cascade,
  grade int not null check (grade between 1 and 6),
  semester text not null check (semester in ('up', 'down')),
  subject text not null check (subject in ('chinese', 'math', 'english')),
  title text not null,
  summary text not null default '',
  difficulty int not null default 1 check (difficulty between 1 and 3),
  tags jsonb not null default '[]'::jsonb,
  blocks jsonb not null default '[]'::jsonb, -- 富内容块: concept/tip/example/pitfall/vocab/poem/svg
  version int not null default 1,
  updated_at timestamptz not null default now()
);

create index if not exists idx_kp_lookup
  on public.knowledge_points (grade, semester, subject, node_id);
create index if not exists idx_kp_updated
  on public.knowledge_points (updated_at);

-- 4. 题库
create table if not exists public.questions (
  id text primary key,                 -- 例如: q_math_g4a_u4_001
  edition_id text not null references public.textbook_versions(id) on delete cascade,
  node_id text not null references public.curriculum_nodes(id) on delete cascade,
  grade int not null check (grade between 1 and 6),
  semester text not null check (semester in ('up', 'down')),
  subject text not null check (subject in ('chinese', 'math', 'english')),
  knowledge_point_ids jsonb not null default '[]'::jsonb,
  q_type text not null check (q_type in ('single_choice', 'fill_blank', 'true_false', 'short_answer')),
  difficulty int not null default 1 check (difficulty between 1 and 3),
  source_tag text not null default '',
  stem text not null,
  media jsonb not null default '{}'::jsonb,       -- { svg?: string, audio_text?: string, audio_url?: string }
  options jsonb not null default '[]'::jsonb,     -- [{ key: 'A', text: '...' }]
  answer text not null,
  answer_aliases jsonb not null default '[]'::jsonb,
  explanation jsonb not null default '{}'::jsonb, -- { steps: string[], key_point: string }
  verified_by text not null default 'manual',     -- sympy / rule / manual / llm+review
  is_active boolean not null default true,
  version int not null default 1,
  updated_at timestamptz not null default now()
);

create index if not exists idx_questions_lookup
  on public.questions (grade, semester, subject, node_id) where is_active;
create index if not exists idx_questions_updated
  on public.questions (updated_at);

-- 5. 练习会话（按家庭/设备同步，自家使用可用固定 profile_id 或 Supabase Auth）
create table if not exists public.practice_sessions (
  id text primary key,
  profile_id text not null default 'default_child',
  mode text not null,                  -- unit / kp / daily / mixed / wrong_redo / generated
  grade int not null,
  semester text not null,
  subject text not null,
  title text not null,
  total_count int not null default 0,
  correct_count int not null default 0,
  duration_sec int not null default 0,
  started_at timestamptz not null,
  finished_at timestamptz,
  updated_at timestamptz not null default now()
);

create index if not exists idx_sessions_profile
  on public.practice_sessions (profile_id, started_at desc);

-- 6. 逐题作答历史（保留题目快照，避免题库修订后历史错位）
create table if not exists public.practice_attempts (
  id text primary key,
  session_id text not null references public.practice_sessions(id) on delete cascade,
  profile_id text not null default 'default_child',
  question_id text not null,
  subject text not null,
  grade int not null,
  user_answer text not null default '',
  is_correct boolean not null,
  self_graded boolean not null default false,
  snapshot jsonb not null,             -- 作答时的题目完整快照
  answered_at timestamptz not null default now()
);

create index if not exists idx_attempts_session
  on public.practice_attempts (session_id);
create index if not exists idx_attempts_profile_time
  on public.practice_attempts (profile_id, answered_at desc);

-- 7. 错题本与间隔复习状态
create table if not exists public.wrong_book (
  profile_id text not null default 'default_child',
  question_id text not null,
  subject text not null,
  grade int not null,
  wrong_count int not null default 1,
  consecutive_correct int not null default 0,
  mastered boolean not null default false,
  last_wrong_at timestamptz not null default now(),
  next_review_at timestamptz,
  snapshot jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (profile_id, question_id)
);

-- 8. 应用版本发布表（供 Android App 启动时检测更新弹框，作为 GitHub Releases 的镜像/主通道）
create table if not exists public.app_releases (
  id bigserial primary key,
  platform text not null default 'android' check (platform in ('android')),
  version_name text not null,          -- 语义化版本，例如 0.2.0
  version_code int not null unique,    -- 递增构建号，例如 2（对应 pubspec.yaml 的 +2）
  min_supported_code int not null default 1,
  apk_url text not null,               -- APK 直链（GitHub Releases 资产或 Supabase Storage）
  release_page_url text,               -- Release 详情页（浏览器兜底下载）
  sha256 text,
  file_size_mb numeric(6,2),
  changelog text not null default '',  -- Markdown / 纯文本更新说明
  is_force boolean not null default false,
  is_published boolean not null default true,
  published_at timestamptz not null default now()
);

create index if not exists idx_releases_latest
  on public.app_releases (platform, is_published, version_code desc);

-- Row Level Security（RLS）基础策略
-- 公开只读课程/知识点/题库/已发布版本；练习记录允许认证用户或受控家庭模式按需调整。
alter table public.textbook_versions enable row level security;
alter table public.curriculum_nodes enable row level security;
alter table public.knowledge_points enable row level security;
alter table public.questions enable row level security;
alter table public.app_releases enable row level security;
alter table public.practice_sessions enable row level security;
alter table public.practice_attempts enable row level security;
alter table public.wrong_book enable row level security;

drop policy if exists "public_read_versions" on public.textbook_versions;
create policy "public_read_versions" on public.textbook_versions for select using (true);

drop policy if exists "public_read_nodes" on public.curriculum_nodes;
create policy "public_read_nodes" on public.curriculum_nodes for select using (true);

drop policy if exists "public_read_kps" on public.knowledge_points;
create policy "public_read_kps" on public.knowledge_points for select using (true);

drop policy if exists "public_read_questions" on public.questions;
create policy "public_read_questions" on public.questions for select using (is_active = true);

drop policy if exists "public_read_releases" on public.app_releases;
create policy "public_read_releases" on public.app_releases for select using (is_published = true);

-- 自家孩子使用的便捷策略：建议上线前开启 Supabase Auth 匿名登录并把 auth.uid() 绑定到 profile_id。
-- 下面先限制仅 authenticated 角色读写练习历史/错题（避免匿名公网写入风险）。
drop policy if exists "auth_manage_sessions" on public.practice_sessions;
create policy "auth_manage_sessions" on public.practice_sessions
  for all to authenticated using (true) with check (true);

drop policy if exists "auth_manage_attempts" on public.practice_attempts;
create policy "auth_manage_attempts" on public.practice_attempts
  for all to authenticated using (true) with check (true);

drop policy if exists "auth_manage_wrong_book" on public.wrong_book;
create policy "auth_manage_wrong_book" on public.wrong_book
  for all to authenticated using (true) with check (true);

-- 初始化教材版本种子数据
insert into public.textbook_versions (id, subject, publisher, edition_year, display_name)
values
  ('tongbian_2026_zh', 'chinese', '统编版（人民教育出版社）', 2026, '统编版语文（2026新版）'),
  ('renjiao_2026_math', 'math', '人民教育出版社', 2026, '人教版数学（2026新版）'),
  ('pep_2026_en', 'english', '人民教育出版社（PEP）', 2026, '人教版PEP英语（2026新版）')
on conflict (id) do nothing;

-- 最小必要表权限（适配 Supabase 新版 Postgres 默认权限）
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
