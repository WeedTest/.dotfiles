# Decisions

A chosen subset of a shared decision base, bundled with this plugin.
A decision is never edited; a change is a new decision that supersedes it.
Ids mentioned inside a decision but absent here are context only.

| Id | Decision | System | Status |
|---|---|---|---|
| [LNG-002](language/LNG-002-snake-case-data-keys.md) | Data keys are snake_case end to end | language | locked |
| [LNG-004](language/LNG-004-one-word-type-names.md) | Models and enums are named in one word | language | locked |
| [DB-005](database/DB-005-short-table-and-column-names.md) | Table and column names are the shortest clear noun | database | locked |
| [STK-004](stack/STK-004-vertical-feature-slices.md) | Code is organised as vertical feature slices | stack | proposed |
| [STK-006](stack/STK-006-independent-modules.md) | Modules never compose each other's pages | stack | locked |
| [STK-010](stack/STK-010-files-under-150-lines.md) | File size and splitting follow the grain convention | stack | locked |
| [SEC-001](security/SEC-001-standing-security-rules.md) | Standing security rules | security | locked |
| [SEC-002](security/SEC-002-permission-on-the-route.md) | A permission is declared on the route and checked before the handler runs | security | locked |
| [LRV-001](php/laravel/LRV-001-layer-scoped-slices.md) | Slicing is scoped to the layer | php/laravel | locked |
| [LRV-002](php/laravel/LRV-002-route-leaves.md) | Route leaves per module; middleware only in the index | php/laravel | locked |
| [LRV-003](php/laravel/LRV-003-nested-model-names.md) | Aggregate children are nested under their owner | php/laravel | locked |
| [LRV-005](php/laravel/LRV-005-laravel-roles.md) | Form Requests validate, Policies authorize, Resources serialize | php/laravel | locked |
| [LRV-006](php/laravel/LRV-006-one-admin-authority.md) | One authority says who is an admin | php/laravel | locked |
| [PHP-001](php/PHP-001-fully-qualified-traits.md) | A trait is used by its fully qualified name | php | locked |
| [PHP-002](php/PHP-002-fully-qualified-class-lists.md) | Classes listed as data are written fully qualified | php | locked |
| [PHP-004](php/PHP-004-named-arguments.md) | Arguments are always passed by name | php | locked |
