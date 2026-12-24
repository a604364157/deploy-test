# 两阶段生命周期验证

本目录调用同一个 Module。仅在有授权的专用测试栈使用。执行前固定账号、地域、项目、ECS ID 和持久 backend，实时确认原 ECS 的主网卡可绑定，且未绑定 EIP。云端已有 EIP 时零新建，只重新采集复审。

以下为执行方检查命令，不会由 Terraform 自动运行。`stage` 和 `expected_eip_id` 由执行方设置；后者从此前可信 State 或执行记录取得，不能从正在审核的计划反推。持久记录还必须保存不可更换的原 ECS ID。

```sh
terraform show -json "$saved_plan" |
  jq -e --arg stage "$stage" \
    --arg target "$target_resource_id" \
    --arg address module.remediation.volcenginecc_vpc_eip.eip \
    --arg eip_id "$expected_eip_id" -f plan-contract.jq
```

| 阶段 | 计划检查 | 预期 |
|---|---|---|
| `allocate` | 执行方确认是首次执行，`expected_eip_id` 传空字符串；只创建未绑定 EIP | 同一持久 State 记录唯一 EIP ID。分配结果不明时暂停、查询并核对 State。 |
| `bind` | 保持账号、地域、目标和 State；只允许更新已记录的 EIP | 回读 `Attached`，目标和主网卡主私网 IPv4 匹配。 |
| `steady` | 对仍使用 `deployment_phase=bind` 的正常计划核对地址与 ID | 无变化；若重跑已有绑定，核对云端后记录 no-op，无需 Apply。 |
| `cleanup` | 用 `deployment_phase=bind` 生成 `plan -destroy`，只允许删除已记录的 EIP | 核对解绑与释放，原 ECS 及其 VPC、子网、磁盘、安全组仍存在。 |

`allocate`、`bind`、`cleanup` 只应用对应校验通过的同一份保存计划。若绑定失败，保留原 State 和 EIP ID，先回读云端，再用 `bind` 重新计划；不得触发新的创建或替换。State 丢失、疑似残留或目标变更时停止。真实验证还须覆盖同一 ECS 的重新采集、同版本 Rego 合规与新 EIP ID 的精确匹配。
