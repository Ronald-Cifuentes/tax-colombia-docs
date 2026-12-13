# MANDATORY SCREAMING ARCHITECTURE AND PRINCIPLE ENFORCEMENT

## Non-Negotiable Architectural Directive

The repository **MUST implement Screaming Architecture**.

The architecture, module graph, directory tree, package structure, source-set organization, public
APIs, naming, dependency direction, and tests **MUST reveal the business capabilities, use cases,
and domain of the product before revealing frameworks, libraries, storage engines, transport
mechanisms, UI technologies, or platform details**.

A developer inspecting only the highest meaningful levels of the repository **MUST be able to
understand what the system does without first understanding how it is implemented**.

Frameworks, databases, networking libraries, serialization mechanisms, dependency-injection
frameworks, UI toolkits, operating systems, and other technologies are implementation details. They
**MUST NOT define the primary architecture of the repository**.

Screaming Architecture does **not** override the principles in this document. It is the structural
mechanism through which those principles are made visible and enforceable.

All applicable principles in this document are mandatory architectural constraints unless a
principle explicitly states that its applicability depends on context. Context-dependent principles
**MUST be evaluated**, not blindly applied or silently ignored.

---

## 1. Architecture Must Scream Business Capabilities

Top-level architectural boundaries **MUST be named after stable business capabilities, domains,
subdomains, or product features whenever those concepts exist**.

Prefer structures conceptually equivalent to:

```text
features/
    authentication/
    messaging/
    profile/
    payments/
    settings/
```

or:

```text
authentication/
messaging/
profile/
payments/
settings/
```

over structures whose highest-level organization is primarily technological:

```text
controllers/
repositories/
services/
models/
views/
network/
database/
utils/
```

Technical classifications MAY exist **inside the capability that owns them** when they improve local
reasoning.

For example:

```text
features/
    messaging/
        domain/
        application/
        presentation/
        data/
```

is acceptable when those subdivisions are actually required.

The presence of `domain`, `application`, `data`, `presentation`, `repository`, `usecase`, `adapter`,
or similar layers **MUST NOT be mandatory merely because an architectural style contains those
names**.

A layer, abstraction, interface, module, adapter, repository, use case, service, or indirection
**MUST exist only when it protects a real responsibility, boundary, invariant, source of change,
replaceable dependency, platform difference, or other requirement established by this document**.

---

## 2. Capability Before Technology

When deciding where code belongs, classification priority MUST be:

```text
business capability / feature
        ↓
responsibility
        ↓
architectural boundary
        ↓
platform or infrastructure detail
```

and MUST NOT default to:

```text
framework
    ↓
technical layer
    ↓
class type
    ↓
business capability
```

A class related to authentication, for example, should normally be discoverable through the
authentication capability rather than through an unrelated global bucket such as:

```text
services/
managers/
helpers/
repositories/
```

The repository MUST NOT require a developer to search through technological categories to
reconstruct a business capability.

---

## 3. Vertical Feature Ownership

Each significant feature SHOULD own the code necessary to express that capability end-to-end,
subject to legitimate shared boundaries.

A feature may own, where required:

- business rules;
- use cases;
- state;
- validation;
- UI state and presentation logic;
- navigation contracts;
- persistence adapters;
- network adapters;
- serialization mappings;
- tests;
- platform adapters;
- feature-specific configuration.

Code MUST NOT be moved into a shared module merely because two files look similar.

Shared code requires **proven semantic commonality**, coherent ownership, and an architectural
reason for reuse.

Small duplication MAY be preferable to introducing false coupling.

---

## 4. KMP Source Sets Are Secondary Architectural Boundaries

Kotlin Multiplatform source sets MUST preserve Screaming Architecture rather than replacing it.

`commonMain`, `androidMain`, `iosMain`, `jvmMain`, `wasmMain`, and other source sets identify
**platform availability**, not the business architecture of the product.

Within those source sets, business capabilities SHOULD remain recognizable.

Conceptually:

```text
commonMain/
    authentication/
    messaging/
    profile/

androidMain/
    authentication/
    messaging/

iosMain/
    authentication/
    messaging/
```

is preferable to allowing platform-specific folders to dissolve feature ownership into unrelated
global technical buckets.

Common code owns common semantics and contracts.

Platform code owns platform-specific implementation details.

Platform-specific APIs MUST NOT leak into common domain policy.

Platform differences MUST be isolated behind the smallest useful boundary.

`expect/actual` MUST be used only for genuine platform differences and MUST NOT become a
general-purpose dependency-injection mechanism.

---

## 5. Dependency Direction Must Reinforce the Scream

Dependencies MUST point toward more stable policy and domain semantics.

Business rules MUST NOT depend on:

- UI frameworks;
- database implementations;
- HTTP clients;
- GraphQL clients;
- serialization libraries;
- operating-system APIs;
- dependency-injection frameworks;
- analytics SDKs;
- storage engines;
- platform-specific types.

Infrastructure and platform implementations MAY depend on contracts defined by more stable business
or application boundaries.

Dependency inversion MUST be introduced where it protects a meaningful boundary.

Dependency inversion MUST NOT be interpreted as a requirement to create an interface for every
class.

---

## 6. No Framework-Centric Architecture

The following are implementation choices and MUST NOT become the primary identity of the
architecture:

- Compose;
- SwiftUI;
- Android;
- iOS;
- Ktor;
- Room;
- SQLDelight;
- GraphQL;
- REST;
- dependency-injection frameworks;
- serialization frameworks;
- persistence engines;
- analytics SDKs;
- networking libraries.

Replacing one of these technologies SHOULD NOT require restructuring unrelated business
capabilities.

If changing a framework requires widespread changes to domain or feature policy, the affected
boundary MUST be reviewed for architectural leakage.

---

## 7. No Generic Dumping Grounds

Directories, packages, modules, or objects named generically as:

```text
utils
helpers
common
misc
manager
shared
base
core
services
```

MUST NOT become unrestricted dumping grounds.

Such a boundary MAY exist only when it represents a coherent, explicitly defined responsibility.

Every shared or cross-cutting module MUST have:

1. a clearly stated purpose;
2. explicit ownership;
3. a minimal public API;
4. explicit allowed dependents;
5. explicit dependency rules;
6. tests appropriate to its contract.

If its responsibility cannot be described without enumerating unrelated features, the boundary MUST
be decomposed.

---

## 8. Feature Isolation

A feature MUST NOT reach into another feature's internal implementation.

Cross-feature communication MUST occur through deliberate public contracts, shared domain concepts,
application-level orchestration, or another explicitly justified boundary.

Internal implementation types MUST remain internal where the language and build structure permit it.

Circular module dependencies are forbidden.

The module dependency graph MUST remain acyclic.

A local feature change SHOULD remain local. If a routine change to one feature repeatedly requires
modifications across unrelated features, the architecture MUST be treated as suspect and the
affected boundaries MUST be reviewed.

---

## 9. Public APIs Must Express Domain Meaning

Public contracts MUST use terminology belonging to the domain or capability they represent.

Names MUST describe business meaning rather than incidental implementation.

Prefer concepts such as:

```text
AuthenticateUser
Conversation
Message
Payment
Subscription
Profile
SendMessage
LoadConversation
```

over names whose primary meaning is technological or vague:

```text
DataManager
ApiHelper
CommonService
BaseRepository
GeneralController
Utils
Processor
Handler
```

unless the technological term genuinely represents the responsibility of that component.

---

## 10. Use Cases and Domain Rules Must Be Discoverable

Significant application behavior MUST have a clear architectural owner.

A developer MUST be able to locate the implementation of an important use case without tracing
arbitrary framework callbacks, UI components, database code, or network code.

Business invariants MUST reside in a boundary responsible for enforcing them.

UI code MUST NOT become the sole owner of business rules.

Network responses, database schemas, generated models, or framework types MUST NOT become the domain
model merely because they already contain similar fields.

---

## 11. Infrastructure Must Stay at the Edges

Network, persistence, filesystem, platform APIs, analytics, notifications, sensors, permissions, and
external providers are boundary concerns.

They MUST be adapted to the application's semantics rather than forcing the application's semantics
to mirror them.

External models MUST be translated when directly adopting them would contaminate internal contracts.

Vendor-specific types SHOULD remain at their integration boundary when replacement, portability,
testability, or semantic isolation matters.

---

## 12. Architecture Must Remain Visible in the Repository

The directory structure MUST mirror meaningful architectural boundaries.

The architecture MUST remain understandable without opening every source file.

Repository navigation SHOULD reveal:

1. what capabilities exist;
2. which capability owns a behavior;
3. what is shared;
4. what is platform-specific;
5. where external systems enter;
6. where state is owned;
7. where business rules live;
8. where tests protecting each capability live.

Generated code and build outputs MUST remain distinguishable from authored source code.

The repository root MUST provide clear entry points for understanding and building the system.

---

## 13. Principles Govern Structure; Patterns Do Not Dictate It

The principles in this document MUST guide architectural decisions.

Patterns are possible implementations of principles, not automatically mandatory structures.

The repository MUST NOT introduce:

- Clean Architecture layers;
- Hexagonal Architecture ports;
- Onion Architecture rings;
- repositories;
- use-case classes;
- factories;
- strategies;
- adapters;
- abstractions;
- event buses;
- CQRS;
- event sourcing;
- plugins;
- service locators;

solely because a named architecture or pattern recommends them.

Every additional structural mechanism MUST justify its complexity through an identified requirement,
responsibility, risk, variation, invariant, platform difference, testability need, or quality
attribute.

YAGNI, KISS, cohesion, coupling, information hiding, explicit dependencies, and locality of change
remain active constraints when applying any other principle.

---

## 14. Principle Conflicts Must Be Resolved Explicitly

The principles in this document can conflict.

No principle may be applied mechanically in isolation.

When two applicable principles produce materially different architectural choices, the decision MUST
identify:

1. the principles in conflict;
2. the relevant architectural drivers;
3. the alternatives considered;
4. the selected trade-off;
5. why the selected principle dominates in this context;
6. the consequences;
7. whether the decision is reversible.

Security, safety, legal, privacy, and correctness constraints MAY override convenience or simplicity
when the risk requires it.

---

## 15. Mandatory Principle Applicability Review

Every significant architectural change MUST evaluate the relevant principles contained in this
document.

The implementation MUST classify relevant principles as:

```text
APPLICABLE
NOT APPLICABLE
CONFLICTING
DEFERRED WITH JUSTIFICATION
```

`NOT APPLICABLE` is valid only when the principle genuinely does not govern the affected
architecture.

A principle MUST NOT be classified as `NOT APPLICABLE` merely because following it requires
additional work.

`DEFERRED WITH JUSTIFICATION` requires an explicit reason and, when appropriate, a review condition
or expiration criterion.

---

## 16. Architecture Enforcement Must Be Automated

Any architectural rule that can be checked mechanically SHOULD be automated.

The build or CI pipeline MUST reject violations of enforceable architectural invariants.

Automated checks SHOULD include, where technically possible:

- forbidden dependency directions;
- circular module dependencies;
- cross-feature internal imports;
- platform types leaking into common domain code;
- forbidden source-set dependencies;
- unauthorized dependencies between features;
- public/internal boundary violations;
- dependency version policy;
- forbidden generic dumping-ground modules;
- architecture naming conventions that encode actual boundaries;
- accidental exposure of implementation types;
- framework dependencies inside protected domain modules;
- generated-code separation;
- static-analysis violations;
- dependency and supply-chain policies;
- required tests;
- architecture fitness functions.

A principle that can be automatically verified but is repeatedly violated because no enforcement
exists SHOULD be considered an incomplete architectural implementation.

---

## 17. Mandatory Architecture Fitness Tests

The repository MUST maintain architectural fitness checks sufficient to detect structural erosion.

At minimum, the architecture validation suite MUST be capable of proving the project's chosen
invariants for:

### Dependency graph

```text
no cycles
no forbidden inward dependencies
no unauthorized feature-to-feature dependency
```

### KMP boundaries

```text
common code does not depend on platform-only APIs
platform implementations remain behind intended boundaries
source-set hierarchy is respected
```

### Feature boundaries

```text
internal feature implementation is not imported externally
shared modules contain only intentionally shared concepts
business capabilities remain structurally discoverable
```

### Domain independence

```text
protected domain policy does not depend on UI, DB, network,
serialization, platform, or framework implementation types
```

The exact implementation mechanism may vary, but the invariant MUST remain testable.

---

## 18. The Repository Tree Is an Architectural Test

For every significant architectural review, inspect the repository tree before reading
implementation details.

Ask:

> If framework, library, and platform names were hidden, could a competent engineer determine what
> product this repository implements and what its major capabilities are?

If the answer is no, Screaming Architecture is not sufficiently expressed.

Ask:

> Can a competent engineer locate a major use case primarily from the capability names in the
> repository?

If the answer is no, the architecture MUST be reviewed.

Ask:

> Does the highest-level organization describe the business, or mostly describe technical
> mechanisms?

If technical mechanisms dominate without architectural necessity, the structure MUST be reviewed.

---

## 19. Change Locality Is a Screaming Architecture Invariant

A change to a single business capability SHOULD primarily modify the boundary that owns that
capability.

Repeated shotgun changes across unrelated folders are architectural evidence.

If implementing one local feature routinely requires editing:

```text
global models
global repositories
global services
global controllers
global helpers
global mappers
global navigation
```

the architecture MUST be reviewed for horizontal technical partitioning or weak feature ownership.

---

## 20. Shared Code Must Earn Its Shared Status

A component MUST NOT move into shared code merely to reduce duplication.

Before extracting shared code, verify:

1. the concepts have the same semantics;
2. they change for the same reasons;
3. consumers actually need the shared contract;
4. the abstraction does not leak platform differences;
5. the shared dependency produces less coupling than duplication;
6. ownership remains clear.

Shared code that accumulates unrelated responsibilities MUST be split.

---

## 21. Platform Differences Must Remain Honest

Screaming Architecture MUST NOT be used to force artificial uniformity across platforms.

If Android, iOS, Desktop, Web, JVM, Native, or Wasm require materially different behavior, that
difference MAY remain platform-specific.

Common abstractions MUST represent genuinely common semantics.

Platform behavior MUST NOT be distorted merely to maximize percentage of shared code.

The objective is coherent architecture, not maximum code sharing.

---

## 22. Tests Must Follow Architectural Ownership

Common business logic MUST be tested at the common level.

Platform adapters MUST be tested on the platforms whose behavior they adapt.

Tests SHOULD be colocated or organized so that the capability and boundary they protect are obvious.

Tests MUST primarily protect observable behavior, contracts, invariants, dependency rules, and
architectural boundaries rather than incidental implementation structure.

---

## 23. Architectural Exceptions Require Evidence

An architectural rule MAY be violated only through an explicit exception when the violation is
justified by stronger constraints.

Every exception MUST record:

```text
scope
rule/principle being violated
reason
evidence
trade-off
risk
owner
review or removal condition
```

An undocumented exception is an architectural violation.

A temporary exception without a removal or review condition MUST NOT silently become permanent
architecture.

---

## 24. Architecture Changes Require Evidence Proportional to Cost

Large or difficult-to-reverse structural changes require stronger evidence than local reversible
changes.

Introducing a new:

- architectural layer;
- cross-feature abstraction;
- shared module;
- framework;
- persistence technology;
- architectural pattern;
- platform abstraction;
- global state mechanism;
- dependency direction;
- public contract;

MUST be justified by an identified problem or architectural driver.

Architecture MUST NOT expand merely because a pattern exists or because a technology makes the
expansion possible.

---

## 25. Definition of Done — Architecture

A change is NOT architecturally complete until all of the following are true:

- [ ] The owning business capability is clear.
- [ ] The code is located within the correct architectural boundary.
- [ ] The repository continues to scream the product domain and its capabilities.
- [ ] Relevant principles from this document have been evaluated.
- [ ] No applicable principle was silently ignored.
- [ ] No unnecessary abstraction, layer, module, or pattern was introduced.
- [ ] Dependency direction remains valid.
- [ ] Module dependencies remain acyclic.
- [ ] Feature internals remain encapsulated.
- [ ] Common code contains only common semantics.
- [ ] Platform-specific concerns remain at platform boundaries.
- [ ] Domain rules remain independent from infrastructure details.
- [ ] State ownership is explicit.
- [ ] Coroutine/resource ownership is explicit where relevant.
- [ ] Error and cancellation semantics remain valid.
- [ ] Security and privacy constraints are preserved.
- [ ] Tests exist at the appropriate architectural seams.
- [ ] Applicable architecture fitness checks pass.
- [ ] Performance-sensitive behavior is measured where relevant.
- [ ] Public contracts remain intentional and compatible where required.
- [ ] Any exception has documented scope, evidence, owner, and review condition.
- [ ] CI passes all architecture, static-analysis, testing, and dependency checks.

Failure of any mandatory item means the implementation is incomplete.

---

## 26. Final Architectural Acceptance Test

Before accepting any implementation, refactor, feature, or generated code, verify all four levels:

### Level 1 — Product Scream

The repository structure communicates the product's domain and major capabilities.

### Level 2 — Boundary Integrity

Capabilities, source sets, domain policy, platform adapters, UI, persistence, and external
dependencies respect their intended boundaries.

### Level 3 — Principle Compliance

All applicable principles in this document are satisfied or have an explicit justified exception.

### Level 4 — Automated Evidence

Tests, architecture fitness functions, static analysis, dependency checks, and CI provide evidence
that enforceable architectural rules remain true.

An implementation that passes functional tests but violates these architectural constraints MUST NOT
be considered complete.

An implementation that follows Screaming Architecture visually but violates the principles in this
document MUST NOT be considered architecturally correct.

An implementation that claims compliance without automated evidence for mechanically verifiable
rules MUST NOT be considered fully enforced.

The target state is:

> **The domain determines the structure, the principles constrain the design, platform and
> frameworks remain details, and automated checks prevent architectural erosion.**
