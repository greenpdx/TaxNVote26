# Remediation plan — `axum-acl` supply-chain / authorization dependency

**Status:** proposed (not yet implemented)
**Owner:** _tbd_
**Severity of underlying issue:** Low (well-mitigated today) — this plan is hardening, not an incident fix.

## Context

`crates/tnv-server` depends on `axum-acl` as a **git dependency pinned to a
commit** on a personal GitHub account:

```toml
axum-acl = { git = "https://github.com/greenpdx/axum-acl", rev = "8d28ecaee9daa6b078017088f7190d113c6df7f4", version = "0.3.0" }
```

It provides the authorization layer that gates `/api/admin/**` (see
`src/acl.rs`). Because it sits in the trusted computing base (it decides
allow/deny for admin routes) and is fetched from an external, non-crates.io
source at build time, it carries three risks:

1. **Trust** — a bug (e.g. fail-open on an unmatched rule) could expose admin routes.
2. **Supply chain** — a personal repo can be force-pushed or deleted; a git dep is not crates.io-audited and not covered by `cargo audit`.
3. **Availability / reproducibility** — the build needs GitHub reachable and the repo present. (This already bit us: the air-gapped build container can't fetch it.)

## What already mitigates this (keep)

- **Rev-pinned** to an immutable commit (not a branch/tag) → content can't change under us as long as the object exists.
- **Defense in depth:** every admin handler independently calls `require_admin()` (`src/handlers/admin.rs`), so even if the ACL layer failed open, the handlers still reject non-admins. The ACL layer is effectively belt-and-suspenders today.
- **Custom role extractor:** `JwtRoleExtractor` cryptographically verifies the JWT; we do **not** use the default client-settable `X-Roles` header extractor.
- **Default-deny** ACL table.

## Plan

Recommended path: **B + C** (remove the external crate from the TCB, add CI hygiene, lock behavior with tests). Fall back to **A** if we want to keep `axum-acl`.

### A. Vendor the dependency (if keeping axum-acl)
- `cargo vendor` the crate into the repo and switch to a `path`/`[patch]` dependency, so the exact source is in-tree: auditable, diffable, reproducible **offline** (also unblocks the air-gapped build).
- Record a one-time source review of the vendored code.
- Effort: low. Resilience: high. Removes the GitHub build-time dependency.

### B. Replace with a small in-house admin middleware (recommended)
- The admin handlers already enforce `require_admin()`, so the external ACL layer is redundant for correctness. Replace `AclLayer` with a ~15-line axum middleware: extract bearer → `verify_jwt` → `claims.is_admin()` → `403` otherwise.
- Delete the `axum-acl` dependency and `src/acl.rs`'s dependence on it (keep the `ROLE_*`/extractor concepts only if still useful).
- Outcome: one fewer third-party crate in the TCB, fully in-repo, trivially auditable, no external fetch.
- Effort: low–medium. Resilience: highest.

### C. Supply-chain hygiene (do regardless of A/B)
- Add **`cargo-deny`** to CI with:
  - `advisories` check (fail on RUSTSEC advisories),
  - `sources` policy (deny unknown git sources / require an allowlist),
  - `bans` for duplicate/yanked crates.
- Ensure **`Cargo.lock` is committed** (it is — verify it stays so) for reproducible builds.
- Consider **`cargo-vet`** to require review attestation for new/updated deps.
- If staying on `axum-acl` (path A), **mirror the repo** under an org account or cut a tagged release so it can't vanish.

### Verification — lock the behavior with tests (do regardless of A/B)
Add an integration test that exercises the admin route **through the layer**, asserting:
| Caller | Expected |
|--------|----------|
| No token | 403 |
| Valid non-admin account token (tier < 100) | 403 |
| Person (demo PIN) token | 403 |
| Admin account token (tier ≥ 100) | 200 |

This pins the enforcement contract independent of *which* mechanism provides it, so a future swap (axum-acl → in-house) or dependency bump can't silently regress admin authorization.

## Recommendation
Do **B + C**: replace the external ACL crate with a tiny in-house middleware (the handlers already do the real enforcement), add `cargo-deny` to CI, and add the four-case admin-route auth test. Choose **A** instead of B only if there's a reason to keep `axum-acl`'s richer rule engine for future non-admin ACLs — in which case vendor it and still add C + the tests.
