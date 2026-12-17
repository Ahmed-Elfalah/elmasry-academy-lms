-- STAGING ONLY: additive baseline alignment; no user data copied.
CREATE TABLE public.academy_branding (
 singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton IS TRUE),
 logo_path text, updated_at timestamptz NOT NULL DEFAULT now(),
 updated_by uuid REFERENCES auth.users(id) ON DELETE SET NULL
);
ALTER TABLE public.academy_branding ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.academy_branding FROM PUBLIC,anon,authenticated;
INSERT INTO public.academy_branding(singleton) VALUES(true);
CREATE OR REPLACE FUNCTION private.is_active_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
  SELECT auth.uid() IS NOT NULL
    AND EXISTS (
      SELECT 1 FROM public.admins
      WHERE auth_user_id = auth.uid() AND is_active IS TRUE
    );
$function$;

CREATE OR REPLACE FUNCTION public.get_academy_logo()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT logo_path FROM public.academy_branding WHERE singleton IS TRUE;
$function$;

CREATE OR REPLACE FUNCTION public.rbac_list_students_v2(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0, p_student_id uuid DEFAULT NULL::uuid, p_employment_status text DEFAULT NULL::text, p_study_year text DEFAULT NULL::text)
 RETURNS TABLE(student_id uuid, name text, phone text, email text, employment_status text, grad_status text, grad_college text, previous_courses text, notes text, created_at timestamp with time zone, updated_at timestamp with time zone, country text, governorate text, workplace text, study_year text, active_courses text, active_course_count bigint, total_count bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'private', 'auth'
AS $function$
DECLARE v_enrollments boolean := private.has_permission('enrollments.read');
BEGIN
  IF NOT private.has_permission('students.read') THEN
    RAISE EXCEPTION 'Permission denied: students.read is required.' USING ERRCODE = '42501';
  END IF;
  IF (p_employment_status IS NOT NULL OR p_study_year IS NOT NULL)
     AND NOT private.has_permission('students.update') THEN
    RAISE EXCEPTION 'Permission denied: student profile filters require students.update.' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT s.student_id, s.name::text,
    CASE WHEN private.has_permission('students.read_contact_phone') THEN s.phone::text END,
    CASE WHEN private.has_permission('students.email.read') THEN s.email::text END,
    CASE WHEN private.has_permission('students.update') THEN s.employment_status::text END,
    CASE WHEN private.has_permission('students.update') THEN s.grad_status::text END,
    CASE WHEN private.has_permission('students.update') THEN s.grad_college::text END,
    CASE WHEN private.has_permission('students.update') THEN s.previous_courses END,
    CASE WHEN private.has_permission('students.update') THEN s.notes END,
    s.created_at, s.updated_at,
    CASE WHEN private.has_permission('students.update') THEN s.country::text END,
    CASE WHEN private.has_permission('students.update') THEN s.governorate::text END,
    CASE WHEN private.has_permission('students.update') THEN s.workplace::text END,
    CASE WHEN private.has_permission('students.update') THEN s.study_year::text END,
    CASE WHEN v_enrollments THEN coalesce(enr.course_names, '')::text END,
    CASE WHEN v_enrollments THEN coalesce(enr.course_count, 0)::bigint END,
    count(*) OVER ()
  FROM public.students AS s
  LEFT JOIN LATERAL (
    SELECT (array_agg(c.course_name ORDER BY c.course_name))[1] AS course_names,
      count(*) AS course_count
    FROM public.enrollments AS e
    JOIN public.courses AS c ON c.course_id = e.course_id
    WHERE e.student_id = s.student_id AND e.status = 'Active'
  ) AS enr ON v_enrollments
  WHERE (p_student_id IS NULL OR s.student_id = p_student_id)
    AND (p_employment_status IS NULL OR s.employment_status = p_employment_status)
    AND (p_study_year IS NULL OR s.study_year = p_study_year)
    AND (p_search IS NULL OR btrim(p_search) = ''
      OR s.name ILIKE '%' || left(btrim(p_search), 100) || '%'
      OR (private.has_permission('students.read_contact_phone') AND (
            s.phone ILIKE '%' || left(btrim(p_search), 100) || '%'
            OR (length(regexp_replace(left(btrim(p_search), 100), '[^\d]', '', 'g')) >= 3 
                AND regexp_replace(s.phone, '[^\d]', '', 'g') ILIKE '%' || regexp_replace(left(btrim(p_search), 100), '[^\d]', '', 'g') || '%')
         )))
  ORDER BY s.name, s.student_id
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 10), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.set_academy_logo(p_logo_path text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'private', 'auth', 'storage'
AS $function$
DECLARE
  v_previous_path text;
BEGIN
  IF NOT private.is_platform_owner() THEN
    RAISE EXCEPTION 'Only a platform owner may change the academy logo.'
      USING ERRCODE = '42501';
  END IF;

  IF p_logo_path IS NOT NULL AND p_logo_path !~ '^branding/[0-9a-fA-F-]{36}\.(png|jpg|jpeg|webp)$' THEN
    RAISE EXCEPTION 'The logo path is invalid.' USING ERRCODE = '22023';
  END IF;

  IF p_logo_path IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM storage.objects
    WHERE bucket_id = 'academy-branding' AND name = p_logo_path
  ) THEN
    RAISE EXCEPTION 'The uploaded logo was not found.' USING ERRCODE = '22023';
  END IF;

  SELECT logo_path INTO v_previous_path
  FROM public.academy_branding
  WHERE singleton IS TRUE
  FOR UPDATE;

  UPDATE public.academy_branding
  SET logo_path = p_logo_path,
      updated_by = auth.uid(),
      updated_at = now()
  WHERE singleton IS TRUE;

  INSERT INTO public.admin_audit_log (
    actor_auth_user_id, action, before_state, after_state
  ) VALUES (
    auth.uid(), 'branding_logo_changed',
    jsonb_build_object('logo_path', v_previous_path),
    jsonb_build_object('logo_path', p_logo_path)
  );

  RETURN true;
END;
$function$;
REVOKE ALL ON FUNCTION private.is_active_admin(),public.get_academy_logo(),public.set_academy_logo(text),public.rbac_list_students_v2(text,integer,integer,uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION private.is_active_admin(),public.set_academy_logo(text),public.rbac_list_students_v2(text,integer,integer,uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_academy_logo() TO anon,authenticated;
