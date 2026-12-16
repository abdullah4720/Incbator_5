-- ===== إضافة: بيانات المشروع / المنشأة (إجابة واحدة لكل مشروع) + نوع سؤال "رقم" =====
-- شغّله بعد add-survey.sql (آمن للإعادة). لا يمس إجابات الأعضاء السابقة.

alter table survey_questions add column if not exists scope text not null default 'member';
alter table survey_questions drop constraint if exists survey_questions_scope_check;
alter table survey_questions add constraint survey_questions_scope_check check (scope in ('member','project'));
alter table survey_questions drop constraint if exists survey_questions_qtype_check;
alter table survey_questions add constraint survey_questions_qtype_check check (qtype in ('scale5','scale10','single','multi','text','long','yesno','events','number'));

create table if not exists survey_project_answers (
  form_id uuid primary key,
  answers jsonb not null default '{}'::jsonb,
  updated_by bigint references team_members(id) on delete set null,
  updated_by_name text,
  updated_at timestamptz not null default now()
);
alter table survey_project_answers enable row level security;
drop policy if exists "admin all survey project answers" on survey_project_answers;
create policy "admin all survey project answers" on survey_project_answers for all to authenticated using (is_admin_or_reviewer()) with check (is_admin_or_reviewer());

-- الأسئلة الافتراضية لبيانات المشروع (تُزرع مرة واحدة فقط)
insert into survey_questions (qkey, section, order_index, label, hint, qtype, options, required, condition, scope)
select * from (values
  ($q$p_legal$q$,$q$بيانات المشروع: الوضع القانوني$q$,500,$q$هل تأسست منشأة (شركة أو مؤسسة) للمشروع؟$q$,$q$إجابة واحدة لكل مشروع، ويستطيع أي عضو في الفريق تعبئتها أو تعديلها$q$,$q$single$q$,$q$["لم تتأسس بعد", "تأسست منشأة قبل الالتحاق بالحاضنة", "تأسست منشأة أثناء الحاضنة أو بعدها"]$q$::jsonb,false,null,'project'),
  ($q$p_type$q$,$q$بيانات المشروع: الوضع القانوني$q$,501,$q$نوع المنشأة$q$,null,$q$single$q$,$q$["مؤسسة فردية", "شركة ذات مسؤولية محدودة", "شركة مساهمة مبسطة", "أخرى"]$q$::jsonb,false,$q${"key": "p_legal", "in": ["تأسست منشأة قبل الالتحاق بالحاضنة", "تأسست منشأة أثناء الحاضنة أو بعدها"]}$q$::jsonb,'project'),
  ($q$p_year$q$,$q$بيانات المشروع: الوضع القانوني$q$,502,$q$سنة التأسيس$q$,$q$مثال: 2026$q$,$q$number$q$,$q$[]$q$::jsonb,false,$q${"key": "p_legal", "in": ["تأسست منشأة قبل الالتحاق بالحاضنة", "تأسست منشأة أثناء الحاضنة أو بعدها"]}$q$::jsonb,'project'),
  ($q$p_lic$q$,$q$بيانات المشروع: الوضع القانوني$q$,503,$q$هل حصلت المنشأة على ترخيص أو تصنيف من جهة داعمة (مثل منشآت)؟$q$,null,$q$yesno$q$,$q$[]$q$::jsonb,false,$q${"key": "p_legal", "in": ["تأسست منشأة قبل الالتحاق بالحاضنة", "تأسست منشأة أثناء الحاضنة أو بعدها"]}$q$::jsonb,'project'),
  ($q$p_jobs_ft$q$,$q$بيانات المشروع: الوظائف$q$,504,$q$عدد العاملين بدوام كامل (بمن فيهم المؤسسون)$q$,$q$اكتب 0 إن لم يوجد$q$,$q$number$q$,$q$[]$q$::jsonb,false,null,'project'),
  ($q$p_jobs_pt$q$,$q$بيانات المشروع: الوظائف$q$,505,$q$عدد العاملين بدوام جزئي أو بالعقد$q$,$q$اكتب 0 إن لم يوجد$q$,$q$number$q$,$q$[]$q$::jsonb,false,null,'project'),
  ($q$p_jobs_new$q$,$q$بيانات المشروع: الوظائف$q$,506,$q$عدد الوظائف التي استُحدثت بعد الالتحاق بالحاضنة$q$,$q$اكتب 0 إن لم يوجد$q$,$q$number$q$,$q$[]$q$::jsonb,false,null,'project'),
  ($q$p_saudi$q$,$q$بيانات المشروع: الوظائف$q$,507,$q$نسبة السعوديين من العاملين$q$,null,$q$single$q$,$q$["أقل من 25%", "من 25% إلى 50%", "من 51% إلى 75%", "أكثر من 75%", "لا يوجد عاملون"]$q$::jsonb,false,null,'project'),
  ($q$p_women$q$,$q$بيانات المشروع: الوظائف$q$,508,$q$نسبة النساء من العاملين$q$,null,$q$single$q$,$q$["أقل من 25%", "من 25% إلى 50%", "أكثر من 50%", "لا يوجد عاملون"]$q$::jsonb,false,null,'project'),
  ($q$p_fund$q$,$q$بيانات المشروع: التمويل والإيرادات$q$,509,$q$إجمالي التمويل أو الاستثمار الذي حصل عليه المشروع حتى الآن$q$,$q$الشرائح بالريال السعودي، وتشمل المنح والاستثمار والقروض والتمويل الذاتي الموثّق$q$,$q$single$q$,$q$["لم يحصل على تمويل", "أقل من 100 ألف ريال", "من 100 ألف إلى 500 ألف ريال", "من 500 ألف إلى مليون ريال", "من مليون إلى 5 ملايين ريال", "أكثر من 5 ملايين ريال"]$q$::jsonb,false,null,'project'),
  ($q$p_fund_src$q$,$q$بيانات المشروع: التمويل والإيرادات$q$,510,$q$مصادر التمويل$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["تمويل ذاتي", "ملاك أو أصدقاء وعائلة", "مستثمر أو صندوق استثمار", "منحة أو جائزة مالية", "قرض أو تمويل حكومي", "قرض أو تمويل بنكي"]$q$::jsonb,false,$q${"key": "p_fund", "in": ["أقل من 100 ألف ريال", "من 100 ألف إلى 500 ألف ريال", "من 500 ألف إلى مليون ريال", "من مليون إلى 5 ملايين ريال", "أكثر من 5 ملايين ريال"]}$q$::jsonb,'project'),
  ($q$p_fund_next$q$,$q$بيانات المشروع: التمويل والإيرادات$q$,511,$q$هل لدى المشروع جولة تمويل قادمة؟$q$,null,$q$single$q$,$q$["نعم", "قيد الدراسة", "لا"]$q$::jsonb,false,null,'project'),
  ($q$p_rev$q$,$q$بيانات المشروع: التمويل والإيرادات$q$,512,$q$الإيرادات السنوية للمشروع$q$,null,$q$single$q$,$q$["لا توجد إيرادات بعد", "أقل من 100 ألف ريال", "من 100 ألف إلى 500 ألف ريال", "من 500 ألف إلى مليون ريال", "من مليون إلى 5 ملايين ريال", "أكثر من 5 ملايين ريال"]$q$::jsonb,false,null,'project'),
  ($q$p_cust$q$,$q$بيانات المشروع: التمويل والإيرادات$q$,513,$q$عدد العملاء أو الجهات المتعاقدة حاليًا$q$,$q$اكتب 0 إن لم يوجد$q$,$q$number$q$,$q$[]$q$::jsonb,false,$q${"key": "p_rev", "in": ["أقل من 100 ألف ريال", "من 100 ألف إلى 500 ألف ريال", "من 500 ألف إلى مليون ريال", "من مليون إلى 5 ملايين ريال", "أكثر من 5 ملايين ريال"]}$q$::jsonb,'project'),
  ($q$p_stage$q$,$q$بيانات المشروع: المنتج والملكية الفكرية$q$,514,$q$مرحلة المنتج أو الخدمة$q$,null,$q$single$q$,$q$["فكرة", "نموذج أولي", "منتج تجريبي", "منتج في السوق"]$q$::jsonb,false,null,'project'),
  ($q$p_ip$q$,$q$بيانات المشروع: المنتج والملكية الفكرية$q$,515,$q$الملكية الفكرية$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["براءة اختراع مسجلة", "براءة اختراع مقدّمة قيد الفحص", "علامة تجارية", "حقوق مؤلف", "لا شيء حتى الآن"]$q$::jsonb,false,null,'project'),
  ($q$p_deals$q$,$q$بيانات المشروع: المنتج والملكية الفكرية$q$,516,$q$عدد العقود أو الشراكات المبرمة مع جهات حكومية أو خاصة$q$,$q$اكتب 0 إن لم يوجد$q$,$q$number$q$,$q$[]$q$::jsonb,false,null,'project'),
  ($q$p_need$q$,$q$بيانات المشروع: الدعم والتواصل$q$,517,$q$ما الدعم الذي يحتاجه المشروع في المرحلة القادمة؟$q$,$q$يمكن اختيار أكثر من إجابة$q$,$q$multi$q$,$q$["تمويل", "احتضان أو تسريع إضافي", "ربط بمستثمرين", "ربط بعملاء وجهات حكومية", "الدخول لأسواق جديدة أو التصدير", "استشارات قانونية ومالية", "مساحة عمل أو مختبرات"]$q$::jsonb,false,null,'project'),
  ($q$p_contact$q$,$q$بيانات المشروع: الدعم والتواصل$q$,518,$q$هل توافقون على التواصل معكم مستقبلًا لقياس أثر الحاضنة؟$q$,null,$q$yesno$q$,$q$[]$q$::jsonb,false,null,'project')
) as v(qkey, section, order_index, label, hint, qtype, options, required, condition, scope)
where not exists (select 1 from survey_questions where scope = 'project');
-- الملاحظات الختامية تبقى آخر قسم
update survey_questions set order_index = 900 where qkey = 'c_notes' and order_index < 500;

-- جلب الاستبيان (يشمل إجابات المشروع المشتركة بين أعضاء الفريق)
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
    into v_q from survey_questions q where q.is_active;
  select coalesce(json_agg(json_build_object('key', q.qkey, 'section', q.section, 'label', q.label, 'hint', q.hint, 'type', q.qtype, 'options', q.options, 'required', q.required, 'condition', q.condition, 'scope', q.scope) order by q.order_index, q.id), '[]'::json)
    into v_pq from survey_questions q where q.is_active and q.scope = 'project';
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

-- دمج إجابات المشروع (التغييرات فقط؛ القيمة null تحذف الإجابة) ثم حفظها
create or replace function survey_merge_project(p_member bigint, p_form uuid, p_name text, p_project jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare cur jsonb; nw jsonb;
begin
  select answers into cur from survey_project_answers where form_id = p_form;
  nw := jsonb_strip_nulls(coalesce(cur, '{}'::jsonb) || coalesce(p_project, '{}'::jsonb));
  if p_project is not null and p_project <> '{}'::jsonb then
    insert into survey_project_answers (form_id, answers, updated_by, updated_by_name, updated_at) values (p_form, nw, p_member, p_name, now())
    on conflict (form_id) do update set answers = excluded.answers, updated_by = excluded.updated_by, updated_by_name = excluded.updated_by_name, updated_at = now();
  end if;
  return nw;
end $$;
revoke execute on function survey_merge_project(bigint, uuid, text, jsonb) from public, anon, authenticated;

-- حفظ مسودة أو إرسال نهائي (مع إجابات المشروع)
drop function if exists survey_save(uuid, jsonb, boolean);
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
    for q in select qkey, label, condition from survey_questions where is_active and required order by order_index, id loop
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

-- تحديث بيانات المشروع بعد إرسال الاستبيان (ما دام الاستبيان مفتوحًا)
create or replace function survey_save_project(p_token uuid, p_project jsonb) returns json
language plpgsql security definer set search_path = public as $$
declare m record; s record; nw jsonb;
begin
  select tm.id, tm.form_id, tm.full_name into m from team_members tm where tm.rsvp_token = p_token and ceremony_form_eligible(tm.form_id);
  if not found then return json_build_object('ok', false, 'error', 'not_eligible'); end if;
  select * into s from survey_settings where id = 1;
  if not coalesce(s.is_open, false) then return json_build_object('ok', false, 'error', 'closed'); end if;
  if p_project is null or jsonb_typeof(p_project) <> 'object' or length(p_project::text) > 30000 then return json_build_object('ok', false, 'error', 'bad_answers'); end if;
  nw := survey_merge_project(m.id, m.form_id, m.full_name, p_project);
  return json_build_object('ok', true, 'pans', nw, 'pmeta', json_build_object('by', m.full_name, 'at', now()));
end $$;
grant execute on function survey_save_project(uuid, jsonb) to anon, authenticated;
