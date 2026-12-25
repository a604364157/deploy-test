# S01 lifecycle fixture

This root uses the same module and strategy as the examples. Run it only after explicit approval for a dedicated existing ECS and billable EIPs. Save plans, State and evidence privately; the fixture never creates test network infrastructure or runs cloud operations on its own.

1. **Preflight and freeze the inputs.** Copy `terraform.tfvars.example` and supply the real values. Configure a private persistent backend in this root and use the approved account, region and deployment identity. Read the original ECS, project, NIC/IP ownership, current bindings (including Anycast), available IPs, IPv4 state, permission, quota and capacity. Confirm the EIP and ECS regions match, the endpoints are unbound and belong to the original ECS, and the project is valid. A missing or stale Config relationship does not prove zero live EIPs. Compare fresh ECS relationships and live data; if they disagree, stop. For 0/1 verified distinct EIPs choose 2/1 distinct free private IPv4 endpoints, respectively. For ≥2 skip a new Deploy. Duplicate relationship IDs do not count twice. The explicit EcsInstance endpoint points to the original ECS; an ENI endpoint requires live proof that the NIC is attached to that ECS. Start with an isolated, verified fresh State route or a known existing route.
2. **Allocate.** Lock the route by account, region, original ECS and this remediation capability, and retain the lock across planning, checking and applying. Persist the initial count, inputs and intent before creating anything. Use `deployment_phase=allocate`, save the plan and run the plan check below. Expected: only new unbound EIPs at the stable addresses. After apply, wait for and capture the State IDs, then query the live EIPs by ID and verify address, project, availability and absence of binding. Store all IDs in the same private receipt. If allocation times out, fails before an ID is committed, or State is lost, stop and reconcile the cloud operation and State. Never create over a suspected orphan; the fixture does not import.
3. **Bind and read back.** Recheck endpoint occupancy, account/region and State. With all allocations recorded, save a plan with `deployment_phase=bind` and run the check. Apply only this saved plan. Verify independently by allocation ID that each EIP is `Attached` with the intended type, target ID and exact private IPv4; resolve any ENI back to the original ECS and confirm existing EIPs still match the baseline. Terraform State output alone is insufficient. If one bind fails, record `created-not-bound`; query actual status, resolve the cause, and replan `bind` on the same State with identical IDs and `binding_targets`. Exercise partial failure in a dedicated test (for example, stage a temporary endpoint conflict after allocation, remove the conflict, then retry). A failed or uncertain cloud task must settle before retry. The retried Plan may update an unbound EIP and must not create another.
4. **Repeat.** Keep the module at `bind` with its original inputs after success. Run a normal, refreshing `terraform plan -var=deployment_phase=bind -detailed-exitcode`; expected exit code is `0`. Replay the Config event using the same route, then verify no change. Do not shrink the map after one or both bindings appear. Do not roll back to `allocate` or change targets, keys or strategy.
5. **Reassess the original ECS.** Request fresh collection after binding. Preserve the actual new collection time and original Config rule version. Run the check below on a captured rule input for the original ECS; it must show ≥2 distinct valid `Volcengine::VPC::EIP` IDs including all newly allocated IDs. An ENI-only relationship, a stale snapshot, or just having a successful Apply does not pass. The checker evaluates the original file from the requirement package; there is no rule copy in this module.
6. **Clean up.** Under the same State route and lock, plan destruction and review the saved plan with a `cleanup` receipt. Use the last phase of this stack (typically `bind`); verify each ID and ownership before authorizing deletion. Apply the reviewed destroy plan. Check cloud operation evidence for detach then release, and that all new IDs are absent and the State has no EIP instances. Confirm the ECS, its existing EIPs, VPC, subnet, disks and security groups remain as recorded. Uncertain ownership, unexpected detach or failed release requires diagnosis before retrying.

The deployment controller builds a private `run.receipt.json` from independently verified data. [The receipt example](receipt.example.json) shows the shape for an ECS with one existing EIP; it does not authorize a run. `inputs` contains the normalized root values other than `deployment_phase`: `region`, `target_resource_id`, `binding_targets`, `remediation_strategy`, `bandwidth_mbps`, `billing_mode`, `project_name`, `eip_name` (null by default), and `tags` (empty by default). The receipt also contains:

| Field | Meaning |
|---|---|
| `state_verified` | True only after confirming the expected backend key, identity, State availability and continuity. A new State is allowed only for a verified first run. |
| `phase` | The approved next operation: `allocate`, `bind` or `cleanup`. |
| `state_phase` | The last authorized phase, `allocate` or `bind`; record `bind` before any bind attempt so it cannot roll back. Start new runs with `allocate`. |
| `initial_distinct_eip_count` | Verified original count, retained on every retry and during cleanup. |
| `allocation_ids` | Object keyed by the stable endpoints. Initially empty; update from State only after confirming each ID against live cloud records and the run. |
| `allow_new_allocations` | True only for verified initial or reconciled allocation with no unrecorded objects and clear permission to allocate missing keys. False during/after binding. |

Run the plan check immediately before applying the same saved plan, for both examples and this fixture:

```bash
terraform show -json allocate.tfplan > allocate.plan.json
python3 ../../scripts/check-plan.py allocate allocate.plan.json run.receipt.json
```

Use the matching stage and plan filename (`bind` or `cleanup`) for the other operations. The check is read-only; it validates plan actions, frozen inputs and recorded IDs, but cannot establish live facts or enforce backend routing by itself. InfraManager must provide those controls before enabling automatic remediation. If the platform cannot check the saved plan and preserve the route and receipt across both stages, stop.

After live binding read-back, record the timestamp as `BIND_READBACK_TIME` (ISO 8601 with timezone). Capture the fresh input JSON from Config and the module IDs from this fixture. Run with OPA 1.x:

```bash
terraform output -json eip_ids > new.eip-ids.json
python3 check-reassessment.py ecs.capture.json \
  ../../../inputs/ECS实例需绑定EIP.rego "$ORIGINAL_ECS_ID" new.eip-ids.json "$BIND_READBACK_TIME"
```

See the [validation record](../../docs/real-cloud-validation.md) for the evidence required by each stage.
