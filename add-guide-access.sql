-- ===== تقييد دليل شركاء النجاح على أعضاء المشاريع المتأهلة =====
-- المتأهل = عضو فريق في مشروع مُرسَل ومُحكَّم (نفس شرط الحفل: ceremony_form_eligible).
-- الدخول بالجوال والبريد المسجّلين للعضو (نفس صفحة تأكيد الحضور). شغّله مرة واحدة في Supabase SQL Editor.
-- ترتيب التشغيل الآمن: (1) شغّل هذا الملف  (2) انشر ملفات الموقع  (3) جرّب الدخول بحساب عضو متأهل
-- (4) فعّل التقييد من لوحة التحكم ← دليل الشركاء ← «تقييد الدليل على المتأهلين».
-- الوضع الافتراضي بعد التشغيل: مفتوح (لا يتغير شيء على الموقع الحالي) حتى تفعّل التقييد.

alter table form_settings add column if not exists guide_restricted boolean not null default false;

-- التحقق من رمز عضو (rsvp_token) مرتبط بمشروع متأهل — داخلي فقط
create or replace function guide_member_ok(p_token text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare t uuid;
begin
  begin t := p_token::uuid; exception when others then return false; end;
  return exists (select 1 from team_members tm where tm.rsvp_token = t and ceremony_form_eligible(tm.form_id));
end $$;
revoke execute on function guide_member_ok(text) from public, anon, authenticated;

-- القراءة العامة للدليل: الخدمات لا تُرسَل إلا لمن يملك الصلاحية (أو عند إيقاف التقييد)
drop function if exists guide_get();
create or replace function guide_get(p_token text default null) returns json
language plpgsql stable security definer set search_path = public as $$
declare v_restricted boolean; v_ok boolean; v_orgs json; v_svcs json; v_total int;
begin
  select coalesce((select guide_restricted from form_settings where id = 1), false) into v_restricted;
  v_ok := (not v_restricted) or guide_member_ok(p_token) or coalesce(is_admin_or_reviewer(), false);
  select coalesce(json_agg(json_build_object('id', o.id, 'name', o.name, 'logo', o.logo) order by o.sort, o.created_at, o.id), '[]'::json)
    into v_orgs from guide_orgs o where not o.hidden;
  select count(*) into v_total from guide_services s join guide_orgs o on o.id = s.org where not s.hidden and not o.hidden;
  if v_ok then
    select coalesce(json_agg(json_build_object('id', s.id, 'org', s.org, 'title', s.title, 'desc', s.descr, 'link', s.link, 'raw', s.raw, 'tags', s.tags, 'cats', s.cats, 'note', s.note) order by s.sort, s.id), '[]'::json)
      into v_svcs from guide_services s join guide_orgs o on o.id = s.org where not s.hidden and not o.hidden;
  else v_svcs := '[]'::json; end if;
  return json_build_object('restricted', v_restricted, 'access', v_ok, 'total', v_total, 'orgs', v_orgs, 'services', v_svcs);
end $$;
grant execute on function guide_get(text) to anon, authenticated;
