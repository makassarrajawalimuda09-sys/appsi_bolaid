# APSSI BolaID — Batch 01 Acceptance Report

## 1. Metadata

| Item | Value |
|---|---|
| Batch | 01 — Core Extensions and Schemas |
| Migration | 20261217150237_core_extensions_and_schemas.sql |
| Target | Local Supabase only |
| Database | 127.0.0.1:55432 |
| CLI | Supabase CLI 3.4.0 |
| Execution date | 2026-12-17 |
| Status | PASS — P2 follow-up recorded |

## 2. Migration execution evidence

Supabase CLI output:
- Applying migration 20261217150237_core_extensions_and_schemas.sql
- Local database is up to date.
- Local migration version and Local DB version both equal 20261217150237.

No hosted project was linked or modified.

## 3. Post-migration verification

| Check | Result | Evidence |
|---|---|---|
| private schema exists | PASS | Owner postgres |
| audit schema exists | PASS | Owner postgres |
| reporting schema exists | PASS | Owner postgres |
| Internal schema ACL | PASS | postgres=UC only |
| anon schema USAGE/CREATE | PASS | false / false |
| authenticated schema USAGE/CREATE | PASS | false / false |
| service_role schema USAGE/CREATE | PASS | false / false |
| Timestamp helper exists | PASS | private.set_updated_at() |
| Function security mode | PASS | SECURITY INVOKER |
| Function search_path | PASS | pg_catalog |
| Function EXECUTE for anon | PASS | false |
| Function EXECUTE for authenticated | PASS | false |
| Function EXECUTE for service_role | PASS | false |
| Default privileges baseline | PASS — unchanged from pre-migration inspection | public/storage ACLs inspected |

## 4. Risk register

### B01-P2-01 — Broad existing default privileges

Severity: P2

Finding:
Existing Supabase default privileges for public and storage include grants to API roles for future tables, sequences, and functions.

Disposition:
This configuration was observed before Batch 01 and remained present after Batch 01. Batch 01 did not modify it.

Required mitigation before application table creation:
1. Define explicit schema exposure policy.
2. Define least-privilege default privileges for application objects.
3. Review grantor-specific default ACLs.
4. Verify effective table, sequence, and function privileges.
5. Enable RLS on exposed application tables.
6. Do not modify Supabase-managed storage privileges without separate review.

Status: OPEN — must be addressed before application data exposure.

## 5. Scope and limitations

Batch 01 creates:
- private
- audit
- reporting
- private.set_updated_at()

Batch 01 does not:
- Create application tables.
- Create user roles or permissions.
- Create APSSI organization records.
- Configure client RLS policies.
- Modify Supabase-managed schemas.
- Modify default privileges in public or storage.
- Connect to or deploy against a hosted Supabase project.

## 6. Acceptance decision

Batch 01 is accepted for the local development baseline.

Acceptance is subject to the recorded P2 follow-up. The P2 item must be addressed before application tables are exposed through the Data API.

No production deployment is authorized by this acceptance.

## 7. Evidence provenance

Evidence consists of:
- Supabase CLI migration execution output.
- Supabase CLI migration list output.
- Read-only PostgreSQL catalog checks.
- Pre-migration baseline catalog inspection.

This report records observed results; it does not claim independent production validation.