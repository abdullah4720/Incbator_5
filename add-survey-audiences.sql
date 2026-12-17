-- ===== استبيانات المرشدين والمحكّمين والشركاء + شهادة شكر وتقدير لكل فئة =====
-- شغّله بعد add-survey.sql و add-survey-project.sql (آمن للإعادة). لا يمس استبيان المشاركين وإجاباته.
-- المرشدون والشركاء: رابط عام واحد لكل فئة، والدخول بالجوال + البريد المسجّلين في قائمة تديرها من لوحة التحكم
--   (يُطابَق آخر 9 أرقام من الجوال والبريد دون حساسية لحالة الأحرف، كما في استبيان المشاركين). الرابط الشخصي القديم (token) يبقى يعمل.
-- المحكّمون: من داخل بوابة المحكّم، ويُتحقق من الهوية بنفس بيانات الدخول (verify_judge_login).

alter table survey_questions add column if not exists audience text not null default 'participant';
alter table survey_questions drop constraint if exists survey_questions_audience_check;
alter table survey_questions add constraint survey_questions_audience_check check (audience in ('participant','mentor','judge','partner'));

create table if not exists survey_aud_settings (
  audience text primary key check (audience in ('mentor','judge','partner')),
  is_open boolean not null default false,
  title text, intro text, thanks text, cert_title text, cert_body text,
  cert_signers jsonb not null default '[]'::jsonb
);
insert into survey_aud_settings (audience, title, intro, thanks, cert_title, cert_body) values
  ($q$mentor$q$,$q$استبيان المرشدين — حاضنة ابتكار 5$q$,$q$نشكر لكم جهودكم مرشدين في الحاضنة. يستغرق الاستبيان نحو 4 دقائق، وبعد إرساله تُتاح لكم شهادة شكر وتقدير مباشرة.$q$,$q$نشكر لكم إرشادكم للفرق وتفاعلكم. تم استلام إجاباتكم، وشهادة الشكر والتقدير جاهزة أدناه.$q$,$q$شهادة شكر وتقدير$q$,$q$تتقدم حاضنة ابتكار في نسختها الخامسة بخالص الشكر والتقدير إلى\n{الاسم}\nعلى جهوده في إرشاد الفرق المشاركة وإسهامه في نجاح البرنامج.\nمع خالص التقدير والتمنيات بدوام التوفيق.$q$),
  ($q$judge$q$,$q$استبيان المحكّمين — حاضنة ابتكار 5$q$,$q$نشكر لكم جهودكم محكّمين في الحاضنة. يستغرق الاستبيان نحو 4 دقائق، وبعد إرساله تُتاح لكم شهادة شكر وتقدير مباشرة.$q$,$q$نشكر لكم تحكيمكم وتفاعلكم. تم استلام إجاباتكم، وشهادة الشكر والتقدير جاهزة أدناه.$q$,$q$شهادة شكر وتقدير$q$,$q$تتقدم حاضنة ابتكار في نسختها الخامسة بخالص الشكر والتقدير إلى\n{الاسم}\nعلى جهوده في تحكيم المشاريع المشاركة وإسهامه في نجاح البرنامج.\nمع خالص التقدير والتمنيات بدوام التوفيق.$q$),
  ($q$partner$q$,$q$استبيان الشركاء — حاضنة ابتكار 5$q$,$q$نشكر لكم شراكتكم مع الحاضنة. يستغرق الاستبيان نحو 4 دقائق، وبعد إرساله تُتاح لكم شهادة شكر وتقدير مباشرة.$q$,$q$نشكر لكم شراكتكم وتفاعلكم. تم استلام إجاباتكم، وشهادة الشكر والتقدير جاهزة أدناه.$q$,$q$شهادة شكر وتقدير$q$,$q$تتقدم حاضنة ابتكار في نسختها الخامسة بخالص الشكر والتقدير إلى\n{الاسم}\nعن {الجهة}\nعلى شراكتها ودعمها للمبتكرين وإسهامها في نجاح البرنامج.\nمع خالص التقدير والتمنيات بدوام التوفيق.$q$)
on conflict (audience) do nothing;

create table if not exists survey_mentors (
  id uuid primary key default gen_random_uuid(),
  token uuid not null unique default gen_random_uuid(),
  full_name text not null, org text, phone text, email text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
-- الجدول يضم المرشدين والشركاء (aud) — لكل شخص جوال وبريد للدخول
alter table survey_mentors add column if not exists aud text not null default 'mentor';
alter table survey_mentors drop constraint if exists survey_mentors_aud_check;
alter table survey_mentors add constraint survey_mentors_aud_check check (aud in ('mentor','partner'));
alter table survey_mentors add column if not exists job_title text;
create table if not exists survey_aud_responses (
  id bigserial primary key,
  audience text not null check (audience in ('mentor','judge','partner')),
  ref_id text,                                   -- معرّف المرشد/المحكّم/الشريك المسجّل (null للإجابات القديمة المفتوحة)
  full_name text not null, org text, job_title text,
  answers jsonb not null default '{}'::jsonb,
  submitted_at timestamptz not null default now(),
  cert_code text not null unique
);
create unique index if not exists uq_survey_aud_ref on survey_aud_responses(audience, ref_id) where ref_id is not null;
alter table survey_aud_settings enable row level security;
alter table survey_mentors enable row level security;
alter table survey_aud_responses enable row level security;
drop policy if exists "admin all survey aud settings" on survey_aud_settings;
create policy "admin all survey aud settings" on survey_aud_settings for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());
drop policy if exists "admin all survey mentors" on survey_mentors;
create policy "admin all survey mentors" on survey_mentors for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());
drop policy if exists "admin all survey aud responses" on survey_aud_responses;
create policy "admin all survey aud responses" on survey_aud_responses for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());

-- الأسئلة الافتراضية لكل فئة (تُزرع مرة واحدة فقط)
insert into survey_questions (qkey, section, order_index, label, hint, qtype, options, required, condition, scope, audience)
select * from (values
  ($q$m_teams$q$,$q$تجربة الإرشاد$q$,1000,$q$كم عدد الفرق التي أرشدتها في البرنامج؟$q$,null,$q$number$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$m_hours$q$,$q$تجربة الإرشاد$q$,1001,$q$كم ساعة إرشاد قدّمتها تقريبًا (إجمالي)؟$q$,$q$تقدير تقريبي يكفي$q$,$q$number$q$,$q$[]$q$::jsonb,false,null,'member',$q$mentor$q$),
  ($q$m_org$q$,$q$تجربة الإرشاد$q$,1002,$q$ما تقييمك لتنظيم برنامج الإرشاد والتواصل مع فريق الحاضنة؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$m_mat$q$,$q$تجربة الإرشاد$q$,1003,$q$ما تقييمك للمعلومات والمواد المقدّمة لك عن الفرق؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$m_commit$q$,$q$الفرق المُرشَدة$q$,1004,$q$ما تقييمك لالتزام الفرق وتفاعلها مع الإرشاد؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$m_ready$q$,$q$الفرق المُرشَدة$q$,1005,$q$ما تقييمك لمستوى جاهزية المشاريع التي أرشدتها؟$q$,$q$1 = فكرة أولية ... 5 = جاهزة للسوق$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$m_gaps$q$,$q$الفرق المُرشَدة$q$,1006,$q$ما أبرز جوانب الضعف التي لاحظتها لدى الفرق؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["نموذج العمل والإيرادات", "فهم السوق والعملاء", "الجانب التقني وبناء المنتج", "العرض والتقديم", "التمويل والتسعير", "الملكية الفكرية", "بناء الفريق وتوزيع الأدوار"]$q$::jsonb,false,null,'member',$q$mentor$q$),
  ($q$m_strength$q$,$q$الفرق المُرشَدة$q$,1007,$q$ما أبرز نقاط القوة التي لاحظتها لدى الفرق؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null,'member',$q$mentor$q$),
  ($q$m_obst$q$,$q$التحديات والتطوير$q$,1008,$q$ما التحديات التي واجهتها في الإرشاد؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["ضيق الوقت", "ضعف التزام الفرق", "عدم وضوح المخرجات المطلوبة", "صعوبة التواصل مع الفرق", "قلة الأدوات والمصادر", "لم أواجه تحديات"]$q$::jsonb,false,null,'member',$q$mentor$q$),
  ($q$m_improve$q$,$q$التحديات والتطوير$q$,1009,$q$ما مقترحاتك لتطوير برنامج الإرشاد في النسخ القادمة؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null,'member',$q$mentor$q$),
  ($q$m_again$q$,$q$التحديات والتطوير$q$,1010,$q$هل ترغب في الاستمرار مرشدًا في النسخ القادمة؟$q$,null,$q$yesno$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$m_nps$q$,$q$التحديات والتطوير$q$,1011,$q$ما احتمال أن توصي زملاءك بالمشاركة مرشدين في الحاضنة؟$q$,$q$0 = لن أوصي إطلاقًا ... 10 = سأوصي بشدة$q$,$q$scale10$q$,$q$[]$q$::jsonb,true,null,'member',$q$mentor$q$),
  ($q$j_criteria$q$,$q$معايير التحكيم والمنصة$q$,1012,$q$ما تقييمك لوضوح معايير التحكيم وسهولة تطبيقها؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_portal$q$,$q$معايير التحكيم والمنصة$q$,1013,$q$ما تقييمك لسهولة استخدام بوابة المحكّم؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_comm$q$,$q$معايير التحكيم والمنصة$q$,1014,$q$ما تقييمك للتواصل والتنسيق مع إدارة البرنامج؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_quality$q$,$q$المشاريع وحمل التحكيم$q$,1015,$q$ما تقييمك لجودة ملفات المشاريع وتوثيقها؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_info$q$,$q$المشاريع وحمل التحكيم$q$,1016,$q$هل كانت المعلومات المقدّمة عن كل مشروع كافية لإصدار حكم عادل؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_load$q$,$q$المشاريع وحمل التحكيم$q$,1017,$q$كيف تجد عدد المشاريع المُسندة إليك؟$q$,null,$q$single$q$,$q$["قليل", "مناسب", "كثير", "كثير جدًا"]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_time$q$,$q$المشاريع وحمل التحكيم$q$,1018,$q$هل كانت المدة المتاحة للتحكيم كافية؟$q$,null,$q$single$q$,$q$["نعم كافية", "كافية بصعوبة", "غير كافية"]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_level$q$,$q$المشاريع وحمل التحكيم$q$,1019,$q$ما تقييمك لمستوى المشاريع بوجه عام؟$q$,$q$1 = ضعيف ... 5 = متميز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_obst$q$,$q$الملاحظات والتطوير$q$,1020,$q$ما التحديات التي واجهتها أثناء التحكيم؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["كثرة المشاريع", "غموض بعض المعايير", "نقص بيانات المشاريع", "ضيق الوقت", "مشاكل تقنية في المنصة", "لم أواجه تحديات"]$q$::jsonb,false,null,'member',$q$judge$q$),
  ($q$j_best$q$,$q$الملاحظات والتطوير$q$,1021,$q$ما أبرز ما أعجبك في عملية التحكيم؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null,'member',$q$judge$q$),
  ($q$j_improve$q$,$q$الملاحظات والتطوير$q$,1022,$q$ما مقترحاتك لتطوير التحكيم في النسخ القادمة؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null,'member',$q$judge$q$),
  ($q$j_again$q$,$q$الملاحظات والتطوير$q$,1023,$q$هل ترغب في المشاركة محكّمًا في النسخ القادمة؟$q$,null,$q$yesno$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$j_nps$q$,$q$الملاحظات والتطوير$q$,1024,$q$ما احتمال أن توصي زملاءك بالمشاركة محكّمين في الحاضنة؟$q$,$q$0 = لن أوصي إطلاقًا ... 10 = سأوصي بشدة$q$,$q$scale10$q$,$q$[]$q$::jsonb,true,null,'member',$q$judge$q$),
  ($q$t_how$q$,$q$طبيعة الشراكة$q$,1025,$q$كيف شاركت جهتكم في الحاضنة؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["رعاية مالية", "تقديم خدمات أو تسهيلات للفرق", "مرشدون أو مدربون", "تحكيم", "استضافة أو تدريب", "فرص تمويل أو استثمار", "عرض الفرص الوظيفية أو التعاقد", "أخرى"]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_teams$q$,$q$طبيعة الشراكة$q$,1026,$q$كم عدد الفرق التي تواصلت معكم أو استفادت من خدماتكم تقريبًا؟$q$,$q$اكتب 0 إن لم يوجد$q$,$q$number$q$,$q$[]$q$::jsonb,false,null,'member',$q$partner$q$),
  ($q$t_deals$q$,$q$طبيعة الشراكة$q$,1027,$q$هل نتج عن التعاون عقود أو شراكات مع فرق من الحاضنة؟$q$,null,$q$single$q$,$q$["نعم", "قيد التفاوض", "لا"]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_deals_n$q$,$q$طبيعة الشراكة$q$,1028,$q$كم عدد العقود أو الشراكات؟$q$,null,$q$number$q$,$q$[]$q$::jsonb,false,$q${"key": "t_deals", "in": ["نعم"]}$q$::jsonb,'member',$q$partner$q$),
  ($q$t_amount$q$,$q$طبيعة الشراكة$q$,1029,$q$ما القيمة التقريبية للدعم أو التمويل أو الخدمات المقدّمة للفرق؟$q$,$q$بالريال السعودي، وتُستخدم مجمّعة في التقارير فقط$q$,$q$single$q$,$q$["لا يوجد", "أقل من 100 ألف ريال", "من 100 ألف إلى 500 ألف ريال", "من 500 ألف إلى مليون ريال", "أكثر من مليون ريال"]$q$::jsonb,false,null,'member',$q$partner$q$),
  ($q$t_coord$q$,$q$التقييم$q$,1030,$q$ما تقييمك للتنسيق والتواصل مع فريق الحاضنة؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_vis$q$,$q$التقييم$q$,1031,$q$ما تقييمك لظهور جهتكم وإبرازها في البرنامج والحفل؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_value$q$,$q$التقييم$q$,1032,$q$ما القيمة التي حققتها جهتكم من المشاركة؟$q$,$q$1 = لا قيمة ... 5 = قيمة كبيرة$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_quality$q$,$q$التقييم$q$,1033,$q$ما تقييمك لجودة الفرق والمشاريع المشاركة؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_continue$q$,$q$الاستمرار والتطوير$q$,1034,$q$هل ترغبون في الاستمرار شريكًا في النسخ القادمة؟$q$,null,$q$single$q$,$q$["نعم", "ربما", "لا"]$q$::jsonb,true,null,'member',$q$partner$q$),
  ($q$t_future$q$,$q$الاستمرار والتطوير$q$,1035,$q$ما أشكال التعاون التي تقترحونها مستقبلًا؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["رعاية الجوائز", "برامج تدريب وتأهيل للفرق", "فرص استثمار أو تمويل", "عقود أو مشتريات من المشاريع", "استضافة معسكرات أو فعاليات", "بحث وتطوير مشترك"]$q$::jsonb,false,null,'member',$q$partner$q$),
  ($q$t_improve$q$,$q$الاستمرار والتطوير$q$,1036,$q$ما مقترحاتكم لتطوير الشراكة مع الحاضنة؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null,'member',$q$partner$q$),
  ($q$t_nps$q$,$q$الاستمرار والتطوير$q$,1037,$q$ما احتمال أن توصوا جهات أخرى بالشراكة مع الحاضنة؟$q$,$q$0 = لن نوصي إطلاقًا ... 10 = سنوصي بشدة$q$,$q$scale10$q$,$q$[]$q$::jsonb,true,null,'member',$q$partner$q$)
) as v(qkey, section, order_index, label, hint, qtype, options, required, condition, scope, audience)
where not exists (select 1 from survey_questions where audience in ('mentor','judge','partner'));

-- استبيان المشاركين: يقتصر على أسئلته فقط (إعادة تعريف survey_get و survey_save بإضافة فلتر الفئة)
create or replace function survey_get(p_token uuid) returns json
language plpgsql stable security definer set search_path = public as $$
declare m record; s record; r record; pa record; v_proj text; v_q json; v_pq json; v_pans jsonb; v_meta json;
begin
  select tm.id, tm.full_name, tm.form_id into m from team_members tm where tm.rsvp_token = p_token and ceremony_form_eligible(tm.form_id);
  if not found then return json_build_object('ok', false); end if;
  select * into s from survey_settings where id = 1;
  select * into r from survey_responses where member_id = m.id;
  select * into pa from survey_project_answers where form_id = m.form_id;
  v_pans := coalesce(pa.answers, '{}'::jsonb);
  v_meta := case when pa.form_id is not null then json_build_object('by', pa.updated_by_name, 'at', pa.updated_at) end;
  select coalesce(nullif(btrim(tp.project_title),''), ep.project_name, vf.project_id) into v_proj
    from verification_forms vf left join eligible_projects ep on ep.project_id = vf.project_id left join teaser_profiles tp on tp.form_id = vf.id where vf.id = m.form_id;
  select coalesce(json_agg(json_build_object('key', q.qkey, 'section', q.section, 'label', q.label, 'hint', q.hint, 'type', q.qtype, 'options', q.options, 'required', q.required, 'condition', q.condition, 'scope', q.scope) order by q.order_index, q.id), '[]'::json)
    into v_q from survey_questions q where q.is_active and q.audience = 'participant';
  select coalesce(json_agg(json_build_object('key', q.qkey, 'section', q.section, 'label', q.label, 'hint', q.hint, 'type', q.qtype, 'options', q.options, 'required', q.required, 'condition', q.condition, 'scope', q.scope) order by q.order_index, q.id), '[]'::json)
    into v_pq from survey_questions q where q.is_active and q.scope = 'project' and q.audience = 'participant';
  if coalesce(r.status, '') = 'submitted' then
    return json_build_object('ok', true, 'open', coalesce(s.is_open,false), 'status', 'submitted', 'name', m.full_name, 'project', v_proj,
      'settings', json_build_object('title', s.title, 'thanks', s.thanks), 'cert', survey_cert_json(m.id),
      'pq', case when coalesce(s.is_open,false) then v_pq else '[]'::json end, 'pans', v_pans, 'pmeta', v_meta);
  end if;
  if not coalesce(s.is_open, false) then return json_build_object('ok', true, 'open', false, 'name', m.full_name, 'project', v_proj); end if;
  return json_build_object('ok', true, 'open', true, 'status', coalesce(r.status, 'new'), 'name', m.full_name, 'project', v_proj,
    'settings', json_build_object('title', s.title, 'intro', s.intro, 'thanks', s.thanks),
    'questions', v_q, 'answers', coalesce(r.answers, '{}'::jsonb), 'pans', v_pans, 'pmeta', v_meta);
end $$;
grant execute on function survey_get(uuid) to anon, authenticated;

create or replace function survey_save(p_token uuid, p_answers jsonb, p_submit boolean default false, p_project jsonb default null) returns json
language plpgsql security definer set search_path = public as $$
declare m record; s record; r record; q record; a jsonb; v_all jsonb; v_pans jsonb;
begin
  select tm.id, tm.form_id, tm.full_name into m from team_members tm where tm.rsvp_token = p_token and ceremony_form_eligible(tm.form_id);
  if not found then return json_build_object('ok', false, 'error', 'not_eligible'); end if;
  select * into s from survey_settings where id = 1;
  if not coalesce(s.is_open, false) then return json_build_object('ok', false, 'error', 'closed'); end if;
  select * into r from survey_responses where member_id = m.id;
  if coalesce(r.status, '') = 'submitted' then return json_build_object('ok', false, 'error', 'submitted'); end if;
  if p_answers is null or jsonb_typeof(p_answers) <> 'object' or length(p_answers::text) > 60000
     or (p_project is not null and (jsonb_typeof(p_project) <> 'object' or length(p_project::text) > 30000)) then
    return json_build_object('ok', false, 'error', 'bad_answers');
  end if;
  v_pans := coalesce((select answers from survey_project_answers where form_id = m.form_id), '{}'::jsonb);
  v_pans := jsonb_strip_nulls(v_pans || coalesce(p_project, '{}'::jsonb));
  v_all := v_pans || p_answers;
  if p_submit then
    for q in select qkey, label, condition from survey_questions where is_active and required and audience = 'participant' order by order_index, id loop
      if survey_cond_ok(q.condition, v_all) then
        a := v_all -> q.qkey;
        if a is null or a = '""'::jsonb or a = '[]'::jsonb or a = 'null'::jsonb then
          return json_build_object('ok', false, 'error', 'missing', 'key', q.qkey, 'label', q.label);
        end if;
      end if;
    end loop;
  end if;
  perform survey_merge_project(m.id, m.form_id, m.full_name, p_project);
  insert into survey_responses (member_id, form_id, answers, status, updated_at, submitted_at)
    values (m.id, m.form_id, p_answers, case when p_submit then 'submitted' else 'draft' end, now(), case when p_submit then now() end)
  on conflict (member_id) do update set answers = excluded.answers, status = excluded.status, updated_at = now(),
    submitted_at = case when excluded.status = 'submitted' then now() else survey_responses.submitted_at end;
  return json_build_object('ok', true, 'status', case when p_submit then 'submitted' else 'draft' end,
    'cert', case when p_submit then survey_cert_json(m.id) end);
end $$;
grant execute on function survey_save(uuid, jsonb, boolean, jsonb) to anon, authenticated;

-- تحديد هوية المستجيب: مرشد (token) أو محكّم (بيانات دخوله) أو شريك (يكتب اسمه). يُرجع ref/name/org
create or replace function survey_aud_resolve(p_aud text, p_ident jsonb, p_who jsonb default null) returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
declare mm record; jid uuid; jr record; v_ph text; v_em text; v_tok uuid;
begin
  if p_aud in ('mentor','partner') then
    v_tok := case when coalesce(p_ident->>'token','') ~* '^[0-9a-f-]{36}$' then (p_ident->>'token')::uuid end;
    if v_tok is not null then
      select * into mm from survey_mentors where token = v_tok and aud = p_aud and is_active;
    else
      v_ph := right(regexp_replace(coalesce(p_ident->>'phone',''), '\D', '', 'g'), 9);
      v_em := lower(btrim(coalesce(p_ident->>'email','')));
      if length(v_ph) < 9 or position('@' in v_em) < 2 then return null; end if;
      select * into mm from survey_mentors
        where aud = p_aud and is_active
          and right(regexp_replace(coalesce(phone,''), '\D', '', 'g'), 9) = v_ph
          and lower(btrim(coalesce(email,''))) = v_em
        order by created_at limit 1;
    end if;
    if not found then return null; end if;
    return jsonb_build_object('ref', mm.id::text, 'name', mm.full_name, 'org', mm.org, 'title', mm.job_title);
  elsif p_aud = 'judge' then
    jid := verify_judge_login(coalesce(p_ident->>'email',''), coalesce(p_ident->>'phone',''), coalesce(p_ident->>'password',''));
    if jid is null then return null; end if;
    select full_name, job_title into jr from judges where id = jid;
    return jsonb_build_object('ref', jid::text, 'name', jr.full_name, 'org', null, 'title', jr.job_title);
  end if;
  return null;
end $$;
revoke execute on function survey_aud_resolve(text, jsonb, jsonb) from public, anon, authenticated;

create or replace function survey_aud_cert_json(p_id bigint) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('code', r.cert_code, 'name', r.full_name, 'org', r.org, 'audience', r.audience,
    'title', s.cert_title, 'body', s.cert_body, 'signers', s.cert_signers, 'date_text', (select ceremony_date_text from form_settings where id = 1))
  from survey_aud_responses r join survey_aud_settings s on s.audience = r.audience where r.id = p_id;
$$;
revoke execute on function survey_aud_cert_json(bigint) from public, anon, authenticated;

-- جلب الاستبيان
create or replace function survey_aud_get(p_aud text, p_ident jsonb default '{}'::jsonb) returns json
language plpgsql stable security definer set search_path = public as $$
declare s record; w jsonb; r record; v_q json;
begin
  if p_aud not in ('mentor','judge','partner') then return json_build_object('ok', false); end if;
  select * into s from survey_aud_settings where audience = p_aud;
  -- بلا بيانات دخول (مرشد/شريك): نُرجع حالة الاستبيان ونص الترحيب لتُعرض شاشة الدخول (أو رسالة «مغلق»)
  if p_aud in ('mentor','partner') and coalesce(p_ident->>'token','') = '' and coalesce(p_ident->>'phone','') = '' and coalesce(p_ident->>'email','') = '' then
    return json_build_object('ok', true, 'login', true, 'open', coalesce(s.is_open,false), 'settings', json_build_object('title', s.title, 'intro', s.intro));
  end if;
  w := survey_aud_resolve(p_aud, coalesce(p_ident,'{}'::jsonb));
  if w is null then return json_build_object('ok', false, 'error', 'auth'); end if;
  if w->>'ref' is not null then
    select * into r from survey_aud_responses where audience = p_aud and ref_id = w->>'ref';
    if found then
      return json_build_object('ok', true, 'open', coalesce(s.is_open,false), 'status', 'submitted', 'name', w->>'name', 'org', w->>'org',
        'settings', json_build_object('title', s.title, 'thanks', s.thanks), 'cert', survey_aud_cert_json(r.id));
    end if;
  end if;
  if not coalesce(s.is_open,false) then return json_build_object('ok', true, 'open', false, 'name', w->>'name', 'org', w->>'org', 'settings', json_build_object('title', s.title)); end if;
  select coalesce(json_agg(json_build_object('key', q.qkey, 'section', q.section, 'label', q.label, 'hint', q.hint, 'type', q.qtype, 'options', q.options, 'required', q.required, 'condition', q.condition, 'scope', 'member') order by q.order_index, q.id), '[]'::json)
    into v_q from survey_questions q where q.is_active and q.audience = p_aud;
  return json_build_object('ok', true, 'open', true, 'status', 'new', 'name', w->>'name', 'org', w->>'org', 'title', w->>'title',
    'settings', json_build_object('title', s.title, 'intro', s.intro, 'thanks', s.thanks), 'questions', v_q);
end $$;
grant execute on function survey_aud_get(text, jsonb) to anon, authenticated;

-- إرسال الاستبيان (مرة واحدة لكل مرشد/محكّم، ولكل إرسال للشريك)
create or replace function survey_aud_save(p_aud text, p_ident jsonb, p_answers jsonb, p_who jsonb default null) returns json
language plpgsql security definer set search_path = public as $$
declare s record; w jsonb; q record; a jsonb; v_id bigint; v_code text; pre text;
begin
  if p_aud not in ('mentor','judge','partner') then return json_build_object('ok', false, 'error', 'bad_aud'); end if;
  w := survey_aud_resolve(p_aud, coalesce(p_ident,'{}'::jsonb), p_who);
  if w is null then return json_build_object('ok', false, 'error', 'auth'); end if;
  select * into s from survey_aud_settings where audience = p_aud;
  if not coalesce(s.is_open,false) then return json_build_object('ok', false, 'error', 'closed'); end if;
  if coalesce(w->>'name','') = '' then return json_build_object('ok', false, 'error', 'who'); end if;
  if p_answers is null or jsonb_typeof(p_answers) <> 'object' or length(p_answers::text) > 40000 then return json_build_object('ok', false, 'error', 'bad_answers'); end if;
  if w->>'ref' is not null and exists (select 1 from survey_aud_responses where audience = p_aud and ref_id = w->>'ref') then
    return json_build_object('ok', false, 'error', 'submitted');
  end if;
  for q in select qkey, label, condition from survey_questions where is_active and required and audience = p_aud order by order_index, id loop
    if survey_cond_ok(q.condition, p_answers) then
      a := p_answers -> q.qkey;
      if a is null or a = '""'::jsonb or a = '[]'::jsonb or a = 'null'::jsonb then
        return json_build_object('ok', false, 'error', 'missing', 'key', q.qkey, 'label', q.label);
      end if;
    end if;
  end loop;
  pre := case p_aud when 'mentor' then 'M' when 'judge' then 'J' else 'T' end;
  v_code := 'INC5-' || pre || '-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
  insert into survey_aud_responses (audience, ref_id, full_name, org, job_title, answers, cert_code)
    values (p_aud, w->>'ref', w->>'name', w->>'org', w->>'title', p_answers, v_code) returning id into v_id;
  return json_build_object('ok', true, 'cert', survey_aud_cert_json(v_id));
end $$;
grant execute on function survey_aud_save(text, jsonb, jsonb, jsonb) to anon, authenticated;

-- التحقق من شهادة الشكر برقمها
create or replace function survey_aud_cert_verify(p_code text) returns json
language plpgsql stable security definer set search_path = public as $$
declare r record;
begin
  select full_name, org, audience, cert_code into r from survey_aud_responses where upper(cert_code) = upper(btrim(p_code));
  if not found then return json_build_object('ok', false); end if;
  return json_build_object('ok', true, 'name', r.full_name, 'org', r.org, 'audience', r.audience, 'code', r.cert_code);
end $$;
grant execute on function survey_aud_cert_verify(text) to anon, authenticated;

-- تصحيح: نصوص الشهادات المزروعة كانت تحمل «\n» حرفية بدل سطر جديد، فلا يظهر اسم المستلم بخطّه الكبير. آمن للإعادة.
update survey_aud_settings set cert_body = replace(cert_body, chr(92) || 'n', chr(10)) where position(chr(92) || 'n' in cert_body) > 0;
update survey_settings set cert_body = replace(cert_body, chr(92) || 'n', chr(10)) where position(chr(92) || 'n' in cert_body) > 0;
