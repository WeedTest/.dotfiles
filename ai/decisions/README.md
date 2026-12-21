# Decisions

Conventions reused from one project to the next, written once, taken or skipped per project
by the `scaffold` skill (`../skills/scaffold/`). A project never links here: init copies the
chosen decisions into the project's `docs/decisions/`, so the project reads on its own.

## Layout

```
decisions/
├── README.md                 # this file: rules, format, register
└── systems/
    ├── <system>/<ID>-<slug>.md               # holds for any language or framework
    ├── <language>/<ID>-<slug>.md             # holds for that language, any framework
    └── <language>/<framework>/<ID>-<slug>.md # holds only with that framework
```

A decision that names a framework's files, classes or config lives in that framework's
folder under its language; one that holds on any stack lives in a system folder. The
`system` field is the folder path (`money`, `php`, `php/laravel`).

There are no preset stacks. `scaffold` asks which languages and frameworks a project uses,
then offers every generic decision plus those of the chosen folders. A top-level folder
counts as a language once it holds a framework folder; until then its decisions would be
offered to every project.

Systems and frameworks (closed list; adding one is a decision in `agents/`):

| System | Prefix | Covers |
|---|---|---|
| agents | `AGT` | How agents and people record knowledge, work and decisions |
| language | `LNG` | Human language, naming and casing |
| stack | `STK` | Package manager, frameworks, repo shape |
| database | `DB` | Ids, columns, timestamps, once-only claims |
| money | `MNY` | Storage, sign, display |
| payments | `PAY` | Gateways, webhooks, reconciliation, attempts |
| commerce | `COM` | Orders, checkout, cart, stock, coupons, delivery, returns, invoices, reports |
| marketing | `MKT` | Newsletter, campaigns, consent |
| ops | `OPS` | Production processes, health, backups, logs |
| security | `SEC` | Standing rules every surface follows |
| support | `SUP` | Post-sale customer support |
| testing | `TST` | Runners and layers |
| php/laravel | `LRV` | Laravel layout, routing, roles, auth (also holds STK-003 and AUTH-001, moved with their ids) |
| php | `PHP` | PHP code shape that holds on any framework |
| php/pest | `PST` | Pest test layout |
| ts/nuxt | `NXT` | Nuxt rendering and plugins |
| ts/solid | `SLD` | Solid state and code shape (AGT-006) |
| ts/solid-query | `TSQ` | TanStack Query on Solid (AGT-006) |
| ts/react | `RCT` | React state and code shape, on any React framework (AGT-006) |
| ts/react-query | `RQY` | TanStack Query on React (AGT-006) |
| rust | `RST` | Rust code shape that holds on any framework (AGT-005) |
| rust/axum | `AXM` | axum HTTP layer (AGT-005) |
| rust/sqlx | `SQX` | sqlx queries and database tests (AGT-005) |
| rust/sea-query | `SQY` | Schema written with sea-query (AGT-005) |

## Rules

1. **One statement per file.** A decision is taken or skipped whole. A variant (pnpm or bun)
   is two decisions that list each other in `conflicts`.
2. **Never edited once locked.** A change is a new decision with `supersedes = "<ID>"`; the old
   one gets `status = "superseded by <ID>"` (the only edit allowed). Fixing a typo is fine.
3. **Ids never change or get reused.** `<PREFIX>-NNN`, numbered per system. A decision moved to another folder keeps its id.
4. **Abstract, never tied to a project.** A decision states a convention in its own words:
   no project name, no local id, no `path:line` into a project. Where an idea was first met
   is history, and stays out of the base.
5. **Only reusable conventions.** A choice that belongs to one product (a page, a business
   rule) stays in that product. A convention lands here when the user says so.
6. **A decision owns its content, not its audience.** It never names the projects or stacks
   that take it; its folder alone says which language or framework it belongs to.
7. **A decision never pairs frameworks or languages.** It holds for one system, language or
   framework on its own. Which ones a project combines is chosen when its stack is chosen
   (`scaffold`, §2), never written as a decision.

## Decision file

```markdown
+++
id = "MNY-001"
title = "Money is an unsigned integer in the currency's smallest unit"
system = "money"
status = "locked"         # proposed | locked | superseded by <ID> | retired
date = 2026-09-27
conflicts = []            # ids that cannot be taken together with this one
requires = []             # ids that must be taken too
# supersedes = "<ID>"     # only when it replaces a decision
+++

## Decision
## Why
## Consequences
```

## Register

| Id | Decision | System | Status |
|---|---|---|---|
| [AGT-001](systems/agents/AGT-001-one-owner-per-fact.md) | One owner per fact; AGENTS.md is a map | agents | locked |
| [AGT-002](systems/agents/AGT-002-decisions-are-superseded.md) | A decision is never edited, only superseded | agents | locked |
| [AGT-003](systems/agents/AGT-003-work-as-files.md) | Work is tracked as files in tasks/, problems in findings/ | agents | locked |
| [AGT-004](systems/agents/AGT-004-blocking-phase-gates.md) | Each phase ends with a blocking gate | agents | locked |
| [AGT-005](systems/agents/AGT-005-rust-systems.md) | Rust gets a language folder and three framework folders | agents | locked |
| [AGT-006](systems/agents/AGT-006-typescript-framework-systems.md) | TypeScript gains Solid and React folders, each with its query folder | agents | proposed |
| [AGT-007](systems/agents/AGT-007-port-through-a-legacy-copy.md) | A port runs beside a frozen legacy copy, slice by slice, then switches at once | agents | locked |
| [AGT-008](systems/agents/AGT-008-todo-is-the-intake-register.md) | `todo.md` is the intake register; a task ticks its line when it completes | agents | locked |
| [LNG-001](systems/language/LNG-001-english-code-french-customer.md) | English everywhere except text the customer reads, in French | language | superseded by LNG-007 |
| [LNG-002](systems/language/LNG-002-snake-case-data-keys.md) | Data keys are snake_case end to end | language | locked |
| [LNG-003](systems/language/LNG-003-ship-existing-languages.md) | Ship only the languages the content exists in | language | locked |
| [LNG-004](systems/language/LNG-004-one-word-type-names.md) | Models and enums are named in one word | language | locked |
| [LNG-005](systems/language/LNG-005-constant-case-docs.md) | Files in docs/ are named in CONSTANT_CASE | language | superseded by LNG-006 |
| [LNG-006](systems/language/LNG-006-docs-index-entry-points.md) | Files in docs/ are CONSTANT_CASE; each folder's entry point is index.md | language | locked |
| [LNG-007](systems/language/LNG-007-product-docs-in-customer-language.md) | English everywhere except customer text and product docs, in the customer's language | language | locked |
| [LNG-008](systems/language/LNG-008-one-name-end-to-end.md) | One name end to end: the wire field takes the column name | language | locked |
| [STK-001](systems/stack/STK-001-pnpm.md) | pnpm is the package manager | stack | locked |
| [STK-002](systems/stack/STK-002-bun.md) | Bun is the package manager and script runner | stack | locked |
| [STK-004](systems/stack/STK-004-vertical-feature-slices.md) | Code is organised as vertical feature slices | stack | proposed |
| [STK-005](systems/stack/STK-005-separate-app-styling.md) | Storefront and admin styling never mix | stack | locked |
| [STK-006](systems/stack/STK-006-independent-modules.md) | Modules never compose each other's pages | stack | locked |
| [STK-007](systems/stack/STK-007-bin-by-slice.md) | Scripts live in `bin/<slice>/<word>.sh` | stack | superseded by STK-011 |
| [STK-008](systems/stack/STK-008-rust-cli-tools-first.md) | Shell work uses the Rust CLI alternatives first | stack | locked |
| [STK-009](systems/stack/STK-009-protobuf-api-contract.md) | The API contract is `.proto`; the client picks JSON or binary by `Accept` | stack | locked |
| [STK-010](systems/stack/STK-010-files-under-150-lines.md) | File size and splitting follow the grain convention | stack | locked |
| [STK-011](systems/stack/STK-011-script-names.md) | A script is named `word.sh` or `context:name.sh`; a long script splits into a folder | stack | locked |
| [STK-012](systems/stack/STK-012-no-hyphen-in-routes.md) | Routes carry no hyphen: one word per segment | stack | locked |
| [SEC-001](systems/security/SEC-001-standing-security-rules.md) | Standing security rules | security | locked |
| [SEC-002](systems/security/SEC-002-permission-on-the-route.md) | A permission is declared on the route and checked before the handler runs | security | locked |
| [AUTH-001](systems/php/laravel/AUTH-001-sanctum-spa-cookie.md) | Sanctum SPA cookie, not API tokens | php/laravel | superseded by LRV-008 |
| [LRV-001](systems/php/laravel/LRV-001-layer-scoped-slices.md) | Slicing is scoped to the layer | php/laravel | locked |
| [LRV-002](systems/php/laravel/LRV-002-route-leaves.md) | Route leaves per module; middleware only in the index | php/laravel | locked |
| [LRV-003](systems/php/laravel/LRV-003-nested-model-names.md) | Aggregate children are nested under their owner | php/laravel | locked |
| [LRV-004](systems/php/laravel/LRV-004-installer-migration-names.md) | Framework migrations keep their installer filenames | php/laravel | locked |
| [LRV-005](systems/php/laravel/LRV-005-laravel-roles.md) | Form Requests validate, Policies authorize, Resources serialize | php/laravel | locked |
| [LRV-006](systems/php/laravel/LRV-006-one-admin-authority.md) | One authority says who is an admin | php/laravel | locked |
| [LRV-007](systems/php/laravel/LRV-007-token-table-kept.md) | The personal access token table is kept for future clients | php/laravel | locked |
| [LRV-008](systems/php/laravel/LRV-008-sanctum-spa-cookie.md) | Sanctum SPA cookie, not API tokens | php/laravel | locked |
| [STK-003](systems/php/laravel/STK-003-api-and-web-apps.md) | Two applications: Laravel api/, Nuxt web/ | php/laravel | retired |
| [PHP-001](systems/php/PHP-001-fully-qualified-traits.md) | A trait is used by its fully qualified name | php | locked |
| [PHP-002](systems/php/PHP-002-fully-qualified-class-lists.md) | Classes listed as data are written fully qualified | php | locked |
| [PHP-003](systems/php/PHP-003-vendor-patches-with-tests.md) | A vendor patch ships with its tests | php | locked |
| [PHP-004](systems/php/PHP-004-named-arguments.md) | Arguments are always passed by name | php | locked |
| [PST-001](systems/php/pest/PST-001-pest-lowercase-layout.md) | Pest tests in tests/feature and tests/unit, named *.test.php | php/pest | locked |
| [PST-002](systems/php/pest/PST-002-every-test-is-pest.md) | Every test is written in Pest; no PHPUnit test class is left | php/pest | locked |
| [NXT-001](systems/ts/nuxt/NXT-001-ssr.md) | Nuxt renders on the server (SSR) | ts/nuxt | locked |
| [NXT-002](systems/ts/nuxt/NXT-002-spa.md) | Nuxt renders in the browser only (SPA) | ts/nuxt | locked |
| [SLD-001](systems/ts/solid/SLD-001-state-bind.md) | Solid state is read and written through `State.bind` | ts/solid | locked |
| [SLD-002](systems/ts/solid/SLD-002-routes-as-data.md) | A slice declares its routes as data; the shell collects them | ts/solid | locked |
| [TSQ-001](systems/ts/solid-query/TSQ-001-query-and-mutation-state.md) | A query and a mutation are read through the same `State` shape | ts/solid-query | proposed |
| [RCT-001](systems/ts/react/RCT-001-state-bind.md) | React state is read and written through `State.bind` | ts/react | locked |
| [RQY-001](systems/ts/react-query/RQY-001-query-and-mutation-state.md) | A query and a mutation are read through the same `State` shape | ts/react-query | proposed |
| [RST-001](systems/rust/RST-001-crate-per-slice.md) | A workspace with one crate per feature slice | rust | locked |
| [RST-002](systems/rust/RST-002-kebab-case-crates.md) | Crate packages and folders are kebab-case | rust | locked |
| [RST-003](systems/rust/RST-003-no-mod-rs.md) | A module is `name.rs` beside `name/`, never `mod.rs` | rust | locked |
| [RST-004](systems/rust/RST-004-pinned-toolchain.md) | The toolchain is pinned in `rust-toolchain.toml` | rust | locked |
| [RST-005](systems/rust/RST-005-strict-lints.md) | Strict workspace lints, warnings fail | rust | locked |
| [RST-006](systems/rust/RST-006-naming.md) | Names are one English word; a domain noun is a folder | rust | locked |
| [RST-007](systems/rust/RST-007-validated-newtypes.md) | Domain values are validated newtypes | rust | locked |
| [RST-008](systems/rust/RST-008-no-global-state.md) | No global state, minimal `pub`, traits only when shared | rust | locked |
| [RST-009](systems/rust/RST-009-locked-dependencies.md) | `Cargo.lock` is committed and `cargo deny` runs | rust | locked |
| [RST-010](systems/rust/RST-010-generated-code-crate.md) | Generated code lives in its own crate | rust | locked |
| [RST-011](systems/rust/RST-011-test-tooling.md) | Tests run with nextest, properties with proptest | rust | locked |
| [RST-012](systems/rust/RST-012-build-settings.md) | Builds stay fast through the slice loop and two profile settings | rust | locked |
| [RST-013](systems/rust/RST-013-tests-mirror-src.md) | Tests live in `tests/`, mirroring `src/`, as children of the module they test | rust | locked |
| [RST-014](systems/rust/RST-014-files-split-by-role.md) | A file stays under 150 lines and splits by role | rust | superseded by STK-010 |
| [RST-015](systems/rust/RST-015-behaviour-on-the-noun.md) | Behaviour belongs to the noun it acts on | rust | locked |
| [RST-016](systems/rust/RST-016-functions-live-on-a-type.md) | Every function lives on a type; a namespace is a zero-sized struct | rust | locked |
| [AXM-001](systems/rust/axum/AXM-001-axum-http.md) | axum serves HTTP, with thin routes | rust/axum | locked |
| [SQX-001](systems/rust/sqlx/SQX-001-checked-sql.md) | SQL is written raw and checked at compile time | rust/sqlx | locked |
| [SQX-002](systems/rust/sqlx/SQX-002-sqlx-test.md) | Database tests use `#[sqlx::test]` | rust/sqlx | locked |
| [SQY-001](systems/rust/sea-query/SQY-001-schema-writes-sql.md) | The schema is written in Rust and emitted as committed SQL | rust/sea-query | locked |
