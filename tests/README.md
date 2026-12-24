# Offline checks

```sh
bash tests/validate.sh /absolute/path/to/terraform-1.5.7 /absolute/path/to/provider-mirror
python3 scripts/check_repository.py
```

The filesystem mirror must contain the `volcengine/volcenginecc` 0.0.83 and 0.0.60 packages for the runner's architecture. The validator copies the package into a temporary directory, starts with an empty environment and fake credentials, and isolates network egress. It requires `sandbox-exec` on macOS or a usable user/network namespace on Linux, and fails when isolation cannot be started.

`lifecycle` provides the caller configuration. The offline test uses one synthetic State lineage with active and inactive phases, a real Provider binary and a saved Terraform plan. No Apply is run. Rendered import HCL is validated; the gate's import metadata is tested separately with synthetic JSON. Real import requires a Provider read and is intentionally skipped. The suite covers status update, no changes, no import of non-targets, invalid inputs, wrong ownership and failure to adopt safely.

The separately archived live validation runbook describes the separate authorized test using the same backend and real read-back.

The test runs against a temporary copy of the checkout, replacing the Registry source in both examples with `../..` and dropping the Module `version`. It does not check Registry availability.
