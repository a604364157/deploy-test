# COMPLETE ECS 实例绑定 EIP 示例

## 1. 概述

覆盖名称、标签及按量计费参数，并说明如何沿用同一 EIP 重试绑定。

## 2. 用法

本示例固定引用 Registry 候选首版 `1.0.0`，发布后才能直接初始化。将 `terraform.tfvars.example` 复制为 `terraform.tfvars` 并填入已批准的测试资源，配置同一测试栈的持久 backend。确认 ECS 同地域且无 EIP。把可信 ECS ID 同时赋给 shell 变量 `target_resource_id`，并安装 `jq`。

```shell
terraform init
check_plan() {
  terraform show -json "$2" | jq -e --arg stage "$1" \
    --arg address module.remediation.volcenginecc_vpc_eip.eip \
    --arg target "$target_resource_id" --arg eip_id "$3" -f plan-contract.jq
}
terraform plan -var='deployment_phase=allocate' -out=allocate.tfplan &&
  check_plan allocate allocate.tfplan "" && terraform apply allocate.tfplan
expected_eip_id=$(terraform output -raw eip_id)
terraform plan -var='deployment_phase=bind' -out=bind.tfplan &&
  check_plan bind bind.tfplan "$expected_eip_id" && terraform apply bind.tfplan
terraform plan -var='deployment_phase=bind'
terraform plan -destroy -var='deployment_phase=bind' -out=cleanup.tfplan &&
  check_plan cleanup cleanup.tfplan "$expected_eip_id" && terraform apply cleanup.tfplan
```
首个计划只能创建一个未绑定 EIP，绑定计划只能原地更新已记录的 EIP，第二次正常 Plan 预期无变化。最后两步是先审阅再执行的 Destroy，只删除本栈 EIP。计划校验方法见 `../../tests/lifecycle/README.md`。

## 3. 依赖要求

| 名称 | 版本 |
| --- | --- |
| Terraform | >= 1.5.7（验证及执行固定 1.5.7） |
| volcengine/volcenginecc | = 0.0.83 |

## 4. Providers

| 名称 | 来源 |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 5. 资源

| 名称 | 说明 |
| --- | --- |
| `module.remediation` | 调用仓库根模块分配并绑定 EIP。 |

## 6. 输入

| 名称 | 说明 |
| --- | --- |
| `region` | 原 ECS 所在地域。 |
| `remediation_strategy` | 固定修正策略。 |
| `deployment_phase` | 必填。先 `allocate`，保存 State 后改为 `bind`。 |
| `target_resource_id` | 必填。现有 ECS ID；同一栈保持不变。 |
| `bandwidth_mbps` | 必填。整数；按带宽 1–500，按流量 1–200。 |
| `billing_mode` | 必填。`pay_by_bandwidth` 或 `pay_by_traffic`。 |
| `project_name` | 必填。经核实的项目；修改可导致替换。 |
| `eip_name` | 可省略。使用云端默认名称。 |
| `tags` | 可省略。标签键不得使用 `volc:` 或 `sys:` 前缀。 |

## 7. 输出

| 名称 | 说明 |
| --- | --- |
| `target_resource_id` | 原 ECS ID。 |
| `selected_strategy` | 固定修正策略。 |
| `eip_id` | Provider 回读的 EIP 分配 ID。 |
| `eip_address` | Provider 回读的公网 IPv4。 |
| `bound_instance_id` | Provider 报告 `Attached` 时的实例 ID，否则为空。 |

## 8. 示例

complete 允许设置名称和标签，任选一种按量计费方式。

## 9. 说明

从 Provider 支持的环境变量或 Profile 提供凭据。清理只解绑和释放本栈 EIP，保留原 ECS、VPC、子网、磁盘和安全组。尚未执行真实云验证。绑定失败时保留原 State，核对 EIP ID、云端状态和当前目标，再检查新计划是否只更新原 EIP。该 ID 找不到或状态不明时停止，不回到分配阶段。
