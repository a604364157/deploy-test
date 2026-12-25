# InfraManager deployment root

Use `/deploy` as `config_file_path`. InfraManager can load this directory by itself. It contains the IAM resources and Provider configuration for both strategies and has no local module source.

The four shared `.tf` files mirror the module at the repository root. After editing those files, run `bash scripts/sync-deploy.sh` from the repository root. The layout check rejects drift.
