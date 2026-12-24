# terraform-volcenginecc-ecs-instance-eip-binding

为已有 ECS 分配一个普通公网 IP，并在同一 State 中将它绑定到主网卡的主私网 IPv4。

## 1. 概述（Overview）

为已有 ECS 分配一个普通公网 IP，并在同一 State 中将它绑定到主网卡的主私网 IPv4。

## 2. 用法（Usage）

```hcl
module "remediation" {
  source = "./path-to-module"

  region             = var.region
  deployment_phase   = var.deployment_phase
  target_resource_id = var.target_resource_id
  project_name       = var.project_name
  bandwidth_mbps     = 1
  billing_mode       = "pay_by_traffic"
}
```
模块配置 Provider，`region` 填原 ECS 地域，省略时读取 `VOLCENGINE_REGION`。直接部署仓库根目录时，Cloud Control 默认走 BOE。设 `cloud_control_endpoint = null` 可交由 Provider 选择端点，也可显式传入其他端点。持久 backend 在部署根目录配置，凭据由运行环境或 `VOLCENGINE_PROFILE` 提供。

## 3. 示例（Examples）

- basic：必填参数与两阶段操作。
- complete：全部参数、失败重试和清理。

两个正式示例固定引用 Registry 候选首版 `1.0.0`。该版本发布后才能直接初始化；发布前请运行 `bash tests/validate.sh`，校验仅在临时副本中切换到本地源码。

## 4. 版本要求（Requirements）

| 名称 | 版本 |
| --- | --- |
| Terraform | >= 1.5.7（验证及执行固定 1.5.7） |
| volcengine/volcenginecc | = 0.0.83 |

## 5. Providers（Providers）

| 名称 | 来源 |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 6. 资源（Resources）

| 模式 | 类型 | 名称 |
| --- | --- | --- |
| create_and_bind | resource | [`volcenginecc_vpc_eip.eip`](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.83/docs/resources/vpc_eip) |

## 7. 输入（Inputs）

| 名称 | 类型 | 默认值 | 创建模式下是否必填 | 说明 |
| --- | --- | --- | --- | --- |
| `region` | string | `null` | 否 | 原 ECS 地域；为空时读取 `VOLCENGINE_REGION`。 |
| `cloud_control_endpoint` | string | `cloudcontrol.cn-guilin-boe.volcengineapi-test.com` | 否 | Cloud Control 端点；为空时由 Provider 选择。 |
| `remediation_strategy` | string | `create_and_bind` | 否 | 固定修正策略。 |
| `deployment_phase` | string | — | 是 | 必填。先 `allocate`，保存 State 后改为 `bind`。 |
| `target_resource_id` | string | — | 是 | 必填。现有 ECS ID；同一栈保持不变。 |
| `bandwidth_mbps` | number | — | 是 | 必填。整数；按带宽 1–500，按流量 1–200。 |
| `billing_mode` | string | — | 是 | 必填。`pay_by_bandwidth` 或 `pay_by_traffic`。 |
| `project_name` | string | — | 是 | 必填。经核实的项目；修改可导致替换。 |
| `eip_name` | string | `null` | 否 | 可省略。使用云端默认名称。 |
| `tags` | map(string) | `{}` | 否 | 可省略。标签键不得使用 `volc:` 或 `sys:` 前缀。 |

## 8. 输出（Outputs）

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| `target_resource_id` | string | 原 ECS ID。 |
| `selected_strategy` | string | 固定修正策略。 |
| `eip_id` | string | Provider 回读的 EIP 分配 ID。 |
| `eip_address` | string | Provider 回读的公网 IPv4。 |
| `bound_instance_id` | string | Provider 报告 `Attached` 时的实例 ID，否则为空。 |

## 9. 其他说明（Notes）

- 执行前实时核对账号、地域、项目、原 ECS 和可绑定主私网 IPv4；若已有 EIP，只重新采集复审。模块仅管理新 EIP 与绑定，无需 import。清理不删除原 ECS、VPC、子网、磁盘或安全组。
- `allocate` 后保存 EIP ID；之后只使用 `bind`，并在同一 State 复用该 ID。执行方必须校验保存计划：绑定只允许就地更新该 EIP，清理只允许删除该 EIP。丢失 State、首次 Apply 结果不明、目标变更或出现替换计划时停止诊断。
- 不回退到 `allocate`，不因配置合规或停止规则移除原栈。绑定后正常二次 Plan 必须无变化。Config 复审还需确认同一 Relationships 项的 EIP 类型与新 ID。
- `draft`，仅完成离线检查；单次执行路径 `provider-blocked`，两阶段 Config / InfraManager 接入 `deployment-pending`。真实创建、回读、重试、幂等与清理待验证。
