# Verification

Use Terraform 1.5.7 and a local mirror containing `volcengine/volcengine` 0.0.196. Prepare the public package separately with `terraform providers mirror /path/to/mirror`. On macOS run `bash scripts/validate.sh /path/to/mirror`; on Linux use an isolated network namespace as in the validation workflow. Terraform runs in a temporary copy with synthetic credentials and no external network.

The lifecycle fixture verifies the exact resources selected by each mode, input failures and that unselected parameters are ignored. Both examples also receive isolated Plans. No IAM resource is applied. The future cloud sequence is in [the verification record](../docs/real-cloud-validation.md).
