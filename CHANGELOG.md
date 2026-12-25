# Changelog

## Unreleased

- Add S01 `create_and_bind` for an existing ECS, using one frozen map of distinct private IPv4 endpoints.
- Separate allocation and binding into two stages in the same State so a binding retry can reuse the original EIPs.
- Add basic and complete roots, a plan review tool, and a lifecycle fixture for cloud read-back, Config reassessment, retry and cleanup.
- Pin VolcengineCC 0.0.84 and use Terraform 1.5.7 for execution. No cloud deployment or Registry release has been performed.
