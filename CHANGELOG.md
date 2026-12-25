# Changelog

## Unreleased

- Package `basic` and `complete` as standalone Terraform roots without child module downloads. `/examples/complete` remains the InfraManager entry point for both modes. Existing stacks can retain their state with the included address moves.

- Pin `volcengine/volcengine` 0.0.196 for both S01 modes. Bind through a dedicated user-policy attachment, creating a Custom policy only on request.
- Remove the original user import path and add isolated Plan checks for both modes.
