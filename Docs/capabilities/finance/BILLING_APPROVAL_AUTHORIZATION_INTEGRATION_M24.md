# Billing M24 — host authorization integration

## Scope

M24 bridges the M21 approval command authorizer to a host-owned policy
evaluator and immutable authorization-evidence store. It keeps identity,
role models, organizational policy and audit infrastructure outside the
Billing domain.

## Authorization flow

1. The host supplies a trusted `BillingScope`; actor identity is never
   accepted from draft payloads or request metadata.
2. `BillingPolicyDraftApprovalAuthorizer` loads the original submitter from
   persisted history using tenant, legal entity, draft ID and exact revision.
3. It creates a policy context containing the action (submit, decide or
   withdraw), actor, request and original submitter.
4. The host `BillingDraftApprovalPolicyEvaluator` evaluates membership,
   permissions, delegation, separation of duties and organization-specific
   controls. It returns a policy code/version, stable evidence ID, evaluation
   timestamp and grant/denial result.
5. The authorizer appends immutable evidence through
   `BillingDraftApprovalAuthorizationAuditStore`.
6. A denial throws `BillingDraftApprovalAuthorizationDenied`; an audit-store
   failure also fails closed and prevents the approval transition.

Both grants and denials are audited. The approval request's stable event ID
correlates the policy evidence with the subsequent transition event. Audit
stores must make identical evidence-ID retries idempotent and reject reuse
with changed content.

## Separation of duties

Billing supplies the original submitter identity as trusted persisted context,
but does not hard-code an organizational rule that the submitter and approver
must differ in every deployment. The host policy evaluator owns that decision,
including delegated approvals, multi-stage approval, threshold rules and
policy exceptions. It must not trust a caller-supplied submitter identity.

## Transaction and reliability boundary

The application authorizer records evidence before the transition store is
called. This is fail-closed but does not create a distributed atomic
transaction between an external policy/audit service and the Billing
database. Hosts requiring atomic coupling must implement an outbox-backed or
otherwise transactionally coordinated audit adapter. They must also define
retention, tamper protection, access control and operational alerting for
authorization evidence.

The policy evaluator must be deterministic for a given trusted context and
policy version, or document its external inputs. The audit store must retain
the evaluated policy version and decision as immutable evidence.

## Explicit non-goals

M24 does not introduce a user directory, role database, identity provider,
workflow engine, delegation model, policy language, UI, notification system
or concrete enterprise audit backend. It does not change the M22 SQLite
approval schema or persist authorization evidence in the Billing database.
Invoice issuance and AR/GL posting remain separate lifecycle steps.

## Validation coverage

- Trusted original submitter context is loaded for the exact draft revision.
- Policy grant is recorded with tenant, legal entity, actor, action, policy
  version and transition event correlation.
- Policy denial is recorded before a typed denial is raised.
- Audit persistence failure blocks the transition path.
- Policy/evidence identifiers are validated as non-empty.
