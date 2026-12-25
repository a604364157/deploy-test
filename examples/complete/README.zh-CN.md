# COMPLETE ECS 实例绑定 EIP 示例

## 1. 概述

为已有一个 EIP 的 ECS 补一个 EIP，保留原绑定。示例覆盖自定义名称和标签、同一 State 重试、已合规时跳过新建，以及清理新 EIP。

## 2. 用法

在本目录把 `terraform.tfvars.example` 复制为 `terraform.tfvars` 并替换运行时值。在 root 配置私有持久 backend，固定执行身份、账号和地域。先阅读[生命周期手册](../../tests/lifecycle/README.md)，完成前置检查，并在每次 Apply 前用冻结记录检查保存的 Plan；下列命令只供授权测试。清理使用已检查的 destroy Plan。

```bash
terraform init
terraform plan -out=allocate.tfplan
terraform apply allocate.tfplan
terraform plan -var=deployment_phase=bind -out=bind.tfplan
terraform apply bind.tfplan
terraform plan -var=deployment_phase=bind -detailed-exitcode
terraform plan -destroy -var=deployment_phase=bind -out=cleanup.tfplan
terraform apply cleanup.tfplan
```

分配后先记录所有 EIP ID 到运行记录，再运行 bind。成功后将配置固定为 `bind`；正常二次 Plan 应无变化（退出码 0）。清理只删除检查过的本栈 EIP。

## 3. 依赖要求

| 名称 | 版本 |
| --- | --- |
| Terraform | `1.5.7` (执行版本) |
| volcengine/volcenginecc | `= 0.0.84` |

## 4. Providers

| 名称 | 来源 |
| --- | --- |
| volcenginecc | volcengine/volcenginecc |

## 5. 资源

| 名称 | 说明 |
| --- | --- |
| `module.remediation` | 使用本地模块分配 EIP，再绑定到经核验端点。 |

## 6. 输入

| 名称 | 说明 |
| --- | --- |
| `region` | Provider 地域，必须与原 ECS 一致。 |
| `deployment_phase` | 首次使用 `allocate`；同一 State 记录全部 EIP ID 后切换到 `bind`。 |
| `target_resource_id` | 原 ECS 实例 ID。 |
| `binding_targets` | 端点映射：`instance_type`、`instance_id`、`private_ip_address`。EcsInstance 必须指向原 ECS；ENI 归属由调用方核验。 |
| `bandwidth_mbps` | 整数，按带宽计费为 1–500，按流量计费为 1–200。 |
| `billing_mode` | `pay_by_bandwidth` 或 `pay_by_traffic`。 |
| `project_name` | 执行账号内已核验的 EIP 项目。 |
| `remediation_strategy` | 唯一允许的修正策略。 |
| `eip_name` | 可选名称；留空时使用服务默认行为。 |
| `tags` | 可选标签；禁止 `volc:`、`sys:` 等保留前缀。 |

## 7. 输出

| 名称 | 说明 |
| --- | --- |
| `target_resource_id` | 原 ECS ID。 |
| `selected_strategy` | 固定为 `create_and_bind`。 |
| `eip_ids` | 按端点 key 返回新 EIP 的分配 ID。 |
| `eip_addresses` | 按端点 key 返回新 EIP 的公网 IPv4。 |
| `binding_results` | State 中的目标类型、目标 ID、私网 IPv4 和 EIP 状态；绑定前可为空，需以云端查询复核。 |

## 8. 示例

把重复关系按 ID 去重，已有一个时只准备一个空闲端点。若首次已核验有至少两个，跳过 Deploy；空映射只适用于从未创建修正栈的零创建验证。绑定失败从同一 State 继续 `bind`，不可缩小映射或再次分配。

## 9. 说明

凭据从受管执行身份或 Provider 环境变量注入。保持端点和 State 不变；二次 Plan 无变化才通过幂等检查。清理仅解绑、释放本栈 EIP，保留原 ECS、已有 EIP 和既有网络。
