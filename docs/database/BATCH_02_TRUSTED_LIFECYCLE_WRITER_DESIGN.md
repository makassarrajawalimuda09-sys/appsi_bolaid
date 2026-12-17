# Batch 02 — Trusted Lifecycle Writer Design

Status: DESIGN DECISION APPROVED — IMPLEMENTATION NOT STARTED
Project: APSSI BolaID
Scope: Local development only
Decision: User JWT is the trusted actor context for lifecycle commands.

## 1. Purpose

Define a single trusted database command boundary for role-assignment
lifecycle operations. The design must prevent clients and general-purpose
application roles from directly mutating governed lifecycle tables.

This document records an architecture decision. It does not authorize
migration generation or execution.

## 2. Approved decisions

1. Lifecycle commands are invoked using the authenticated user's JWT.
2. PostgreSQL obtains the actor identity from auth.uid().
3. The client must not supply actor_id, role, permission, or organization
   scope as authoritative input.
4. Authorization and scope checks are performed inside the trusted
   database command boundary.
5. Projection changes and their corresponding immutable lifecycle event
   are committed in one transaction.
6. A failure in any required step must roll back the entire transaction.
7. Direct DML by anon, authenticated, and service_role is denied on
   governed lifecycle tables.
8. A dedicated NOLOGIN function-owner role is used for trusted commands.
9. The function owner must not have BYPASSRLS or unnecessary privileges.
10. SECURITY DEFINER is an exception requiring explicit review, not a
    general-purpose application pattern.

## 3. Trust boundary

The expected invocation path is:

User session
  -> Supabase client with the user's JWT
  -> Backend/API validation where applicable
  -> PostgreSQL RPC command
  -> Trusted lifecycle function
  -> Authorization and scope validation
  -> Projection mutation and immutable event insertion
  -> Transaction commit

The database function must independently enforce all security-critical
rules. Backend validation is supplementary and must not be the only
authorization control.

The actor is derived from auth.uid() in the authenticated request context.
A missing actor identity must cause the command to fail closed.

No command may trust caller-supplied actor identity, role, permission,
organization scope, or approval authority.

## 4. Function security requirements

Any SECURITY DEFINER function must satisfy all of the following:

- Owned by a dedicated NOLOGIN role.
- Owner has no BYPASSRLS.
- Fixed safe search_path, preferably pg_catalog.
- All non-system relations and functions are schema-qualified.
- EXECUTE revoked from PUBLIC.
- EXECUTE granted only to explicitly approved invoking roles.
- No dynamic SQL unless separately justified and safely parameterized.
- No caller-controlled authority or identity parameters.
- No generic status setter or unrestricted lifecycle mutation function.
- Authorization and target-scope checks occur within the command transaction.
- Function privileges are limited to the exact operations required.

The function owner and its effective privileges must be reviewed before
implementation. Do not assume SECURITY DEFINER alone provides safe
isolation.

## 5. Privilege topology

### anon
- No access to lifecycle command functions.
- No direct read or write access to protected lifecycle data.

### authenticated
- May receive explicitly approved read access through reviewed policies.
- No direct INSERT, UPDATE, DELETE, or TRUNCATE on governed lifecycle tables.
- May EXECUTE only specifically approved lifecycle command functions.
- Must not receive broad schema-level or function-level privileges.

### service_role
- Must not be the normal lifecycle command execution principal.
- Must not have direct DML privileges on governed lifecycle tables.
- Its BYPASSRLS attribute must be treated as a security boundary.
- Existing default privileges must be inspected and explicitly addressed
  for application-owned objects.
- Do not modify Supabase-managed storage privileges as part of this batch
  without a separate review.

### Dedicated lifecycle function owner
- NOLOGIN.
- No BYPASSRLS.
- Minimum required schema, table, sequence, and function privileges.
- No unrelated administrative or ownership privileges.
- Access limited to the approved command boundary.

The effective privileges must be verified, not inferred from role names.

## 6. Lifecycle command transaction

Each approved command must follow this logical sequence:

1. Begin transaction.
2. Obtain actor identity from auth.uid().
3. Reject missing or invalid actor identity.
4. Lock the target request or assignment as required.
5. Re-check actor authority and organization scope.
6. Validate the requested transition against the transition matrix.
7. Validate reason, evidence, and idempotency requirements.
8. Apply the permitted projection mutation.
9. Allocate a monotonic event sequence using the dedicated counter row.
10. Insert the corresponding immutable lifecycle event.
11. Commit.

Any failure must abort the transaction. Projection mutation without its
required audit event is not an acceptable outcome.

Request lifecycle audit must remain separate from assignment lifecycle
events. Do not force request events into the assignment event table.

## 7. Lifecycle invariants

- A pending request grants no access.
- One request may create at most one assignment.
- Approval and assignment creation are atomic and idempotent.
- Rejection and cancellation affect the request, not an assignment.
- Revoked and expired assignments are terminal.
- Re-granting access requires a new assignment.
- Self-approval and self-elevation are prohibited.
- Every grant, suspend, revoke, and permitted reactivation is recorded.
- Lifecycle events are append-only.
- Corrections are represented by new events, not by rewriting history.
- Event sequence is monotonic per assignment.
- Historical role-event import is disabled in MVP.
- Ordinary lifecycle writers must reject legacy-import markers and
  legacy-import batch identifiers.

## 8. Command boundary

The following command names are illustrative and are not yet finalized:

- request_role_assignment
- approve_role_assignment_request
- reject_role_assignment_request
- suspend_role_assignment
- reactivate_role_assignment
- revoke_role_assignment

Each command requires a separate authorization contract, input contract,
transition contract, idempotency behavior, and test set.

No generic function may accept an arbitrary target status and apply it
without enforcing the relevant transition and authority rules.

## 9. Required validation tests

Before acceptance, disposable local validation must demonstrate:

1. auth.uid() resolves to the authenticated JWT subject.
2. Missing actor identity is rejected.
3. Caller-supplied actor identity cannot override auth.uid().
4. Unauthorized actors cannot execute protected transitions.
5. Cross-organization scope violations are rejected.
6. authenticated cannot directly mutate governed tables.
7. service_role cannot directly mutate governed tables.
8. Only explicitly granted roles can execute approved commands.
9. Projection and audit event commit together.
10. Failure during event insertion rolls back projection mutation.
11. Concurrent duplicate approval cannot create duplicate assignments.
12. Idempotent retries do not create duplicate lifecycle effects.
13. Event UPDATE, DELETE, and TRUNCATE are rejected.
14. Event sequencing remains correct under concurrent commands.
15. Function ownership, ACLs, search_path, and effective privileges
    match the approved design.

All tests must run against the disposable local Supabase environment.
No hosted or production Supabase project may be linked or modified.

## 10. Open governance dependencies

The technical implementation must not invent unresolved governance policy.

The following decisions still require formal confirmation or evidence:

- Organization Admin internal-role allowlist.
- Provincial and branch verification authority boundaries.
- Provincial visibility into branch and member data.
- Suspend and reactivate authority.
- Session freshness requirements for sensitive commands.
- Guardian-link review authority.
- Critical-role dual approval requirement.
- Official APSSI organization and mandate evidence.

Official organization records, role holders, SK numbers, and dates must
not be seeded without verified official evidence.

## 11. Batch 02 implementation gates

Do not generate or execute the Batch 02 migration until:

- SR27-01 has an executable trusted-writer design and implementation plan.
- SR27-02 historical import is disabled in the MVP writer contract.
- SR27-03 actor_service validation is strengthened and testable.
- SR27-04 stale comments are corrected.
- Batch 01 default-privilege risk is reviewed for application-owned objects.
- service_role and grantor-specific default ACLs are explicitly inspected.
- The complete privilege topology has a reviewed implementation plan.
- The migration and test plan passes static review.

## 12. Scope and safety

This is a local-first design for APSSI BolaID.
Do not use supabase link.
Do not connect to, migrate, or modify any hosted or production project.
Do not invent credentials, project IDs, official organization data,
or governance approvals.

Implementation status remains NOT STARTED until supported by actual
local execution evidence and test results.
