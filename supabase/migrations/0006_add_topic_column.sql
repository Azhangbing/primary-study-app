-- 为云端 questions 表补充 topic 专题分类字段与索引（对齐 v0.4.0+5）
alter table public.questions add column if not exists topic text not null default '综合';
create index if not exists idx_questions_topic on public.questions (grade, semester, subject, topic) where is_active;
