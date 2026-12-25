# Changelog

## Unreleased

- Add `/deploy` as a self-contained InfraManager root for both IAM binding modes.

- Pin `volcengine/volcengine` 0.0.196 for both S01 modes. Bind through a dedicated user-policy attachment, creating a Custom policy only on request.
- Remove the original user import path and add isolated Plan checks for both modes.
