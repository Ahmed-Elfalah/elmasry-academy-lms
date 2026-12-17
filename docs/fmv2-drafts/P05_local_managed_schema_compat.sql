-- LOCAL-ONLY compatibility layer for encrypted restore verification.
-- Source: read-only pg_catalog metadata, TrainerPro PostgreSQL 17.11, 2026-12-17.
-- No data values. Never run against hosted Supabase. Existing columns and constraints are not replaced.
SET search_path=pg_catalog,public,extensions;
DO $compat$ BEGIN IF to_regtype('"auth"."aal_level"') IS NULL THEN CREATE TYPE "auth"."aal_level" AS ENUM ('aal1','aal2','aal3'); END IF; END $compat$;
ALTER TYPE "auth"."aal_level" ADD VALUE IF NOT EXISTS 'aal1';
ALTER TYPE "auth"."aal_level" ADD VALUE IF NOT EXISTS 'aal2';
ALTER TYPE "auth"."aal_level" ADD VALUE IF NOT EXISTS 'aal3';
DO $compat$ BEGIN IF to_regtype('"auth"."code_challenge_method"') IS NULL THEN CREATE TYPE "auth"."code_challenge_method" AS ENUM ('s256','plain'); END IF; END $compat$;
ALTER TYPE "auth"."code_challenge_method" ADD VALUE IF NOT EXISTS 's256';
ALTER TYPE "auth"."code_challenge_method" ADD VALUE IF NOT EXISTS 'plain';
DO $compat$ BEGIN IF to_regtype('"auth"."factor_status"') IS NULL THEN CREATE TYPE "auth"."factor_status" AS ENUM ('unverified','verified'); END IF; END $compat$;
ALTER TYPE "auth"."factor_status" ADD VALUE IF NOT EXISTS 'unverified';
ALTER TYPE "auth"."factor_status" ADD VALUE IF NOT EXISTS 'verified';
DO $compat$ BEGIN IF to_regtype('"auth"."factor_type"') IS NULL THEN CREATE TYPE "auth"."factor_type" AS ENUM ('totp','webauthn','phone','recovery_code'); END IF; END $compat$;
ALTER TYPE "auth"."factor_type" ADD VALUE IF NOT EXISTS 'totp';
ALTER TYPE "auth"."factor_type" ADD VALUE IF NOT EXISTS 'webauthn';
ALTER TYPE "auth"."factor_type" ADD VALUE IF NOT EXISTS 'phone';
ALTER TYPE "auth"."factor_type" ADD VALUE IF NOT EXISTS 'recovery_code';
DO $compat$ BEGIN IF to_regtype('"auth"."oauth_authorization_status"') IS NULL THEN CREATE TYPE "auth"."oauth_authorization_status" AS ENUM ('pending','approved','denied','expired'); END IF; END $compat$;
ALTER TYPE "auth"."oauth_authorization_status" ADD VALUE IF NOT EXISTS 'pending';
ALTER TYPE "auth"."oauth_authorization_status" ADD VALUE IF NOT EXISTS 'approved';
ALTER TYPE "auth"."oauth_authorization_status" ADD VALUE IF NOT EXISTS 'denied';
ALTER TYPE "auth"."oauth_authorization_status" ADD VALUE IF NOT EXISTS 'expired';
DO $compat$ BEGIN IF to_regtype('"auth"."oauth_client_type"') IS NULL THEN CREATE TYPE "auth"."oauth_client_type" AS ENUM ('public','confidential'); END IF; END $compat$;
ALTER TYPE "auth"."oauth_client_type" ADD VALUE IF NOT EXISTS 'public';
ALTER TYPE "auth"."oauth_client_type" ADD VALUE IF NOT EXISTS 'confidential';
DO $compat$ BEGIN IF to_regtype('"auth"."oauth_registration_type"') IS NULL THEN CREATE TYPE "auth"."oauth_registration_type" AS ENUM ('dynamic','manual'); END IF; END $compat$;
ALTER TYPE "auth"."oauth_registration_type" ADD VALUE IF NOT EXISTS 'dynamic';
ALTER TYPE "auth"."oauth_registration_type" ADD VALUE IF NOT EXISTS 'manual';
DO $compat$ BEGIN IF to_regtype('"auth"."oauth_response_type"') IS NULL THEN CREATE TYPE "auth"."oauth_response_type" AS ENUM ('code'); END IF; END $compat$;
ALTER TYPE "auth"."oauth_response_type" ADD VALUE IF NOT EXISTS 'code';
DO $compat$ BEGIN IF to_regtype('"auth"."one_time_token_type"') IS NULL THEN CREATE TYPE "auth"."one_time_token_type" AS ENUM ('confirmation_token','reauthentication_token','recovery_token','email_change_token_new','email_change_token_current','phone_change_token'); END IF; END $compat$;
ALTER TYPE "auth"."one_time_token_type" ADD VALUE IF NOT EXISTS 'confirmation_token';
ALTER TYPE "auth"."one_time_token_type" ADD VALUE IF NOT EXISTS 'reauthentication_token';
ALTER TYPE "auth"."one_time_token_type" ADD VALUE IF NOT EXISTS 'recovery_token';
ALTER TYPE "auth"."one_time_token_type" ADD VALUE IF NOT EXISTS 'email_change_token_new';
ALTER TYPE "auth"."one_time_token_type" ADD VALUE IF NOT EXISTS 'email_change_token_current';
ALTER TYPE "auth"."one_time_token_type" ADD VALUE IF NOT EXISTS 'phone_change_token';
DO $compat$ BEGIN IF to_regtype('"storage"."buckettype"') IS NULL THEN CREATE TYPE "storage"."buckettype" AS ENUM ('STANDARD','ANALYTICS','VECTOR'); END IF; END $compat$;
ALTER TYPE "storage"."buckettype" ADD VALUE IF NOT EXISTS 'STANDARD';
ALTER TYPE "storage"."buckettype" ADD VALUE IF NOT EXISTS 'ANALYTICS';
ALTER TYPE "storage"."buckettype" ADD VALUE IF NOT EXISTS 'VECTOR';
CREATE TEMP TABLE fmv2_new_managed_tables(name text PRIMARY KEY);
DO $compat$ BEGIN IF to_regclass('"auth"."audit_log_entries"') IS NULL THEN CREATE TABLE "auth"."audit_log_entries" (instance_id uuid,
id uuid NOT NULL,
payload json,
created_at timestamp with time zone,
ip_address character varying(64) DEFAULT ''::character varying NOT NULL); ALTER TABLE "auth"."audit_log_entries" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."audit_log_entries" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."audit_log_entries"'); END IF; END $compat$;
ALTER TABLE "auth"."audit_log_entries" ADD COLUMN IF NOT EXISTS instance_id uuid;
ALTER TABLE "auth"."audit_log_entries" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."audit_log_entries" ADD COLUMN IF NOT EXISTS payload json;
ALTER TABLE "auth"."audit_log_entries" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."audit_log_entries" ADD COLUMN IF NOT EXISTS ip_address character varying(64) DEFAULT ''::character varying NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."custom_oauth_providers"') IS NULL THEN CREATE TABLE "auth"."custom_oauth_providers" (id uuid DEFAULT gen_random_uuid() NOT NULL,
provider_type text NOT NULL,
identifier text NOT NULL,
name text NOT NULL,
client_id text NOT NULL,
client_secret text NOT NULL,
acceptable_client_ids text[] DEFAULT '{}'::text[] NOT NULL,
scopes text[] DEFAULT '{}'::text[] NOT NULL,
pkce_enabled boolean DEFAULT true NOT NULL,
attribute_mapping jsonb DEFAULT '{}'::jsonb NOT NULL,
authorization_params jsonb DEFAULT '{}'::jsonb NOT NULL,
enabled boolean DEFAULT true NOT NULL,
email_optional boolean DEFAULT false NOT NULL,
issuer text,
discovery_url text,
skip_nonce_check boolean DEFAULT false NOT NULL,
cached_discovery jsonb,
discovery_cached_at timestamp with time zone,
authorization_url text,
token_url text,
userinfo_url text,
jwks_uri text,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
custom_claims_allowlist text[] DEFAULT '{}'::text[] NOT NULL,
client_auth_method text DEFAULT 'client_secret'::text NOT NULL,
client_assertion_audience text); ALTER TABLE "auth"."custom_oauth_providers" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."custom_oauth_providers" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."custom_oauth_providers"'); END IF; END $compat$;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS provider_type text NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS identifier text NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS name text NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS client_id text NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS client_secret text NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS acceptable_client_ids text[] DEFAULT '{}'::text[] NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS scopes text[] DEFAULT '{}'::text[] NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS pkce_enabled boolean DEFAULT true NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS attribute_mapping jsonb DEFAULT '{}'::jsonb NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS authorization_params jsonb DEFAULT '{}'::jsonb NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS enabled boolean DEFAULT true NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS email_optional boolean DEFAULT false NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS issuer text;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS discovery_url text;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS skip_nonce_check boolean DEFAULT false NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS cached_discovery jsonb;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS discovery_cached_at timestamp with time zone;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS authorization_url text;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS token_url text;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS userinfo_url text;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS jwks_uri text;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS custom_claims_allowlist text[] DEFAULT '{}'::text[] NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS client_auth_method text DEFAULT 'client_secret'::text NOT NULL;
ALTER TABLE "auth"."custom_oauth_providers" ADD COLUMN IF NOT EXISTS client_assertion_audience text;
DO $compat$ BEGIN IF to_regclass('"auth"."flow_state"') IS NULL THEN CREATE TABLE "auth"."flow_state" (id uuid NOT NULL,
user_id uuid,
auth_code text,
code_challenge_method auth.code_challenge_method,
code_challenge text,
provider_type text NOT NULL,
provider_access_token text,
provider_refresh_token text,
created_at timestamp with time zone,
updated_at timestamp with time zone,
authentication_method text NOT NULL,
auth_code_issued_at timestamp with time zone,
invite_token text,
referrer text,
oauth_client_state_id uuid,
linking_target_id uuid,
email_optional boolean DEFAULT false NOT NULL); ALTER TABLE "auth"."flow_state" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."flow_state" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."flow_state"'); END IF; END $compat$;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS user_id uuid;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS auth_code text;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS code_challenge_method auth.code_challenge_method;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS code_challenge text;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS provider_type text NOT NULL;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS provider_access_token text;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS provider_refresh_token text;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS authentication_method text NOT NULL;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS auth_code_issued_at timestamp with time zone;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS invite_token text;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS referrer text;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS oauth_client_state_id uuid;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS linking_target_id uuid;
ALTER TABLE "auth"."flow_state" ADD COLUMN IF NOT EXISTS email_optional boolean DEFAULT false NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."identities"') IS NULL THEN CREATE TABLE "auth"."identities" (provider_id text NOT NULL,
user_id uuid NOT NULL,
identity_data jsonb NOT NULL,
provider text NOT NULL,
last_sign_in_at timestamp with time zone,
created_at timestamp with time zone,
updated_at timestamp with time zone,
email text GENERATED ALWAYS AS (lower((identity_data ->> 'email'::text))) STORED,
id uuid DEFAULT gen_random_uuid() NOT NULL); ALTER TABLE "auth"."identities" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."identities" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."identities"'); END IF; END $compat$;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS provider_id text NOT NULL;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS identity_data jsonb NOT NULL;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS provider text NOT NULL;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS last_sign_in_at timestamp with time zone;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS email text GENERATED ALWAYS AS (lower((identity_data ->> 'email'::text))) STORED;
ALTER TABLE "auth"."identities" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."instances"') IS NULL THEN CREATE TABLE "auth"."instances" (id uuid NOT NULL,
uuid uuid,
raw_base_config text,
created_at timestamp with time zone,
updated_at timestamp with time zone); ALTER TABLE "auth"."instances" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."instances" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."instances"'); END IF; END $compat$;
ALTER TABLE "auth"."instances" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."instances" ADD COLUMN IF NOT EXISTS uuid uuid;
ALTER TABLE "auth"."instances" ADD COLUMN IF NOT EXISTS raw_base_config text;
ALTER TABLE "auth"."instances" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."instances" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"auth"."mfa_amr_claims"') IS NULL THEN CREATE TABLE "auth"."mfa_amr_claims" (session_id uuid NOT NULL,
created_at timestamp with time zone NOT NULL,
updated_at timestamp with time zone NOT NULL,
authentication_method text NOT NULL,
id uuid NOT NULL); ALTER TABLE "auth"."mfa_amr_claims" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."mfa_amr_claims" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."mfa_amr_claims"'); END IF; END $compat$;
ALTER TABLE "auth"."mfa_amr_claims" ADD COLUMN IF NOT EXISTS session_id uuid NOT NULL;
ALTER TABLE "auth"."mfa_amr_claims" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone NOT NULL;
ALTER TABLE "auth"."mfa_amr_claims" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone NOT NULL;
ALTER TABLE "auth"."mfa_amr_claims" ADD COLUMN IF NOT EXISTS authentication_method text NOT NULL;
ALTER TABLE "auth"."mfa_amr_claims" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."mfa_challenges"') IS NULL THEN CREATE TABLE "auth"."mfa_challenges" (id uuid NOT NULL,
factor_id uuid NOT NULL,
created_at timestamp with time zone NOT NULL,
verified_at timestamp with time zone,
ip_address inet NOT NULL,
otp_code text,
web_authn_session_data jsonb); ALTER TABLE "auth"."mfa_challenges" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."mfa_challenges" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."mfa_challenges"'); END IF; END $compat$;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS factor_id uuid NOT NULL;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone NOT NULL;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS verified_at timestamp with time zone;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS ip_address inet NOT NULL;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS otp_code text;
ALTER TABLE "auth"."mfa_challenges" ADD COLUMN IF NOT EXISTS web_authn_session_data jsonb;
DO $compat$ BEGIN IF to_regclass('"auth"."mfa_factors"') IS NULL THEN CREATE TABLE "auth"."mfa_factors" (id uuid NOT NULL,
user_id uuid NOT NULL,
friendly_name text,
factor_type auth.factor_type NOT NULL,
status auth.factor_status NOT NULL,
created_at timestamp with time zone NOT NULL,
updated_at timestamp with time zone NOT NULL,
secret text,
phone text,
last_challenged_at timestamp with time zone,
web_authn_credential jsonb,
web_authn_aaguid uuid,
last_webauthn_challenge_data jsonb); ALTER TABLE "auth"."mfa_factors" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."mfa_factors" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."mfa_factors"'); END IF; END $compat$;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS friendly_name text;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS factor_type auth.factor_type NOT NULL;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS status auth.factor_status NOT NULL;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone NOT NULL;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone NOT NULL;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS secret text;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS phone text;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS last_challenged_at timestamp with time zone;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS web_authn_credential jsonb;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS web_authn_aaguid uuid;
ALTER TABLE "auth"."mfa_factors" ADD COLUMN IF NOT EXISTS last_webauthn_challenge_data jsonb;
DO $compat$ BEGIN IF to_regclass('"auth"."mfa_recovery_code_sets"') IS NULL THEN CREATE TABLE "auth"."mfa_recovery_code_sets" (id uuid NOT NULL,
user_id uuid NOT NULL,
mfa_factor_id uuid NOT NULL,
failed_verification_count integer DEFAULT 0 NOT NULL,
verification_locked_until timestamp with time zone,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "auth"."mfa_recovery_code_sets" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."mfa_recovery_code_sets" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."mfa_recovery_code_sets"'); END IF; END $compat$;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS mfa_factor_id uuid NOT NULL;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS failed_verification_count integer DEFAULT 0 NOT NULL;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS verification_locked_until timestamp with time zone;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."mfa_recovery_code_sets" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."mfa_recovery_codes"') IS NULL THEN CREATE TABLE "auth"."mfa_recovery_codes" (id uuid NOT NULL,
mfa_recovery_code_set_id uuid NOT NULL,
code_hash text NOT NULL,
consumed_at timestamp with time zone,
created_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "auth"."mfa_recovery_codes" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."mfa_recovery_codes" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."mfa_recovery_codes"'); END IF; END $compat$;
ALTER TABLE "auth"."mfa_recovery_codes" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."mfa_recovery_codes" ADD COLUMN IF NOT EXISTS mfa_recovery_code_set_id uuid NOT NULL;
ALTER TABLE "auth"."mfa_recovery_codes" ADD COLUMN IF NOT EXISTS code_hash text NOT NULL;
ALTER TABLE "auth"."mfa_recovery_codes" ADD COLUMN IF NOT EXISTS consumed_at timestamp with time zone;
ALTER TABLE "auth"."mfa_recovery_codes" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."oauth_authorizations"') IS NULL THEN CREATE TABLE "auth"."oauth_authorizations" (id uuid NOT NULL,
authorization_id text NOT NULL,
client_id uuid NOT NULL,
user_id uuid,
redirect_uri text NOT NULL,
scope text NOT NULL,
state text,
resource text,
code_challenge text,
code_challenge_method auth.code_challenge_method,
response_type auth.oauth_response_type DEFAULT 'code'::auth.oauth_response_type NOT NULL,
status auth.oauth_authorization_status DEFAULT 'pending'::auth.oauth_authorization_status NOT NULL,
authorization_code text,
created_at timestamp with time zone DEFAULT now() NOT NULL,
expires_at timestamp with time zone DEFAULT (now() + '00:03:00'::interval) NOT NULL,
approved_at timestamp with time zone,
nonce text); ALTER TABLE "auth"."oauth_authorizations" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."oauth_authorizations" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."oauth_authorizations"'); END IF; END $compat$;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS authorization_id text NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS client_id uuid NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS user_id uuid;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS redirect_uri text NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS scope text NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS state text;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS resource text;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS code_challenge text;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS code_challenge_method auth.code_challenge_method;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS response_type auth.oauth_response_type DEFAULT 'code'::auth.oauth_response_type NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS status auth.oauth_authorization_status DEFAULT 'pending'::auth.oauth_authorization_status NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS authorization_code text;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS expires_at timestamp with time zone DEFAULT (now() + '00:03:00'::interval) NOT NULL;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS approved_at timestamp with time zone;
ALTER TABLE "auth"."oauth_authorizations" ADD COLUMN IF NOT EXISTS nonce text;
DO $compat$ BEGIN IF to_regclass('"auth"."oauth_client_states"') IS NULL THEN CREATE TABLE "auth"."oauth_client_states" (id uuid NOT NULL,
provider_type text NOT NULL,
code_verifier text,
created_at timestamp with time zone NOT NULL); ALTER TABLE "auth"."oauth_client_states" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."oauth_client_states" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."oauth_client_states"'); END IF; END $compat$;
ALTER TABLE "auth"."oauth_client_states" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."oauth_client_states" ADD COLUMN IF NOT EXISTS provider_type text NOT NULL;
ALTER TABLE "auth"."oauth_client_states" ADD COLUMN IF NOT EXISTS code_verifier text;
ALTER TABLE "auth"."oauth_client_states" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."oauth_clients"') IS NULL THEN CREATE TABLE "auth"."oauth_clients" (id uuid NOT NULL,
client_secret_hash text,
registration_type auth.oauth_registration_type NOT NULL,
redirect_uris text NOT NULL,
grant_types text NOT NULL,
client_name text,
client_uri text,
logo_uri text,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
deleted_at timestamp with time zone,
client_type auth.oauth_client_type DEFAULT 'confidential'::auth.oauth_client_type NOT NULL,
token_endpoint_auth_method text NOT NULL); ALTER TABLE "auth"."oauth_clients" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."oauth_clients" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."oauth_clients"'); END IF; END $compat$;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS client_secret_hash text;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS registration_type auth.oauth_registration_type NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS redirect_uris text NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS grant_types text NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS client_name text;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS client_uri text;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS logo_uri text;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS deleted_at timestamp with time zone;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS client_type auth.oauth_client_type DEFAULT 'confidential'::auth.oauth_client_type NOT NULL;
ALTER TABLE "auth"."oauth_clients" ADD COLUMN IF NOT EXISTS token_endpoint_auth_method text NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."oauth_consents"') IS NULL THEN CREATE TABLE "auth"."oauth_consents" (id uuid NOT NULL,
user_id uuid NOT NULL,
client_id uuid NOT NULL,
scopes text NOT NULL,
granted_at timestamp with time zone DEFAULT now() NOT NULL,
revoked_at timestamp with time zone); ALTER TABLE "auth"."oauth_consents" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."oauth_consents" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."oauth_consents"'); END IF; END $compat$;
ALTER TABLE "auth"."oauth_consents" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."oauth_consents" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."oauth_consents" ADD COLUMN IF NOT EXISTS client_id uuid NOT NULL;
ALTER TABLE "auth"."oauth_consents" ADD COLUMN IF NOT EXISTS scopes text NOT NULL;
ALTER TABLE "auth"."oauth_consents" ADD COLUMN IF NOT EXISTS granted_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."oauth_consents" ADD COLUMN IF NOT EXISTS revoked_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"auth"."one_time_tokens"') IS NULL THEN CREATE TABLE "auth"."one_time_tokens" (id uuid NOT NULL,
user_id uuid NOT NULL,
token_type auth.one_time_token_type NOT NULL,
token_hash text NOT NULL,
relates_to text NOT NULL,
created_at timestamp without time zone DEFAULT now() NOT NULL,
updated_at timestamp without time zone DEFAULT now() NOT NULL,
expires_at timestamp with time zone,
link_token_hash text); ALTER TABLE "auth"."one_time_tokens" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."one_time_tokens" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."one_time_tokens"'); END IF; END $compat$;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS token_type auth.one_time_token_type NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS token_hash text NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS relates_to text NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS created_at timestamp without time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS updated_at timestamp without time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS expires_at timestamp with time zone;
ALTER TABLE "auth"."one_time_tokens" ADD COLUMN IF NOT EXISTS link_token_hash text;
DO $compat$ BEGIN IF to_regclass('"auth"."refresh_tokens"') IS NULL THEN CREATE TABLE "auth"."refresh_tokens" (instance_id uuid,
id bigint DEFAULT nextval('auth.refresh_tokens_id_seq'::regclass) NOT NULL,
token character varying(255),
user_id character varying(255),
revoked boolean,
created_at timestamp with time zone,
updated_at timestamp with time zone,
parent character varying(255),
session_id uuid); ALTER TABLE "auth"."refresh_tokens" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."refresh_tokens" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."refresh_tokens"'); END IF; END $compat$;
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS instance_id uuid;
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS id bigint DEFAULT nextval('auth.refresh_tokens_id_seq'::regclass) NOT NULL;
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS token character varying(255);
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS user_id character varying(255);
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS revoked boolean;
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS parent character varying(255);
ALTER TABLE "auth"."refresh_tokens" ADD COLUMN IF NOT EXISTS session_id uuid;
DO $compat$ BEGIN IF to_regclass('"auth"."saml_providers"') IS NULL THEN CREATE TABLE "auth"."saml_providers" (id uuid NOT NULL,
sso_provider_id uuid NOT NULL,
entity_id text NOT NULL,
metadata_xml text NOT NULL,
metadata_url text,
attribute_mapping jsonb,
created_at timestamp with time zone,
updated_at timestamp with time zone,
name_id_format text,
dedicated_scope boolean); ALTER TABLE "auth"."saml_providers" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."saml_providers" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."saml_providers"'); END IF; END $compat$;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS sso_provider_id uuid NOT NULL;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS entity_id text NOT NULL;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS metadata_xml text NOT NULL;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS metadata_url text;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS attribute_mapping jsonb;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS name_id_format text;
ALTER TABLE "auth"."saml_providers" ADD COLUMN IF NOT EXISTS dedicated_scope boolean;
DO $compat$ BEGIN IF to_regclass('"auth"."saml_relay_states"') IS NULL THEN CREATE TABLE "auth"."saml_relay_states" (id uuid NOT NULL,
sso_provider_id uuid NOT NULL,
request_id text NOT NULL,
for_email text,
redirect_to text,
created_at timestamp with time zone,
updated_at timestamp with time zone,
flow_state_id uuid); ALTER TABLE "auth"."saml_relay_states" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."saml_relay_states" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."saml_relay_states"'); END IF; END $compat$;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS sso_provider_id uuid NOT NULL;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS request_id text NOT NULL;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS for_email text;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS redirect_to text;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."saml_relay_states" ADD COLUMN IF NOT EXISTS flow_state_id uuid;
DO $compat$ BEGIN IF to_regclass('"auth"."schema_migrations"') IS NULL THEN CREATE TABLE "auth"."schema_migrations" (version character varying(255) NOT NULL); ALTER TABLE "auth"."schema_migrations" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."schema_migrations" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."schema_migrations"'); END IF; END $compat$;
ALTER TABLE "auth"."schema_migrations" ADD COLUMN IF NOT EXISTS version character varying(255) NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."scim_tokens"') IS NULL THEN CREATE TABLE "auth"."scim_tokens" (id uuid NOT NULL,
sso_provider_id uuid NOT NULL,
token_hash text NOT NULL,
prefix text NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL,
expires_at timestamp with time zone,
revoked_at timestamp with time zone,
last_used_at timestamp with time zone); ALTER TABLE "auth"."scim_tokens" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."scim_tokens" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."scim_tokens"'); END IF; END $compat$;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS sso_provider_id uuid NOT NULL;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS token_hash text NOT NULL;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS prefix text NOT NULL;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS expires_at timestamp with time zone;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS revoked_at timestamp with time zone;
ALTER TABLE "auth"."scim_tokens" ADD COLUMN IF NOT EXISTS last_used_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"auth"."scim_users"') IS NULL THEN CREATE TABLE "auth"."scim_users" (id uuid NOT NULL,
sso_provider_id uuid NOT NULL,
user_id uuid,
resource jsonb NOT NULL,
user_name text GENERATED ALWAYS AS (lower((resource ->> 'userName'::text))) STORED NOT NULL,
external_id text GENERATED ALWAYS AS ((resource ->> 'externalId'::text)) STORED,
active boolean GENERATED ALWAYS AS (COALESCE(((resource ->> 'active'::text))::boolean, true)) STORED NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
deleted_at timestamp with time zone); ALTER TABLE "auth"."scim_users" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."scim_users" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."scim_users"'); END IF; END $compat$;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS sso_provider_id uuid NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS user_id uuid;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS resource jsonb NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS user_name text GENERATED ALWAYS AS (lower((resource ->> 'userName'::text))) STORED NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS external_id text GENERATED ALWAYS AS ((resource ->> 'externalId'::text)) STORED;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS active boolean GENERATED ALWAYS AS (COALESCE(((resource ->> 'active'::text))::boolean, true)) STORED NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."scim_users" ADD COLUMN IF NOT EXISTS deleted_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"auth"."sessions"') IS NULL THEN CREATE TABLE "auth"."sessions" (id uuid NOT NULL,
user_id uuid NOT NULL,
created_at timestamp with time zone,
updated_at timestamp with time zone,
factor_id uuid,
aal auth.aal_level,
not_after timestamp with time zone,
refreshed_at timestamp without time zone,
user_agent text,
ip inet,
tag text,
oauth_client_id uuid,
refresh_token_hmac_key text,
refresh_token_counter bigint,
scopes text); ALTER TABLE "auth"."sessions" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."sessions" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."sessions"'); END IF; END $compat$;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS factor_id uuid;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS aal auth.aal_level;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS not_after timestamp with time zone;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS refreshed_at timestamp without time zone;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS user_agent text;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS ip inet;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS tag text;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS oauth_client_id uuid;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS refresh_token_hmac_key text;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS refresh_token_counter bigint;
ALTER TABLE "auth"."sessions" ADD COLUMN IF NOT EXISTS scopes text;
DO $compat$ BEGIN IF to_regclass('"auth"."sso_domains"') IS NULL THEN CREATE TABLE "auth"."sso_domains" (id uuid NOT NULL,
sso_provider_id uuid NOT NULL,
domain text NOT NULL,
created_at timestamp with time zone,
updated_at timestamp with time zone); ALTER TABLE "auth"."sso_domains" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."sso_domains" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."sso_domains"'); END IF; END $compat$;
ALTER TABLE "auth"."sso_domains" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."sso_domains" ADD COLUMN IF NOT EXISTS sso_provider_id uuid NOT NULL;
ALTER TABLE "auth"."sso_domains" ADD COLUMN IF NOT EXISTS domain text NOT NULL;
ALTER TABLE "auth"."sso_domains" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."sso_domains" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"auth"."sso_providers"') IS NULL THEN CREATE TABLE "auth"."sso_providers" (id uuid NOT NULL,
resource_id text,
created_at timestamp with time zone,
updated_at timestamp with time zone,
disabled boolean); ALTER TABLE "auth"."sso_providers" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."sso_providers" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."sso_providers"'); END IF; END $compat$;
ALTER TABLE "auth"."sso_providers" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."sso_providers" ADD COLUMN IF NOT EXISTS resource_id text;
ALTER TABLE "auth"."sso_providers" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."sso_providers" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."sso_providers" ADD COLUMN IF NOT EXISTS disabled boolean;
DO $compat$ BEGIN IF to_regclass('"auth"."users"') IS NULL THEN CREATE TABLE "auth"."users" (instance_id uuid,
id uuid NOT NULL,
aud character varying(255),
role character varying(255),
email character varying(255),
encrypted_password character varying(255),
email_confirmed_at timestamp with time zone,
invited_at timestamp with time zone,
confirmation_token character varying(255),
confirmation_sent_at timestamp with time zone,
recovery_token character varying(255),
recovery_sent_at timestamp with time zone,
email_change_token_new character varying(255),
email_change character varying(255),
email_change_sent_at timestamp with time zone,
last_sign_in_at timestamp with time zone,
raw_app_meta_data jsonb,
raw_user_meta_data jsonb,
is_super_admin boolean,
created_at timestamp with time zone,
updated_at timestamp with time zone,
phone text DEFAULT NULL::character varying,
phone_confirmed_at timestamp with time zone,
phone_change text DEFAULT ''::character varying,
phone_change_token character varying(255) DEFAULT ''::character varying,
phone_change_sent_at timestamp with time zone,
confirmed_at timestamp with time zone GENERATED ALWAYS AS (LEAST(email_confirmed_at, phone_confirmed_at)) STORED,
email_change_token_current character varying(255) DEFAULT ''::character varying,
email_change_confirm_status smallint DEFAULT 0,
banned_until timestamp with time zone,
reauthentication_token character varying(255) DEFAULT ''::character varying,
reauthentication_sent_at timestamp with time zone,
is_sso_user boolean DEFAULT false NOT NULL,
deleted_at timestamp with time zone,
is_anonymous boolean DEFAULT false NOT NULL); ALTER TABLE "auth"."users" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."users" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."users"'); END IF; END $compat$;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS instance_id uuid;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS id uuid NOT NULL;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS aud character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS role character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS encrypted_password character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email_confirmed_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS invited_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS confirmation_token character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS recovery_token character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS recovery_sent_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email_change_token_new character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email_change character varying(255);
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email_change_sent_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS last_sign_in_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS raw_app_meta_data jsonb;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS raw_user_meta_data jsonb;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS is_super_admin boolean;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS phone text DEFAULT NULL::character varying;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS phone_change text DEFAULT ''::character varying;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS phone_change_token character varying(255) DEFAULT ''::character varying;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS confirmed_at timestamp with time zone GENERATED ALWAYS AS (LEAST(email_confirmed_at, phone_confirmed_at)) STORED;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email_change_token_current character varying(255) DEFAULT ''::character varying;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint DEFAULT 0;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS banned_until timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS reauthentication_token character varying(255) DEFAULT ''::character varying;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false NOT NULL;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS deleted_at timestamp with time zone;
ALTER TABLE "auth"."users" ADD COLUMN IF NOT EXISTS is_anonymous boolean DEFAULT false NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."webauthn_challenges"') IS NULL THEN CREATE TABLE "auth"."webauthn_challenges" (id uuid DEFAULT gen_random_uuid() NOT NULL,
user_id uuid,
challenge_type text NOT NULL,
session_data jsonb NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL,
expires_at timestamp with time zone NOT NULL); ALTER TABLE "auth"."webauthn_challenges" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."webauthn_challenges" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."webauthn_challenges"'); END IF; END $compat$;
ALTER TABLE "auth"."webauthn_challenges" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "auth"."webauthn_challenges" ADD COLUMN IF NOT EXISTS user_id uuid;
ALTER TABLE "auth"."webauthn_challenges" ADD COLUMN IF NOT EXISTS challenge_type text NOT NULL;
ALTER TABLE "auth"."webauthn_challenges" ADD COLUMN IF NOT EXISTS session_data jsonb NOT NULL;
ALTER TABLE "auth"."webauthn_challenges" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."webauthn_challenges" ADD COLUMN IF NOT EXISTS expires_at timestamp with time zone NOT NULL;
DO $compat$ BEGIN IF to_regclass('"auth"."webauthn_credentials"') IS NULL THEN CREATE TABLE "auth"."webauthn_credentials" (id uuid DEFAULT gen_random_uuid() NOT NULL,
user_id uuid NOT NULL,
credential_id bytea NOT NULL,
public_key bytea NOT NULL,
attestation_type text DEFAULT ''::text NOT NULL,
aaguid uuid,
sign_count bigint DEFAULT 0 NOT NULL,
transports jsonb DEFAULT '[]'::jsonb NOT NULL,
backup_eligible boolean DEFAULT false NOT NULL,
backed_up boolean DEFAULT false NOT NULL,
friendly_name text DEFAULT ''::text NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
last_used_at timestamp with time zone); ALTER TABLE "auth"."webauthn_credentials" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "auth"."webauthn_credentials" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"auth"."webauthn_credentials"'); END IF; END $compat$;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS credential_id bytea NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS public_key bytea NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS attestation_type text DEFAULT ''::text NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS aaguid uuid;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS sign_count bigint DEFAULT 0 NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS transports jsonb DEFAULT '[]'::jsonb NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS backup_eligible boolean DEFAULT false NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS backed_up boolean DEFAULT false NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS friendly_name text DEFAULT ''::text NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "auth"."webauthn_credentials" ADD COLUMN IF NOT EXISTS last_used_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"storage"."bucket_lifecycle_states"') IS NULL THEN CREATE TABLE "storage"."bucket_lifecycle_states" (bucket_id text NOT NULL,
generation uuid,
next_run_at timestamp with time zone,
claim_id uuid,
claim_until timestamp with time zone,
continuation jsonb,
last_started_at timestamp with time zone,
last_completed_at timestamp with time zone,
last_success_at timestamp with time zone,
last_result jsonb,
failure_count integer DEFAULT 0 NOT NULL,
last_error jsonb,
updated_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "storage"."bucket_lifecycle_states" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."bucket_lifecycle_states" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."bucket_lifecycle_states"'); END IF; END $compat$;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS bucket_id text NOT NULL;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS generation uuid;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS next_run_at timestamp with time zone;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS claim_id uuid;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS claim_until timestamp with time zone;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS continuation jsonb;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS last_started_at timestamp with time zone;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS last_completed_at timestamp with time zone;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS last_success_at timestamp with time zone;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS last_result jsonb;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS failure_count integer DEFAULT 0 NOT NULL;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS last_error jsonb;
ALTER TABLE "storage"."bucket_lifecycle_states" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"storage"."buckets"') IS NULL THEN CREATE TABLE "storage"."buckets" (id text NOT NULL,
name text NOT NULL,
owner uuid,
created_at timestamp with time zone DEFAULT now(),
updated_at timestamp with time zone DEFAULT now(),
public boolean DEFAULT false,
avif_autodetection boolean DEFAULT false,
file_size_limit bigint,
allowed_mime_types text[],
owner_id text,
type storage.buckettype DEFAULT 'STANDARD'::storage.buckettype NOT NULL,
versioning_status text DEFAULT 'DISABLED'::text NOT NULL,
lifecycle_configuration jsonb,
lifecycle_configuration_generation uuid); ALTER TABLE "storage"."buckets" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."buckets" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."buckets"'); END IF; END $compat$;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS id text NOT NULL;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS name text NOT NULL;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS owner uuid;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now();
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now();
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS public boolean DEFAULT false;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS avif_autodetection boolean DEFAULT false;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS file_size_limit bigint;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS allowed_mime_types text[];
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS owner_id text;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS type storage.buckettype DEFAULT 'STANDARD'::storage.buckettype NOT NULL;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS versioning_status text DEFAULT 'DISABLED'::text NOT NULL;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS lifecycle_configuration jsonb;
ALTER TABLE "storage"."buckets" ADD COLUMN IF NOT EXISTS lifecycle_configuration_generation uuid;
DO $compat$ BEGIN IF to_regclass('"storage"."buckets_analytics"') IS NULL THEN CREATE TABLE "storage"."buckets_analytics" (name text NOT NULL,
type storage.buckettype DEFAULT 'ANALYTICS'::storage.buckettype NOT NULL,
format text DEFAULT 'ICEBERG'::text NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
id uuid DEFAULT gen_random_uuid() NOT NULL,
deleted_at timestamp with time zone); ALTER TABLE "storage"."buckets_analytics" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."buckets_analytics" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."buckets_analytics"'); END IF; END $compat$;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS name text NOT NULL;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS type storage.buckettype DEFAULT 'ANALYTICS'::storage.buckettype NOT NULL;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS format text DEFAULT 'ICEBERG'::text NOT NULL;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "storage"."buckets_analytics" ADD COLUMN IF NOT EXISTS deleted_at timestamp with time zone;
DO $compat$ BEGIN IF to_regclass('"storage"."buckets_vectors"') IS NULL THEN CREATE TABLE "storage"."buckets_vectors" (id text NOT NULL,
type storage.buckettype DEFAULT 'VECTOR'::storage.buckettype NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "storage"."buckets_vectors" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."buckets_vectors" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."buckets_vectors"'); END IF; END $compat$;
ALTER TABLE "storage"."buckets_vectors" ADD COLUMN IF NOT EXISTS id text NOT NULL;
ALTER TABLE "storage"."buckets_vectors" ADD COLUMN IF NOT EXISTS type storage.buckettype DEFAULT 'VECTOR'::storage.buckettype NOT NULL;
ALTER TABLE "storage"."buckets_vectors" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "storage"."buckets_vectors" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"storage"."lifecycle_abandoned_artifacts"') IS NULL THEN CREATE TABLE "storage"."lifecycle_abandoned_artifacts" (bucket_id text NOT NULL,
key text NOT NULL,
name text NOT NULL,
version text,
attempted_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."lifecycle_abandoned_artifacts" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."lifecycle_abandoned_artifacts"'); END IF; END $compat$;
ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ADD COLUMN IF NOT EXISTS bucket_id text NOT NULL;
ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ADD COLUMN IF NOT EXISTS key text NOT NULL;
ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ADD COLUMN IF NOT EXISTS name text NOT NULL;
ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ADD COLUMN IF NOT EXISTS version text;
ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ADD COLUMN IF NOT EXISTS attempted_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"storage"."migrations"') IS NULL THEN CREATE TABLE "storage"."migrations" (id integer NOT NULL,
name character varying(100) NOT NULL,
hash character varying(40) NOT NULL,
executed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP); ALTER TABLE "storage"."migrations" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."migrations" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."migrations"'); END IF; END $compat$;
ALTER TABLE "storage"."migrations" ADD COLUMN IF NOT EXISTS id integer NOT NULL;
ALTER TABLE "storage"."migrations" ADD COLUMN IF NOT EXISTS name character varying(100) NOT NULL;
ALTER TABLE "storage"."migrations" ADD COLUMN IF NOT EXISTS hash character varying(40) NOT NULL;
ALTER TABLE "storage"."migrations" ADD COLUMN IF NOT EXISTS executed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP;
DO $compat$ BEGIN IF to_regclass('"storage"."objects"') IS NULL THEN CREATE TABLE "storage"."objects" (id uuid DEFAULT gen_random_uuid() NOT NULL,
bucket_id text,
name text,
owner uuid,
created_at timestamp with time zone DEFAULT now(),
updated_at timestamp with time zone DEFAULT now(),
last_accessed_at timestamp with time zone DEFAULT now(),
metadata jsonb,
path_tokens text[] GENERATED ALWAYS AS (string_to_array(name, '/'::text)) STORED,
version text,
owner_id text,
user_metadata jsonb,
archived_at timestamp with time zone,
is_delete_marker boolean DEFAULT false NOT NULL,
is_versioned boolean DEFAULT false NOT NULL); ALTER TABLE "storage"."objects" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."objects" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."objects"'); END IF; END $compat$;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS bucket_id text;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS name text;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS owner uuid;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now();
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now();
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS last_accessed_at timestamp with time zone DEFAULT now();
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS metadata jsonb;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS path_tokens text[] GENERATED ALWAYS AS (string_to_array(name, '/'::text)) STORED;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS version text;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS owner_id text;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS user_metadata jsonb;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS archived_at timestamp with time zone;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS is_delete_marker boolean DEFAULT false NOT NULL;
ALTER TABLE "storage"."objects" ADD COLUMN IF NOT EXISTS is_versioned boolean DEFAULT false NOT NULL;
DO $compat$ BEGIN IF to_regclass('"storage"."s3_multipart_uploads"') IS NULL THEN CREATE TABLE "storage"."s3_multipart_uploads" (id text NOT NULL,
in_progress_size bigint DEFAULT 0 NOT NULL,
upload_signature text NOT NULL,
bucket_id text NOT NULL,
key text NOT NULL,
version text NOT NULL,
owner_id text,
created_at timestamp with time zone DEFAULT now() NOT NULL,
user_metadata jsonb,
metadata jsonb); ALTER TABLE "storage"."s3_multipart_uploads" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."s3_multipart_uploads" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."s3_multipart_uploads"'); END IF; END $compat$;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS id text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS in_progress_size bigint DEFAULT 0 NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS upload_signature text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS bucket_id text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS key text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS version text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS owner_id text;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS user_metadata jsonb;
ALTER TABLE "storage"."s3_multipart_uploads" ADD COLUMN IF NOT EXISTS metadata jsonb;
DO $compat$ BEGIN IF to_regclass('"storage"."s3_multipart_uploads_parts"') IS NULL THEN CREATE TABLE "storage"."s3_multipart_uploads_parts" (id uuid DEFAULT gen_random_uuid() NOT NULL,
upload_id text NOT NULL,
size bigint DEFAULT 0 NOT NULL,
part_number integer NOT NULL,
bucket_id text NOT NULL,
key text NOT NULL,
etag text NOT NULL,
owner_id text,
version text NOT NULL,
created_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "storage"."s3_multipart_uploads_parts" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."s3_multipart_uploads_parts" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."s3_multipart_uploads_parts"'); END IF; END $compat$;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS id uuid DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS upload_id text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS size bigint DEFAULT 0 NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS part_number integer NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS bucket_id text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS key text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS etag text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS owner_id text;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS version text NOT NULL;
ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF to_regclass('"storage"."vector_indexes"') IS NULL THEN CREATE TABLE "storage"."vector_indexes" (id text DEFAULT gen_random_uuid() NOT NULL,
name text NOT NULL,
bucket_id text NOT NULL,
data_type text NOT NULL,
dimension integer NOT NULL,
distance_metric text NOT NULL,
metadata_configuration jsonb,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL); ALTER TABLE "storage"."vector_indexes" ENABLE ROW LEVEL SECURITY; REVOKE ALL ON TABLE "storage"."vector_indexes" FROM PUBLIC,anon,authenticated; INSERT INTO fmv2_new_managed_tables VALUES('"storage"."vector_indexes"'); END IF; END $compat$;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS id text DEFAULT gen_random_uuid() NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS name text NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS bucket_id text NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS data_type text NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS dimension integer NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS distance_metric text NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS metadata_configuration jsonb;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS created_at timestamp with time zone DEFAULT now() NOT NULL;
ALTER TABLE "storage"."vector_indexes" ADD COLUMN IF NOT EXISTS updated_at timestamp with time zone DEFAULT now() NOT NULL;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."audit_log_entries"') THEN ALTER TABLE "auth"."audit_log_entries" ADD CONSTRAINT "audit_log_entries_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_authorization_url_https" CHECK (authorization_url IS NULL OR authorization_url ~~ 'https://%'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_authorization_url_length" CHECK (authorization_url IS NULL OR char_length(authorization_url) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_client_id_length" CHECK (char_length(client_id) >= 1 AND char_length(client_id) <= 512); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_discovery_url_length" CHECK (discovery_url IS NULL OR char_length(discovery_url) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_identifier_format" CHECK (identifier ~ '^[a-z0-9][a-z0-9:-]{0,48}[a-z0-9]$'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_identifier_key" UNIQUE (identifier); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_issuer_length" CHECK (issuer IS NULL OR char_length(issuer) >= 1 AND char_length(issuer) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_jwks_uri_https" CHECK (jwks_uri IS NULL OR jwks_uri ~~ 'https://%'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_jwks_uri_length" CHECK (jwks_uri IS NULL OR char_length(jwks_uri) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_name_length" CHECK (char_length(name) >= 1 AND char_length(name) <= 100); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_oauth2_requires_endpoints" CHECK (provider_type <> 'oauth2'::text OR authorization_url IS NOT NULL AND token_url IS NOT NULL AND userinfo_url IS NOT NULL); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_oidc_discovery_url_https" CHECK (provider_type <> 'oidc'::text OR discovery_url IS NULL OR discovery_url ~~ 'https://%'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_oidc_issuer_https" CHECK (provider_type <> 'oidc'::text OR issuer IS NULL OR issuer ~~ 'https://%'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_oidc_requires_issuer" CHECK (provider_type <> 'oidc'::text OR issuer IS NOT NULL); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_provider_type_check" CHECK (provider_type = ANY (ARRAY['oauth2'::text, 'oidc'::text])); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_token_url_https" CHECK (token_url IS NULL OR token_url ~~ 'https://%'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_token_url_length" CHECK (token_url IS NULL OR char_length(token_url) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_userinfo_url_https" CHECK (userinfo_url IS NULL OR userinfo_url ~~ 'https://%'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."custom_oauth_providers"') THEN ALTER TABLE "auth"."custom_oauth_providers" ADD CONSTRAINT "custom_oauth_providers_userinfo_url_length" CHECK (userinfo_url IS NULL OR char_length(userinfo_url) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."flow_state"') THEN ALTER TABLE "auth"."flow_state" ADD CONSTRAINT "flow_state_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."identities"') THEN ALTER TABLE "auth"."identities" ADD CONSTRAINT "identities_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."identities"') THEN ALTER TABLE "auth"."identities" ADD CONSTRAINT "identities_provider_id_provider_unique" UNIQUE (provider_id, provider); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."instances"') THEN ALTER TABLE "auth"."instances" ADD CONSTRAINT "instances_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_amr_claims"') THEN ALTER TABLE "auth"."mfa_amr_claims" ADD CONSTRAINT "amr_id_pk" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_amr_claims"') THEN ALTER TABLE "auth"."mfa_amr_claims" ADD CONSTRAINT "mfa_amr_claims_session_id_authentication_method_pkey" UNIQUE (session_id, authentication_method); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_challenges"') THEN ALTER TABLE "auth"."mfa_challenges" ADD CONSTRAINT "mfa_challenges_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_factors"') THEN ALTER TABLE "auth"."mfa_factors" ADD CONSTRAINT "mfa_factors_last_challenged_at_key" UNIQUE (last_challenged_at); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_factors"') THEN ALTER TABLE "auth"."mfa_factors" ADD CONSTRAINT "mfa_factors_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_code_sets"') THEN ALTER TABLE "auth"."mfa_recovery_code_sets" ADD CONSTRAINT "mfa_recovery_code_sets_failed_verification_count_check" CHECK (failed_verification_count >= 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_code_sets"') THEN ALTER TABLE "auth"."mfa_recovery_code_sets" ADD CONSTRAINT "mfa_recovery_code_sets_mfa_factor_id_key" UNIQUE (mfa_factor_id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_code_sets"') THEN ALTER TABLE "auth"."mfa_recovery_code_sets" ADD CONSTRAINT "mfa_recovery_code_sets_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_code_sets"') THEN ALTER TABLE "auth"."mfa_recovery_code_sets" ADD CONSTRAINT "mfa_recovery_code_sets_user_id_key" UNIQUE (user_id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_codes"') THEN ALTER TABLE "auth"."mfa_recovery_codes" ADD CONSTRAINT "mfa_recovery_codes_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_authorization_code_key" UNIQUE (authorization_code); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_authorization_code_length" CHECK (char_length(authorization_code) <= 255); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_authorization_id_key" UNIQUE (authorization_id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_code_challenge_length" CHECK (char_length(code_challenge) <= 128); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_expires_at_future" CHECK (expires_at > created_at); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_nonce_length" CHECK (char_length(nonce) <= 255); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_redirect_uri_length" CHECK (char_length(redirect_uri) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_resource_length" CHECK (char_length(resource) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_scope_length" CHECK (char_length(scope) <= 4096); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_state_length" CHECK (char_length(state) <= 4096); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_client_states"') THEN ALTER TABLE "auth"."oauth_client_states" ADD CONSTRAINT "oauth_client_states_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_clients"') THEN ALTER TABLE "auth"."oauth_clients" ADD CONSTRAINT "oauth_clients_client_name_length" CHECK (char_length(client_name) <= 1024); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_clients"') THEN ALTER TABLE "auth"."oauth_clients" ADD CONSTRAINT "oauth_clients_client_uri_length" CHECK (char_length(client_uri) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_clients"') THEN ALTER TABLE "auth"."oauth_clients" ADD CONSTRAINT "oauth_clients_logo_uri_length" CHECK (char_length(logo_uri) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_clients"') THEN ALTER TABLE "auth"."oauth_clients" ADD CONSTRAINT "oauth_clients_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_clients"') THEN ALTER TABLE "auth"."oauth_clients" ADD CONSTRAINT "oauth_clients_token_endpoint_auth_method_check" CHECK (token_endpoint_auth_method = ANY (ARRAY['client_secret_basic'::text, 'client_secret_post'::text, 'none'::text])); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_revoked_after_granted" CHECK (revoked_at IS NULL OR revoked_at >= granted_at); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_scopes_length" CHECK (char_length(scopes) <= 2048); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_scopes_not_empty" CHECK (char_length(TRIM(BOTH FROM scopes)) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_user_client_unique" UNIQUE (user_id, client_id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."one_time_tokens"') THEN ALTER TABLE "auth"."one_time_tokens" ADD CONSTRAINT "one_time_tokens_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."one_time_tokens"') THEN ALTER TABLE "auth"."one_time_tokens" ADD CONSTRAINT "one_time_tokens_token_hash_check" CHECK (char_length(token_hash) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."refresh_tokens"') THEN ALTER TABLE "auth"."refresh_tokens" ADD CONSTRAINT "refresh_tokens_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."refresh_tokens"') THEN ALTER TABLE "auth"."refresh_tokens" ADD CONSTRAINT "refresh_tokens_token_unique" UNIQUE (token); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_providers"') THEN ALTER TABLE "auth"."saml_providers" ADD CONSTRAINT "entity_id not empty" CHECK (char_length(entity_id) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_providers"') THEN ALTER TABLE "auth"."saml_providers" ADD CONSTRAINT "metadata_url not empty" CHECK (metadata_url = NULL::text OR char_length(metadata_url) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_providers"') THEN ALTER TABLE "auth"."saml_providers" ADD CONSTRAINT "metadata_xml not empty" CHECK (char_length(metadata_xml) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_providers"') THEN ALTER TABLE "auth"."saml_providers" ADD CONSTRAINT "saml_providers_entity_id_key" UNIQUE (entity_id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_providers"') THEN ALTER TABLE "auth"."saml_providers" ADD CONSTRAINT "saml_providers_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_relay_states"') THEN ALTER TABLE "auth"."saml_relay_states" ADD CONSTRAINT "request_id not empty" CHECK (char_length(request_id) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_relay_states"') THEN ALTER TABLE "auth"."saml_relay_states" ADD CONSTRAINT "saml_relay_states_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."schema_migrations"') THEN ALTER TABLE "auth"."schema_migrations" ADD CONSTRAINT "schema_migrations_pkey" PRIMARY KEY (version); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_tokens"') THEN ALTER TABLE "auth"."scim_tokens" ADD CONSTRAINT "scim_tokens_expires_at_future" CHECK (expires_at IS NULL OR expires_at > created_at); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_tokens"') THEN ALTER TABLE "auth"."scim_tokens" ADD CONSTRAINT "scim_tokens_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_tokens"') THEN ALTER TABLE "auth"."scim_tokens" ADD CONSTRAINT "scim_tokens_revoked_after_created" CHECK (revoked_at IS NULL OR revoked_at >= created_at); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_tokens"') THEN ALTER TABLE "auth"."scim_tokens" ADD CONSTRAINT "scim_tokens_token_hash_check" CHECK (token_hash ~ '^[0-9a-f]{64}$'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_users"') THEN ALTER TABLE "auth"."scim_users" ADD CONSTRAINT "scim_users_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sessions"') THEN ALTER TABLE "auth"."sessions" ADD CONSTRAINT "sessions_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sessions"') THEN ALTER TABLE "auth"."sessions" ADD CONSTRAINT "sessions_scopes_length" CHECK (char_length(scopes) <= 4096); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sso_domains"') THEN ALTER TABLE "auth"."sso_domains" ADD CONSTRAINT "domain not empty" CHECK (char_length(domain) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sso_domains"') THEN ALTER TABLE "auth"."sso_domains" ADD CONSTRAINT "sso_domains_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sso_providers"') THEN ALTER TABLE "auth"."sso_providers" ADD CONSTRAINT "resource_id not empty" CHECK (resource_id = NULL::text OR char_length(resource_id) > 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sso_providers"') THEN ALTER TABLE "auth"."sso_providers" ADD CONSTRAINT "sso_providers_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."users"') THEN ALTER TABLE "auth"."users" ADD CONSTRAINT "users_email_change_confirm_status_check" CHECK (email_change_confirm_status >= 0 AND email_change_confirm_status <= 2); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."users"') THEN ALTER TABLE "auth"."users" ADD CONSTRAINT "users_phone_key" UNIQUE (phone); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."users"') THEN ALTER TABLE "auth"."users" ADD CONSTRAINT "users_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."webauthn_challenges"') THEN ALTER TABLE "auth"."webauthn_challenges" ADD CONSTRAINT "webauthn_challenges_challenge_type_check" CHECK (challenge_type = ANY (ARRAY['signup'::text, 'registration'::text, 'authentication'::text])); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."webauthn_challenges"') THEN ALTER TABLE "auth"."webauthn_challenges" ADD CONSTRAINT "webauthn_challenges_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."webauthn_credentials"') THEN ALTER TABLE "auth"."webauthn_credentials" ADD CONSTRAINT "webauthn_credentials_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."bucket_lifecycle_states"') THEN ALTER TABLE "storage"."bucket_lifecycle_states" ADD CONSTRAINT "bucket_lifecycle_continuation_object_check" CHECK (continuation IS NULL OR jsonb_typeof(continuation) = 'object'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."bucket_lifecycle_states"') THEN ALTER TABLE "storage"."bucket_lifecycle_states" ADD CONSTRAINT "bucket_lifecycle_failure_count_check" CHECK (failure_count >= 0); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."bucket_lifecycle_states"') THEN ALTER TABLE "storage"."bucket_lifecycle_states" ADD CONSTRAINT "bucket_lifecycle_last_result_object_check" CHECK (last_result IS NULL OR jsonb_typeof(last_result) = 'object'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."bucket_lifecycle_states"') THEN ALTER TABLE "storage"."bucket_lifecycle_states" ADD CONSTRAINT "bucket_lifecycle_recovery_due_check" CHECK (next_run_at IS NOT NULL OR NOT jsonb_path_exists(COALESCE(continuation, '{}'::jsonb), '$."batch"."inFlight"'::jsonpath)); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."bucket_lifecycle_states"') THEN ALTER TABLE "storage"."bucket_lifecycle_states" ADD CONSTRAINT "bucket_lifecycle_states_pkey" PRIMARY KEY (bucket_id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets"') THEN ALTER TABLE "storage"."buckets" ADD CONSTRAINT "buckets_lifecycle_configuration_pair_check" CHECK ((lifecycle_configuration IS NULL) = (lifecycle_configuration_generation IS NULL)); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets"') THEN ALTER TABLE "storage"."buckets" ADD CONSTRAINT "buckets_lifecycle_configuration_shape_check" CHECK (lifecycle_configuration IS NULL OR jsonb_typeof(lifecycle_configuration) = 'object'::text AND lifecycle_configuration ? 'rules'::text AND
CASE
    WHEN jsonb_typeof(lifecycle_configuration -> 'rules'::text) = 'array'::text THEN jsonb_array_length(lifecycle_configuration -> 'rules'::text) >= 1 AND jsonb_array_length(lifecycle_configuration -> 'rules'::text) <= 1000
    ELSE false
END); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets"') THEN ALTER TABLE "storage"."buckets" ADD CONSTRAINT "buckets_lifecycle_configuration_standard_only_check" CHECK (type = 'STANDARD'::storage.buckettype OR lifecycle_configuration IS NULL AND lifecycle_configuration_generation IS NULL); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets"') THEN ALTER TABLE "storage"."buckets" ADD CONSTRAINT "buckets_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets"') THEN ALTER TABLE "storage"."buckets" ADD CONSTRAINT "buckets_versioning_standard_only_check" CHECK (type = 'STANDARD'::storage.buckettype OR versioning_status = 'DISABLED'::text); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets"') THEN ALTER TABLE "storage"."buckets" ADD CONSTRAINT "buckets_versioning_status_check" CHECK (versioning_status = ANY (ARRAY['DISABLED'::text, 'ENABLED'::text, 'SUSPENDED'::text])); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets_analytics"') THEN ALTER TABLE "storage"."buckets_analytics" ADD CONSTRAINT "buckets_analytics_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."buckets_vectors"') THEN ALTER TABLE "storage"."buckets_vectors" ADD CONSTRAINT "buckets_vectors_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."lifecycle_abandoned_artifacts"') THEN ALTER TABLE "storage"."lifecycle_abandoned_artifacts" ADD CONSTRAINT "lifecycle_abandoned_artifacts_pkey" PRIMARY KEY (bucket_id, key); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."migrations"') THEN ALTER TABLE "storage"."migrations" ADD CONSTRAINT "migrations_name_key" UNIQUE (name); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."migrations"') THEN ALTER TABLE "storage"."migrations" ADD CONSTRAINT "migrations_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."objects"') THEN ALTER TABLE "storage"."objects" ADD CONSTRAINT "objects_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."s3_multipart_uploads"') THEN ALTER TABLE "storage"."s3_multipart_uploads" ADD CONSTRAINT "s3_multipart_uploads_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."s3_multipart_uploads_parts"') THEN ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD CONSTRAINT "s3_multipart_uploads_parts_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."vector_indexes"') THEN ALTER TABLE "storage"."vector_indexes" ADD CONSTRAINT "vector_indexes_pkey" PRIMARY KEY (id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."identities"') THEN ALTER TABLE "auth"."identities" ADD CONSTRAINT "identities_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_amr_claims"') THEN ALTER TABLE "auth"."mfa_amr_claims" ADD CONSTRAINT "mfa_amr_claims_session_id_fkey" FOREIGN KEY (session_id) REFERENCES auth.sessions(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_challenges"') THEN ALTER TABLE "auth"."mfa_challenges" ADD CONSTRAINT "mfa_challenges_auth_factor_id_fkey" FOREIGN KEY (factor_id) REFERENCES auth.mfa_factors(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_factors"') THEN ALTER TABLE "auth"."mfa_factors" ADD CONSTRAINT "mfa_factors_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_code_sets"') THEN ALTER TABLE "auth"."mfa_recovery_code_sets" ADD CONSTRAINT "mfa_recovery_code_sets_mfa_factor_id_fkey" FOREIGN KEY (mfa_factor_id) REFERENCES auth.mfa_factors(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_code_sets"') THEN ALTER TABLE "auth"."mfa_recovery_code_sets" ADD CONSTRAINT "mfa_recovery_code_sets_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."mfa_recovery_codes"') THEN ALTER TABLE "auth"."mfa_recovery_codes" ADD CONSTRAINT "mfa_recovery_codes_mfa_recovery_code_set_id_fkey" FOREIGN KEY (mfa_recovery_code_set_id) REFERENCES auth.mfa_recovery_code_sets(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_client_id_fkey" FOREIGN KEY (client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_authorizations"') THEN ALTER TABLE "auth"."oauth_authorizations" ADD CONSTRAINT "oauth_authorizations_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_client_id_fkey" FOREIGN KEY (client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."oauth_consents"') THEN ALTER TABLE "auth"."oauth_consents" ADD CONSTRAINT "oauth_consents_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."one_time_tokens"') THEN ALTER TABLE "auth"."one_time_tokens" ADD CONSTRAINT "one_time_tokens_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."refresh_tokens"') THEN ALTER TABLE "auth"."refresh_tokens" ADD CONSTRAINT "refresh_tokens_session_id_fkey" FOREIGN KEY (session_id) REFERENCES auth.sessions(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_providers"') THEN ALTER TABLE "auth"."saml_providers" ADD CONSTRAINT "saml_providers_sso_provider_id_fkey" FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_relay_states"') THEN ALTER TABLE "auth"."saml_relay_states" ADD CONSTRAINT "saml_relay_states_flow_state_id_fkey" FOREIGN KEY (flow_state_id) REFERENCES auth.flow_state(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."saml_relay_states"') THEN ALTER TABLE "auth"."saml_relay_states" ADD CONSTRAINT "saml_relay_states_sso_provider_id_fkey" FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_tokens"') THEN ALTER TABLE "auth"."scim_tokens" ADD CONSTRAINT "scim_tokens_sso_provider_id_fkey" FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_users"') THEN ALTER TABLE "auth"."scim_users" ADD CONSTRAINT "scim_users_sso_provider_id_fkey" FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."scim_users"') THEN ALTER TABLE "auth"."scim_users" ADD CONSTRAINT "scim_users_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sessions"') THEN ALTER TABLE "auth"."sessions" ADD CONSTRAINT "sessions_oauth_client_id_fkey" FOREIGN KEY (oauth_client_id) REFERENCES auth.oauth_clients(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sessions"') THEN ALTER TABLE "auth"."sessions" ADD CONSTRAINT "sessions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."sso_domains"') THEN ALTER TABLE "auth"."sso_domains" ADD CONSTRAINT "sso_domains_sso_provider_id_fkey" FOREIGN KEY (sso_provider_id) REFERENCES auth.sso_providers(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."webauthn_challenges"') THEN ALTER TABLE "auth"."webauthn_challenges" ADD CONSTRAINT "webauthn_challenges_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"auth"."webauthn_credentials"') THEN ALTER TABLE "auth"."webauthn_credentials" ADD CONSTRAINT "webauthn_credentials_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."bucket_lifecycle_states"') THEN ALTER TABLE "storage"."bucket_lifecycle_states" ADD CONSTRAINT "bucket_lifecycle_states_bucket_id_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."objects"') THEN ALTER TABLE "storage"."objects" ADD CONSTRAINT "objects_bucketId_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."s3_multipart_uploads"') THEN ALTER TABLE "storage"."s3_multipart_uploads" ADD CONSTRAINT "s3_multipart_uploads_bucket_id_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."s3_multipart_uploads_parts"') THEN ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD CONSTRAINT "s3_multipart_uploads_parts_bucket_id_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets(id); END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."s3_multipart_uploads_parts"') THEN ALTER TABLE "storage"."s3_multipart_uploads_parts" ADD CONSTRAINT "s3_multipart_uploads_parts_upload_id_fkey" FOREIGN KEY (upload_id) REFERENCES storage.s3_multipart_uploads(id) ON DELETE CASCADE; END IF; END $compat$;
DO $compat$ BEGIN IF EXISTS(SELECT 1 FROM fmv2_new_managed_tables WHERE name='"storage"."vector_indexes"') THEN ALTER TABLE "storage"."vector_indexes" ADD CONSTRAINT "vector_indexes_bucket_id_fkey" FOREIGN KEY (bucket_id) REFERENCES storage.buckets_vectors(id); END IF; END $compat$;
DROP TABLE fmv2_new_managed_tables;
