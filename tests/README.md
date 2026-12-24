# Validation

Use Terraform 1.5.7, Bash and jq. Run `bash tests/validate.sh` from the repository root for format, initialization, validation, isolated static plans and negative cases. Only the temporary examples switch from candidate Registry `1.0.0` to `../..`. Provider installation can use a filesystem mirror via `TF_CLI_CONFIG_FILE`. Plans use fake credentials, loopback endpoints and temporary State. The script never applies a plan.

`tests/lifecycle/` is the dedicated cloud fixture for both stages and cleanup. The offline contract tests exercise real empty-State plans and synthetic update, no-op and delete documents; they do not simulate the cloud.
