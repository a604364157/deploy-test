# Changelog

## Unreleased

- Add the fixed `create_and_bind` strategy for an existing ECS instance, using native EIP allocation followed by an in-place binding update in the same State.
- Add basic and complete examples, a lifecycle fixture and saved-plan checks. Cloud lifecycle and Config / InfraManager integration remain unverified.
- Default direct root deployment to the BOE Cloud Control endpoint. Examples explicitly use the provider's endpoint selection.
