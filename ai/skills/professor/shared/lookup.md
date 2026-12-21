# Lookup: where the rules come from

Paths below are relative to the plugin root (the folder holding `shared/`).

## Order

1. **Project decisions.** When the project has `docs/decisions/`, read its `README.md`, then
   every decision that touches the code in scope. These win: the project chose them.
2. **Bundled decisions.** Otherwise read `shared/decisions/README.md`. It lists a small,
   chosen set: naming, structure, security, PHP and Laravel. Take the ones that touch the
   code in scope; a `php/laravel` decision applies only to a Laravel project.
   A bundled decision is advice, not a project rule: write « décision partagée » and say the
   project has not adopted it yet. A `proposed` decision is a NOTE, never a finding.
   An id named inside a decision but absent from the bundle is context only: do not cite it.
3. **Grain convention.** STK-010 points at `shared/convention.md` §3 (file size, split by
   role, `index` ruling). Read only the sections a decision names.
4. **Framework and language conventions, for the exact version.** Detect the version (below).
   Use the official docs and the idioms of that version. Never flag code as wrong because a
   newer version does it differently. When a newer version helps, add it as a NOTE.

When a project decision and a framework convention disagree, the decision wins. Say so in
the finding.

## Detect the stack and versions

Read only what exists:

| File | Gives |
|---|---|
| `composer.json`, `composer.lock` | PHP version, Laravel, Pest… |
| `package.json`, lock files | Node, TypeScript, React, Solid, Nuxt, Vue… |
| `Cargo.toml`, `Cargo.lock`, `rust-toolchain.toml` | Rust edition and toolchain, axum, sqlx… |
| `pyproject.toml`, `requirements*.txt` | Python and its frameworks |
| `go.mod` | Go version and modules |
| `.tool-versions`, `.nvmrc`, `flake.nix` | pinned runtimes |

Take the version from the lock file first, the manifest second. When nothing pins a version,
write « version non détectée » and judge against the current stable release.

## Cite a rule

Every claim names its source, in one of these forms:

- `LRV-005` — decision id (project or bundled).
- `grain §3.1` — the bundled convention.
- `Laravel 11 — Form Requests` — framework, version, doc topic. Add the doc URL when known.
