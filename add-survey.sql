-- ===== استبيان المشاركين في الحاضنة + شهادة المشاركة بعد الإرسال =====
-- شغّله مرة واحدة في Supabase SQL Editor (آمن للإعادة). يتطلب add-ceremony-rsvp.sql (rsvp_token و ceremony_form_eligible).
-- المستحقون: أعضاء الفرق المتأهلة (نفس شرط الحفل). الاستبيان مغلق افتراضيًا حتى تفتحه من لوحة التحكم.

create table if not exists survey_settings (
  id int primary key default 1 check (id = 1),
  is_open boolean not null default false,
  title text, intro text, thanks text,
  cert_title text, cert_body text,
  cert_signers jsonb not null default '[]'::jsonb
);
insert into survey_settings (id, title, intro, thanks, cert_title, cert_body) values (1,
  $q$استبيان المشاركين — حاضنة ابتكار 5$q$,
  $q$نشكر مشاركتكم في حاضنة ابتكار. يساعدنا رأيكم في تطوير النسخ القادمة، ويستغرق الاستبيان نحو 6 دقائق. بعد إرساله تُتاح لكم شهادة المشاركة مباشرة.$q$,
  $q$شكرًا لكم، تم استلام إجاباتكم. شهادة المشاركة جاهزة أدناه.$q$,
  $q$شهادة مشاركة$q$,
  $q$تشهد حاضنة ابتكار في نسختها الخامسة بأن\n{الاسم}\nقد شارك ضمن فريق مشروع «{المشروع}» في رحلة الحاضنة بمراحلها (الهاكاثون، والمعسكرات التدريبية، والتحكيم، ومعرض الابتكار)، وأكمل تقييم البرنامج.\nمع خالص التقدير والتمنيات بدوام التوفيق والنجاح.$q$)
on conflict (id) do nothing;

create table if not exists survey_questions (
  id bigserial primary key,
  qkey text not null unique,
  section text not null default 'عام',
  order_index int not null default 0,
  label text not null,
  hint text,
  qtype text not null check (qtype in ('scale5','scale10','single','multi','text','long','yesno','events')),
  options jsonb not null default '[]'::jsonb,
  required boolean not null default false,
  condition jsonb,                        -- {"key":"e_any","in":["نعم"]} : يظهر السؤال فقط إذا كانت إجابة ذلك السؤال ضمن القائمة
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists survey_responses (
  member_id bigint primary key references team_members(id) on delete cascade,
  form_id uuid not null,
  answers jsonb not null default '{}'::jsonb,
  status text not null default 'draft' check (status in ('draft','submitted')),
  started_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  submitted_at timestamptz,
  cert_code text not null unique default ('INC5-P-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8)))
);
create index if not exists idx_survey_resp_form on survey_responses(form_id);

alter table survey_settings  enable row level security;
alter table survey_questions enable row level security;
alter table survey_responses enable row level security;
drop policy if exists "admin all survey settings" on survey_settings;
create policy "admin all survey settings" on survey_settings for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());
drop policy if exists "admin all survey questions" on survey_questions;
create policy "admin all survey questions" on survey_questions for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());
drop policy if exists "admin all survey responses" on survey_responses;
create policy "admin all survey responses" on survey_responses for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());

-- الأسئلة الافتراضية (تُزرع مرة واحدة فقط إذا كان الجدول فارغًا) — يمكن تعديلها كلها من لوحة التحكم
insert into survey_questions (qkey, section, order_index, label, hint, qtype, options, required, condition)
select * from (values
  ($q$s_hack$q$,$q$تقييم البرنامج$q$,1,$q$ما تقييمك للهاكاثون؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_camp$q$,$q$تقييم البرنامج$q$,2,$q$ما تقييمك للمعسكرات التدريبية (كاوست)؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_judge$q$,$q$تقييم البرنامج$q$,3,$q$ما تقييمك للتحكيم وجودة الملاحظات المقدّمة؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_expo$q$,$q$تقييم البرنامج$q$,4,$q$ما تقييمك لمعرض الابتكار والحفل الختامي؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_mentor$q$,$q$تقييم البرنامج$q$,5,$q$ما تقييمك للإرشاد والمدربين؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_org$q$,$q$تقييم البرنامج$q$,6,$q$ما تقييمك للتنظيم والتواصل مع الفرق؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_platform$q$,$q$تقييم البرنامج$q$,7,$q$ما تقييمك للمنصة الإلكترونية للتسجيل والمتابعة؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_guide$q$,$q$تقييم البرنامج$q$,8,$q$ما تقييمك لدليل شركاء النجاح والخدمات الداعمة؟$q$,$q$1 = ضعيف جدًا ... 5 = ممتاز$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$s_like$q$,$q$تقييم البرنامج$q$,9,$q$ما أكثر ما أعجبك في البرنامج؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null),
  ($q$s_improve$q$,$q$تقييم البرنامج$q$,10,$q$ما أبرز ما تقترح تحسينه في النسخ القادمة؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null),
  ($q$b_skills$q$,$q$مدى الاستفادة$q$,11,$q$ما المهارات والمعارف التي اكتسبتها من البرنامج؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["بناء نموذج العمل التجاري", "العرض والتقديم أمام المستثمرين (Pitching)", "التسويق والمبيعات", "التمويل والاستثمار", "تطوير المنتج والجانب التقني", "الملكية الفكرية وحماية الفكرة", "بناء الفريق والقيادة", "التحقق من السوق وفهم العملاء", "لم أكتسب جديدًا"]$q$::jsonb,true,null),
  ($q$b_before$q$,$q$مدى الاستفادة$q$,12,$q$كيف تقيّم جاهزية مشروعك قبل الالتحاق بالبرنامج؟$q$,$q$1 = فكرة أولية ... 5 = جاهز للسوق$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$b_after$q$,$q$مدى الاستفادة$q$,13,$q$وكيف تقيّم جاهزيته الآن بعد البرنامج؟$q$,$q$1 = فكرة أولية ... 5 = جاهز للسوق$q$,$q$scale5$q$,$q$[]$q$::jsonb,true,null),
  ($q$b_ach$q$,$q$مدى الاستفادة$q$,14,$q$ما الذي تحقق لمشروعك بعد الالتحاق بالبرنامج؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["تأسيس شركة أو استخراج سجل تجاري", "الحصول على تمويل أو منحة", "أول عملاء أو مبيعات", "شراكة مع جهة حكومية أو خاصة", "تسجيل براءة اختراع أو علامة تجارية", "تطوير نموذج أولي أو منتج قابل للاستخدام", "لم يتحقق شيء بعد"]$q$::jsonb,false,null),
  ($q$b_future$q$,$q$مدى الاستفادة$q$,15,$q$ما نوع الدعم الذي يحتاجه مشروعك مستقبلًا؟$q$,null,$q$multi$q$,$q$["تمويل", "إرشاد واستشارات", "ربط بمستثمرين", "مساحات عمل ومختبرات", "التسويق والتوسع", "حماية الملكية الفكرية", "ترشيح لمعارض ومؤتمرات"]$q$::jsonb,false,null),
  ($q$b_nps$q$,$q$مدى الاستفادة$q$,16,$q$ما احتمال أن توصي زملاءك بالمشاركة في الحاضنة؟$q$,$q$0 = لن أوصي إطلاقًا ... 10 = سأوصي بشدة$q$,$q$scale10$q$,$q$[]$q$::jsonb,true,null),
  ($q$e_any$q$,$q$المشاركات المحلية والعالمية$q$,17,$q$هل شارك مشروعك في برامج أو مؤتمرات أو معارض (محلية أو عالمية)؟$q$,null,$q$yesno$q$,$q$[]$q$::jsonb,true,null),
  ($q$e_list$q$,$q$المشاركات المحلية والعالمية$q$,18,$q$اختر الفعاليات التي شارك فيها المشروع، وأضف تفاصيل المشاركة$q$,$q$يمكنك إضافة فعالية أخرى غير المدرجة$q$,$q$events$q$,$q$["سيف 2026", "معرض سيول 2026", "مؤتمر المياه 2026", "معرض الكويت للاختراعات"]$q$::jsonb,false,$q${"key": "e_any", "in": ["نعم"]}$q$::jsonb),
  ($q$e_why$q$,$q$المشاركات المحلية والعالمية$q$,19,$q$ما سبب عدم المشاركة حتى الآن؟$q$,null,$q$single$q$,$q$["لم تتوفر معلومات عن الفعاليات", "التكلفة", "ضيق الوقت", "لم نُرشَّح للمشاركة", "المشروع غير جاهز بعد", "أخرى"]$q$::jsonb,false,$q${"key": "e_any", "in": ["لا"]}$q$::jsonb),
  ($q$e_next$q$,$q$المشاركات المحلية والعالمية$q$,20,$q$هل ترغب بترشيح مشروعك لفعاليات ومعارض قادمة؟$q$,null,$q$yesno$q$,$q$[]$q$::jsonb,false,null),
  ($q$c_notes$q$,$q$ملاحظات ختامية$q$,21,$q$أي ملاحظات أو مقترحات أخرى؟$q$,null,$q$long$q$,$q$[]$q$::jsonb,false,null)
) as v(qkey, section, order_index, label, hint, qtype, options, required, condition)
where not exists (select 1 from survey_questions);

-- شرط ظهور السؤال
create or replace function survey_cond_ok(cond jsonb, ans jsonb) returns boolean
language plpgsql immutable as $$
declare a jsonb; v jsonb;
begin
  if cond is null or jsonb_typeof(cond) <> 'object' or coalesce(cond->>'key','') = '' then return true; end if;
  a := ans -> (cond->>'key'); v := coalesce(cond->'in', '[]'::jsonb);
  if a is null then return false; end if;
  if jsonb_typeof(a) = 'string' then return v @> to_jsonb(a #>> '{}'); end if;
  if jsonb_typeof(a) = 'array' then
    return exists (select 1 from jsonb_array_elements(a) e where v @> to_jsonb(coalesce(e->>'event', e #>> '{}')));
  end if;
  return false;
end $$;

-- بيانات الشهادة بعد الإرسال
create or replace function survey_cert_json(p_member bigint) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('code', r.cert_code, 'name', tm.full_name,
    'project', (select coalesce(nullif(btrim(tp.project_title),''), ep.project_name, vf.project_id)
                  from verification_forms vf left join eligible_projects ep on ep.project_id = vf.project_id left join teaser_profiles tp on tp.form_id = vf.id
                 where vf.id = tm.form_id),
    'title', s.cert_title, 'body', s.cert_body, 'signers', s.cert_signers, 'date_text', (select ceremony_date_text from form_settings where id = 1))
  from survey_responses r join team_members tm on tm.id = r.member_id cross join survey_settings s
  where r.member_id = p_member and r.status = 'submitted' and s.id = 1;
$$;
revoke execute on function survey_cert_json(bigint) from public, anon, authenticated;

-- واجهة المشارك: جلب الاستبيان (برابطه الشخصي rsvp_token — للمتأهلين فقط)
create or replace function survey_get(p_token uuid) returns json
language plpgsql stable security definer set search_path = public as $$
declare m record; s record; r record; v_proj text; v_q json;
begin
  select tm.id, tm.full_name, tm.form_id into m from team_members tm where tm.rsvp_token = p_token and ceremony_form_eligible(tm.form_id);
  if not found then return json_build_object('ok', false); end if;
  select * into s from survey_settings where id = 1;
  select * into r from survey_responses where member_id = m.id;
  select coalesce(nullif(btrim(tp.project_title),''), ep.project_name, vf.project_id) into v_proj
    from verification_forms vf left join eligible_projects ep on ep.project_id = vf.project_id left join teaser_profiles tp on tp.form_id = vf.id where vf.id = m.form_id;
  if coalesce(r.status, '') = 'submitted' then
    return json_build_object('ok', true, 'open', coalesce(s.is_open,false), 'status', 'submitted', 'name', m.full_name, 'project', v_proj,
      'settings', json_build_object('title', s.title, 'thanks', s.thanks), 'cert', survey_cert_json(m.id));
  end if;
  if not coalesce(s.is_open, false) then return json_build_object('ok', true, 'open', false, 'name', m.full_name, 'project', v_proj); end if;
  select coalesce(json_agg(json_build_object('key', q.qkey, 'section', q.section, 'label', q.label, 'hint', q.hint, 'type', q.qtype, 'options', q.options, 'required', q.required, 'condition', q.condition) order by q.order_index, q.id), '[]'::json)
    into v_q from survey_questions q where q.is_active;
  return json_build_object('ok', true, 'open', true, 'status', coalesce(r.status, 'new'), 'name', m.full_name, 'project', v_proj,
    'settings', json_build_object('title', s.title, 'intro', s.intro, 'thanks', s.thanks),
    'questions', v_q, 'answers', coalesce(r.answers, '{}'::jsonb));
end $$;
grant execute on function survey_get(uuid) to anon, authenticated;

-- حفظ مسودة أو إرسال نهائي
create or replace function survey_save(p_token uuid, p_answers jsonb, p_submit boolean default false) returns json
language plpgsql security definer set search_path = public as $$
declare m record; s record; r record; q record; a jsonb;
begin
  select tm.id, tm.form_id into m from team_members tm where tm.rsvp_token = p_token and ceremony_form_eligible(tm.form_id);
  if not found then return json_build_object('ok', false, 'error', 'not_eligible'); end if;
  select * into s from survey_settings where id = 1;
  if not coalesce(s.is_open, false) then return json_build_object('ok', false, 'error', 'closed'); end if;
  select * into r from survey_responses where member_id = m.id;
  if coalesce(r.status, '') = 'submitted' then return json_build_object('ok', false, 'error', 'submitted'); end if;
  if p_answers is null or jsonb_typeof(p_answers) <> 'object' or length(p_answers::text) > 60000 then return json_build_object('ok', false, 'error', 'bad_answers'); end if;
  if p_submit then
    for q in select qkey, label, required, condition from survey_questions where is_active and required order by order_index, id loop
      if survey_cond_ok(q.condition, p_answers) then
        a := p_answers -> q.qkey;
        if a is null or a = '""'::jsonb or a = '[]'::jsonb or a = 'null'::jsonb then
          return json_build_object('ok', false, 'error', 'missing', 'key', q.qkey, 'label', q.label);
        end if;
      end if;
    end loop;
  end if;
  insert into survey_responses (member_id, form_id, answers, status, updated_at, submitted_at)
    values (m.id, m.form_id, p_answers, case when p_submit then 'submitted' else 'draft' end, now(), case when p_submit then now() end)
  on conflict (member_id) do update set answers = excluded.answers, status = excluded.status, updated_at = now(),
    submitted_at = case when excluded.status = 'submitted' then now() else survey_responses.submitted_at end;
  return json_build_object('ok', true, 'status', case when p_submit then 'submitted' else 'draft' end,
    'cert', case when p_submit then survey_cert_json(m.id) end);
end $$;
grant execute on function survey_save(uuid, jsonb, boolean) to anon, authenticated;

-- التحقق من شهادة المشاركة برقمها
create or replace function survey_cert_verify(p_code text) returns json
language plpgsql stable security definer set search_path = public as $$
declare r record;
begin
  select tm.full_name, r2.cert_code, r2.submitted_at,
         (select coalesce(nullif(btrim(tp.project_title),''), ep.project_name, vf.project_id) from verification_forms vf left join eligible_projects ep on ep.project_id = vf.project_id left join teaser_profiles tp on tp.form_id = vf.id where vf.id = tm.form_id) as project,
         (select ceremony_date_text from form_settings where id = 1) as date_text
    into r from survey_responses r2 join team_members tm on tm.id = r2.member_id
   where r2.status = 'submitted' and upper(r2.cert_code) = upper(btrim(p_code));
  if not found then return json_build_object('ok', false); end if;
  return json_build_object('ok', true, 'name', r.full_name, 'project', r.project, 'date_text', r.date_text, 'code', r.cert_code);
end $$;
grant execute on function survey_cert_verify(text) to anon, authenticated;
