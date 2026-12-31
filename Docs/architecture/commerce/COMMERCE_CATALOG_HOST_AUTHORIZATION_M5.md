# Commerce Catalog host authorization and query integration audit — M5

Status: **production adapter remains blocked by missing trusted host/query composition; no unsafe adapter added**.

M5 inspects the actual Identity, Product and Sales Channel surfaces before attempting to connect the M4 Catalog page reader. The objective is to establish whether the repository already has enough public contracts to implement a production host adapter without inventing tenant semantics or bypassing authorization.

## Verified source findings

### Identity contracts

The public `packages/alhambra_identity` API currently provides:

- A sealed `Principal` hierarchy for user, agent, service and system actors.
- A `Session` that binds a principal to an expiry time and arbitrary attributes.
- `AuthorizationRequest` with a principal, permission, resource, optional `OrganizationId` and a generic context map.
- `AuthorizationService` for asynchronous authorization decisions.
- An optional host-provided `AuthorizationAuditSink`.

These are useful neutral identity and authorization primitives. However, the inspected public contracts do not define a typed tenant/workspace access context, a trusted channel-publication context, or a standard way to derive those values from an authenticated host session. An optional generic context map is not itself a validated tenant boundary.

The M5 audit searched the repository's indexed code for `TenantContext` and `WorkspaceContext` and found no matching declarations. This is a search result, not proof that no application-specific context exists anywhere in every legacy source tree.

### Product source

The current `modules/commerce/product/states/product_provider.dart`:

- is a Riverpod `StateNotifierProvider`;
- imports Kaysir-owned product state and static `RestClientService`;
- loads products through a global-looking `/products` call with no explicit trusted scope argument at the call site;
- exposes local stock mutation and discrepancy behavior.

The current `Product` model combines master fields with price, stock counts, cart quantity and presentation flags. It is not a clean Product master projection for Catalog.

### Sales Channel source

The inspected `modules/commerce/channel/models/sales_channel.dart` defines static channel presets by importing POS-specific channel and layout types. These presets describe channel traits and fulfillment capabilities; they are not a persisted publication registry or a channel-visibility authorization service.

## M5 decision

Do not implement a production `CommerceCatalogReader` adapter against the inspected legacy providers or static channel presets.

The M4 plugin port remains suitable: it accepts bounded search/category/cursor inputs and returns an immutable display projection. The missing work belongs in the host and owning application/service layers, not inside the presentation plugin.

A production host integration must supply all of the following from trusted server/session context:

1. A validated actor principal and authenticated session state.
2. A canonical tenant/organization and, where applicable, workspace scope. Do not infer tenant identity from a caller-supplied filter or arbitrary session attribute.
3. A channel publication/visibility policy that is evaluated before a product enters the result page.
4. A Product master query service that can apply bounded filters and deterministic ordering in its owning data layer.
5. Pricing and Supply Chain projections from their respective owners.
6. A cursor codec owned by the query service that binds the cursor to scope, channel, normalized query shape and ordering; it must integrity-protect tokens and enforce expiry.
7. Fail-closed authorization and durable audit behavior where required by host policy.

The host may use `AuthorizationService` as one input to the decision, but a generic allow/deny result alone does not prove row-level channel publication or tenant isolation. The query must enforce those predicates as part of the owning data access path.

## Required next implementation slice

Before a production adapter can be built, establish a host-owned query-service contract and its security tests. At minimum, tests must prove:

- a principal cannot read another tenant's products;
- workspace scope cannot be widened by changing request fields;
- unpublished or unauthorized channel listings never appear;
- cursors cannot be replayed across tenants, workspaces, channels or query shapes;
- expired and malformed cursors fail closed;
- ordering remains deterministic across page boundaries;
- partial failures do not leak partially authorized records;
- price and availability values originate from Pricing and Supply Chain projections.

Do not add these responsibilities to `CommerceCatalogReaderAdapter`; it validates the plugin boundary and is intentionally not a policy engine.

## Explicitly deferred

- No new Product package or duplicate Product domain model.
- No adapter over `productsProvider`, `ProductState` or static `RestClientService`.
- No new tenant/workspace type invented inside Commerce solely for this integration.
- No use of POS channel presets as publication authorization.
- No persistence schema, route, legacy provider or package ownership migration.

## M4 CI follow-up

The M4 merge commit's workflow results were inspected:

- Documentation Governance: passed.
- Commerce Catalog Plugin: failed at the Dart formatting check; analyzer and tests were skipped.
- Alhambra App Profile Bootstrap: failed at its changed-host Dart formatting check.
- Package Architecture Guardrails: failed at package inventory/boundary validation.

Therefore, M4's analyzer and test suites are not verified by that merge run. The formatting and architecture failures need a separate remediation pass; this audit does not represent them as passing or as caused by M5.

## Verification

This milestone is a source and contract audit. The inspected Identity, Product, Sales Channel and Catalog files are linked by path above. No Dart code was changed, and no Dart formatter, analyzer or Flutter test command was run for M5.
