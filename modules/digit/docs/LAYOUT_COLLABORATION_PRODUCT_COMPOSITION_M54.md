# Layout collaboration product composition boundary (M54)

**Status:** architecture correction and product-composition decision. No database adapter or application-specific host is introduced.  
**Supersedes:** the application-host framing in M53 where it conflicts with this document.  
**Audited base:** `a481362ec43d677c93e2696e33e4d4a76acde522`.

## 1. Correction to M53

The former standalone Kaysir application is historical, not the target host for new Alhambra work. Its former capabilities have been extracted and reorganized into Alhambra's capability/module families (including the Finance family) so a product can select and compose only the capabilities it needs.

The M53 audit remains useful for its source-level findings about Restaurant spatial models, codecs, in-memory commands and the absence of a verified durable spatial publication path in the inspected Restaurant sources. Its framing of a single legacy Kaysir application as the candidate composition root is withdrawn. Do not revive Kaysir or create a Kaysir-specific adapter.

The correct architectural question is not "which old application owns the layout?" It is "which product composition selects the Restaurant spatial capability, the Digit editor/collaboration contracts, and an appropriate persistence/transport adapter?"

## 2. Product composition is the host boundary

Alhambra supports products assembled from independently owned capabilities. The composition root belongs to each tailored product/runtime, not to a universal app and not to an organizational folder such as `modules/finance/`.

The Finance family guide is a useful precedent: a family groups capabilities, shared primitives, adapters and migration sources; it is not itself a runtime, plugin or deployable application. The same distinction applies to F&B and other vertical families.

For a Restaurant floor-plan collaboration product, the dependency shape is:

```text
Tailored product composition root
  ├── selected identity / tenant / authorization capabilities
  ├── selected Restaurant spatial capability
  │     └── venue, floor, area, table and placement semantics
  ├── Digit layout editor + layout_core
  ├── layout_collaboration (transport-neutral ports/session)
  ├── selected persistence / transport adapter(s)
  └── selected UI shell / plugin contributions
```

This is a conceptual composition map, not a mandate to create one package per box. Keep the Restaurant domain independent from Digit presentation and from any storage or transport SDK.

## 3. Keep four ownership boundaries distinct

| Boundary | Canonical owner | Must not absorb |
|---|---|---|
| Restaurant spatial semantics | `modules/fnb/ky_restaurant` | Database, broker, product routing, generic editor mechanics |
| Generic layout document/editor/collaboration contracts | `modules/digit/layout_core`, `layout_editor_core`, `layout_collaboration` | Restaurant-specific venue policy or concrete product identity |
| Durable persistence and transport | An explicitly selected adapter package or product service | Restaurant business rules, UI shell, identity authority |
| Product composition and trust | Each tailored product/runtime | A second plugin manager, hidden global tenant, guessed persistence |

The canonical spatial-domain owner identified by M53 remains `modules/fnb/ky_restaurant`. It is a capability owner, not automatically the product composition root.

## 4. Select an adapter profile; do not invent a universal host

Different products can select different persistence profiles while using the same domain and collaboration contracts.

| Product profile | Appropriate adapter shape | Guarantee boundary |
|---|---|---|
| Local/offline single-user editor | Local document/asset repository; SQLite or file adapter where suitable | Local durability only; no cross-device collaboration or authoritative multi-user fencing |
| Hosted multi-user product | Authenticated API/stream gateway backed by a server-owned transactional repository and outbox | Server is authoritative for tenant scope, lease fencing, revision, idempotency, sequence and publication |
| Hybrid offline-first product | Local draft/cache plus remote authoritative gateway and explicit sync/conflict workflow | Local drafts are provisional; remote commit receipt is authoritative |
| Embedded module inside an existing product | Inject the product's existing repository, identity context and transport through stable ports | Guarantees are exactly those of the injected implementation; package presence is not proof |

A local SQLite adapter must not be presented as a multi-user server merely because it implements a transaction interface. A remote gateway must not accept tenant, actor or permission claims from an untrusted document payload. The trusted composition/authentication boundary supplies these values.

## 5. Identity and authorization are injected capabilities

The selected product composition supplies the authenticated principal and trusted tenant/workspace context. The selected identity/authorization implementation resolves membership and permission for the target venue/document.

The collaboration adapter must:

1. Derive or verify actor and tenant scope from the authenticated host context, never trust caller-supplied document fields as authority.
2. Authorize the operation and resource before exposing idempotent prior results or replay data.
3. Bind durable leases, fencing tokens, idempotency identity, asset references, event cursors and outbox records to the authorized tenant and document.
4. Re-authorize every read, replay, lease operation and publication at the authoritative boundary.
5. Fail closed when scope or permission is missing.

Do not make `alhambra_identity` or `alhambra_numou` mandatory dependencies of the pure Restaurant domain or the transport-neutral Digit contracts. A product may select one, another trusted identity provider, or an adapter that maps its existing identity model to the collaboration port.

## 6. Reuse Alhambra's existing composition mechanisms

- Use the existing Alhambra plugin API/runtime for optional UI and capability contributions when a feature is genuinely a plugin.
- Construct trusted adapter implementations at the product composition root and inject them through typed ports/services.
- Do not add a second module manager, package manifest, plugin registry or universal `ApplicationHost` abstraction.
- Do not make every domain capability implement `AlhambraPlugin`; a Dart package/capability can be directly composed without becoming a UI plugin.
- Keep optional database/provider SDK dependencies in adapter packages, not in `layout_core`, Restaurant domain packages or `layout_collaboration`.

The existing Plugin Host Starter demonstrates host-owned construction of trusted plugins and host-injected services. Its in-memory/example stores are examples, not production durability guarantees.

## 7. What is still missing before a production collaboration adapter

The current repository establishes reusable contracts and conformance suites, but it does not yet identify a selected product profile and a real authoritative persistence implementation for Restaurant spatial publication.

Before implementing an adapter, the product owner must select:

- The first consuming product/runtime (not the old Kaysir app).
- Local-only, hosted multi-user, or hybrid collaboration profile.
- The selected identity and tenant/workspace context provider.
- The authoritative database/service and its transaction/concurrency model.
- The asset binary/metadata store and retention policy.
- The durable event/outbox and replay retention owner.
- Offline draft, synchronization and conflict UX requirements.

If these are not selected, continue improving product-neutral contracts and conformance fixtures; do not guess a database, add an unconsumed adapter package, or label a fake as production-ready.

## 8. Production adapter acceptance gate

For a hosted authoritative adapter, bind the existing M47/M48 gateway, M49 lease and M50/M51 fenced-publication conformance fixtures to the real persistence path. Add independent-connection concurrency, rollback at each write stage, tenant isolation, authorization-before-replay, process restart/retry, outbox crash recovery and replay/live handoff tests.

The authoritative commit boundary must atomically or equivalently recoverably enforce:

- authenticated tenant/document/actor scope and permission;
- full-command idempotency identity;
- active lease and fencing token;
- expected asset/revision;
- immutable next asset version and digest;
- revision advance and per-document event sequence;
- durable idempotency result and outbox record.

For local-only profiles, document the narrower guarantees and do not expose multi-user collaboration claims.

## Outcome

M54 corrects the architectural frame: Alhambra is the reusable capability platform; tailored product composition is the host. Restaurant spatial rules remain reusable, Digit remains a neutral editor/collaboration capability, and storage/transport are selected adapters. The next implementation must be driven by the first actual product profile, not by the retired standalone Kaysir application.
