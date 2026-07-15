# Vendored dependency: axum-acl

This is an in-tree copy of `axum-acl`, the authorization middleware that gates
`/api/admin/**` (see `crates/tnv-server/src/acl.rs`). It was vendored to remove a
build-time dependency on an external GitHub repository for a crate that sits in
the trusted computing base, and to make the source auditable and builds
reproducible/offline.

## Provenance
- Upstream: https://github.com/greenpdx/axum-acl
- Pinned commit: `8d28ecaee9daa6b078017088f7190d113c6df7f4`
- Upstream version: `0.3.0`
- License: MIT OR Apache-2.0 (see LICENSE-MIT / LICENSE-APACHE)

## What was changed from upstream
- `src/` — **unchanged** (byte-for-byte copy of the pinned rev's library source).
- `Cargo.toml` — trimmed: removed the `[workspace]` table, `[[example]]`/`[[bin]]`
  targets, `[dev-dependencies]`, and the `ast-parser` feature plus its optional
  deps (`syn`, `quote`, `proc-macro2`). The compiled library references none of
  those (verified: no `syn::`/`quote::`/`proc_macro2`/`ast-parser` uses in `src/`).
- Dropped upstream `examples/`, `tools/`, `.github/`, `.git/`.

## Consumed as
A `path` dependency from `crates/tnv-server/Cargo.toml`; the workspace root
`Cargo.toml` `exclude`s this directory so it is built as an independent crate,
not a workspace member.

## Updating
To move to a newer upstream rev: replace `src/` from the new pinned commit,
re-verify no new required features/deps are needed, update the commit hash above,
and rebuild + run the admin-authorization tests.
