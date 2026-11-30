-- ===== تصنيف المنشآت (جامعية / خارجية) وحالة الأعضاء الطلابية =====
-- التصنيف التلقائي يعتمد على نطاق بريد العضو؛ هذان الجدولان يحفظان تعديلات الإدارة اليدوية فقط.
-- شغّله مرة واحدة في Supabase SQL Editor.

create table if not exists company_class (
  form_id    uuid primary key references verification_forms(id) on delete cascade,
  qu_student text check (qu_student in ('yes','no')),   -- شركة طلاب جامعة القصيم: تعديل يدوي (null = تلقائي)
  any_univ   text check (any_univ   in ('yes','no')),   -- شركة طلاب أي جامعة: تعديل يدوي (null = تلقائي)
  note       text,
  updated_at timestamptz not null default now()
);
create table if not exists member_class (
  member_id  bigint primary key references team_members(id) on delete cascade,
  status     text not null check (status in ('qu','other','no')),  -- طالب جامعة القصيم / طالب جامعة أخرى / غير طالب
  updated_at timestamptz not null default now()
);
alter table company_class enable row level security;
alter table member_class  enable row level security;
drop policy if exists "admin all company_class" on company_class;
create policy "admin all company_class" on company_class for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());
drop policy if exists "admin all member_class" on member_class;
create policy "admin all member_class" on member_class for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());
