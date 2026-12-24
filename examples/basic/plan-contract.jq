# Offline plan review only. Acquire the expected ID from the previously
# approved stack, never from the plan being checked.
def right_id:
  (.before.id == $eip_id or .before.allocation_id == $eip_id)
  and ([.before.id, .before.allocation_id] | all(. == null or . == "" or . == $eip_id));
def target_unchanged:
  (.before.instance_id == null or .before.instance_id == "" or .before.instance_id == $target);
def same_binding_target:
  .after.instance_id == $target and .after.instance_type == "EcsInstance";

((.resource_changes // []) | map(select(.mode == "managed"))) as $resources
| (.variables.target_resource_id.value == $target)
and (
  ($stage == "allocate" and .variables.deployment_phase.value == "allocate")
  or ($stage != "allocate" and .variables.deployment_phase.value == "bind")
)
and (
  if $stage == "steady" then
    ($eip_id | length) > 0
    and ($resources | length) == 1
    and all($resources[]; .address == $address and .change.actions == ["no-op"]
      and (.change | right_id and same_binding_target))
  else
    ($resources | map(select(.change.actions != ["no-op"]))) as $changes
    | ($changes | length) == 1
      and ($changes[0] | .address == $address and .type == "volcenginecc_vpc_eip" and
        (.change |
          if $stage == "allocate" then
            $eip_id == "" and .actions == ["create"] and .before == null and .after.instance_id == null
          elif $stage == "bind" then
            ($eip_id | length) > 0 and .actions == ["update"]
            and right_id and target_unchanged and same_binding_target
            and ([.after.id, .after.allocation_id] | all(. == null or . == $eip_id))
          elif $stage == "cleanup" then
            ($eip_id | length) > 0 and .actions == ["delete"] and right_id and target_unchanged
          else false end))
  end
)
