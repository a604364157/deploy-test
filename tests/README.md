# Verification

Use Terraform 1.5.7 and a local mirror containing Provider 0.0.84. Prepare the mirror separately with `terraform providers mirror /path/to/mirror`; no IAM credentials are needed. On macOS run `bash scripts/validate.sh /path/to/mirror`. On Linux use an isolated network namespace as in the validation workflow. The wrapper copies the repository before initialization and clears the inherited environment for Terraform.

`lifecycle/` calls the real module and exercises the supported input contract and per-mode Plan rejection. It creates no synthetic State or stand-in resources. Since both modes are blocked, there is no successful cloud lifecycle fixture yet. The future sequence and acceptance criteria are in [the verification record](../docs/real-cloud-validation.md).

`bash tests/validate.sh` independently tests the root import renderer: valid literal HCL preview, no duplicate import for current ownership, rejected identity/address mismatch, and rejected ownership conflicts. These test caller-provided mappings, not remote identities or State ownership.
