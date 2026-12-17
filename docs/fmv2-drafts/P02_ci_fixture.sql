-- Synthetic contract fixture. ONLY for a fresh disposable CI database.
-- No real users, secrets, external notification triggers or hosted endpoints.
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
INSERT INTO auth.users VALUES ('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
 SELECT nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
CREATE FUNCTION private.is_platform_owner() RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT auth.uid()='00000000-0000-0000-0000-000000000001'::uuid
$$;
CREATE FUNCTION private.has_permission(p text) RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT coalesce(private.is_platform_owner(),false) OR
 (auth.uid()='00000000-0000-0000-0000-000000000002'::uuid AND p='dashboard.operational.read')
$$;
CREATE TABLE public.cash_boxes(
 cash_box_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),name varchar(255) NOT NULL,
 type varchar(50),owner varchar(255),opening_balance numeric(10,2) NOT NULL DEFAULT 0,
 opening_balance_usd numeric(10,2) NOT NULL DEFAULT 0,is_active boolean NOT NULL DEFAULT true,
 notes text,created_at timestamptz DEFAULT now(),added_by uuid REFERENCES auth.users(id));
CREATE TABLE public.courses(course_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),course_name varchar(255) NOT NULL,availability_status varchar(20) NOT NULL);
CREATE TABLE public.enrollments(enrollment_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),student_id uuid NOT NULL,
 course_id uuid NOT NULL REFERENCES public.courses,agreed_cost numeric(10,2) NOT NULL,status varchar(20) NOT NULL,
 agreed_currency text NOT NULL CHECK(agreed_currency IN ('EGP','USD')),UNIQUE(student_id,course_id));
CREATE TABLE public.payments(payment_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),enrollment_id uuid NOT NULL REFERENCES public.enrollments,
 cash_box_id uuid NOT NULL REFERENCES public.cash_boxes,amount numeric(10,2) NOT NULL CHECK(amount>0),payment_date date NOT NULL,
 method varchar(50),receipt_ref varchar(255),notes text,added_by uuid REFERENCES auth.users,voided_at timestamptz,
 created_at timestamptz DEFAULT now(),receipt_number bigint GENERATED ALWAYS AS IDENTITY,voided_by uuid,void_reason text,
 currency text NOT NULL CHECK(currency IN ('EGP','USD')));
CREATE TABLE public.expenses(expense_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),cash_box_id uuid REFERENCES public.cash_boxes,amount numeric(10,2),voided_at timestamptz);
CREATE TABLE public.cash_box_transfers(transfer_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),from_box_id uuid REFERENCES public.cash_boxes,to_box_id uuid REFERENCES public.cash_boxes,amount numeric(10,2));
-- Minimal simulated immutability, not the real trigger implementations.
CREATE FUNCTION public.prevent_cash_box_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'fixture hard delete blocked'; END IF;
 IF NEW.cash_box_id IS DISTINCT FROM OLD.cash_box_id OR NEW.opening_balance IS DISTINCT FROM OLD.opening_balance THEN RAISE EXCEPTION 'fixture immutable box'; END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER fixture_box_guard BEFORE UPDATE OR DELETE ON public.cash_boxes FOR EACH ROW EXECUTE FUNCTION public.prevent_cash_box_mutation();
INSERT INTO public.cash_boxes(name,type) VALUES ('Legacy cash','Main'),('Legacy bank','Main'),('Legacy wallet','Main');
INSERT INTO public.courses VALUES ('10000000-0000-0000-0000-000000000001','CMA','Active'),('10000000-0000-0000-0000-000000000002','System','Active'),('10000000-0000-0000-0000-000000000003','Closed course','Closed');
INSERT INTO public.enrollments(student_id,course_id,agreed_cost,status,agreed_currency)
 SELECT gen_random_uuid(),'10000000-0000-0000-0000-000000000001',100,'Active','EGP' FROM generate_series(1,501);
INSERT INTO public.enrollments VALUES ('20000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',200,'Active','USD'),
 ('20000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001',500,'Dropped','EGP');

-- Synthetic legacy RPC signatures with existing access pattern for cutover test.
CREATE FUNCTION public.rbac_record_payment(uuid,uuid,numeric,date,text,text,text) RETURNS boolean LANGUAGE sql AS $$ SELECT true $$;
CREATE FUNCTION public.rbac_record_payment_v2(uuid,uuid,numeric,date,text,text,text) RETURNS boolean LANGUAGE sql AS $$ SELECT true $$;
CREATE FUNCTION public.rbac_archive_cash_box(uuid) RETURNS boolean LANGUAGE sql AS $$ SELECT true $$;
CREATE FUNCTION public.rbac_create_cash_box(varchar,varchar,varchar,numeric,text) RETURNS boolean LANGUAGE sql AS $$ SELECT true $$;
CREATE FUNCTION public.rbac_list_payments_v2(integer,integer,uuid,uuid) RETURNS boolean LANGUAGE sql AS $$ SELECT true $$;
CREATE FUNCTION public.void_payment(p_id uuid,p_reason text) RETURNS public.payments
LANGUAGE plpgsql AS $$ DECLARE v public.payments%ROWTYPE; BEGIN
 UPDATE public.payments SET voided_at=now(),void_reason=p_reason,voided_by=auth.uid()
 WHERE payment_id=p_id AND voided_at IS NULL RETURNING * INTO v;
 IF NOT FOUND THEN RAISE EXCEPTION 'Payment missing or voided'; END IF;
 RETURN v;
END; $$;
ALTER TABLE public.expenses ADD COLUMN voided_by uuid,ADD COLUMN void_reason text;
CREATE FUNCTION public.void_expense(p_id uuid,p_reason text) RETURNS public.expenses
LANGUAGE plpgsql AS $$ DECLARE v public.expenses%ROWTYPE; BEGIN
 UPDATE public.expenses SET voided_at=now(),void_reason=p_reason,voided_by=auth.uid()
 WHERE expense_id=p_id AND voided_at IS NULL RETURNING * INTO v;
 IF NOT FOUND THEN RAISE EXCEPTION 'Expense missing or voided'; END IF;
 RETURN v;
END; $$;
REVOKE ALL ON FUNCTION public.void_payment(uuid,text),public.void_expense(uuid,text) FROM PUBLIC,anon,authenticated;

CREATE FUNCTION private.fixture_box_guard() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RETURN NEW; END; $$;
