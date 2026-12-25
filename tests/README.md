# Local checks

Use Terraform 1.5.7, Bash and Python 3. Prepare a local filesystem mirror containing the published `volcengine/volcenginecc` 0.0.84 build for your OS and architecture. If needed, fetch the public package separately from the repository root:

```bash
terraform providers mirror /path/to/provider-mirror
TF_PROVIDER_MIRROR=/path/to/provider-mirror bash tests/validate.sh
```

Validation runs in a temporary copy with a mirror-only CLI configuration, an empty environment except for explicit fake credentials, and OS-level network isolation. On macOS it uses `sandbox-exec`; on Linux it uses an isolated network namespace (or the local non-interactive `sudo unshare` fallback). No Terraform apply is used. It checks format, all four roots, positive/negative plans, and README and package layout.

Real Terraform plans using empty and synthetic State verify two/one/zero creations, in-place binding, retry of only the failed endpoint, no-op repeat, cleanup scope and lost-State rejection. Synthetic State is created inside the temporary directory for this test only. It cannot establish cloud behavior, actual read-back or Config collection.

For future authorized testing, use the separate [lifecycle fixture](lifecycle/README.md). Do not use synthetic State against a cloud backend.
