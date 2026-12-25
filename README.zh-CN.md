# terraform-volcenginecc-ecs-instance-eip-binding

为原 ECS 实例补足 EIP 的 Terraform 模块。

## 1. 概述（Overview）

为已有 ECS 补足至至少两个 EIP。调用方提供原 ECS ID 和经核验的不同私网 IPv4 端点；模块只创建缺少的普通 EIP，并把它们绑定到对应端点，保留原 ECS 和已有 EIP。

## 2. 用法（Usage）

可从 `examples/basic` 或 `examples/complete` 开始，也可在调用方 root 使用下列本地路径。

```hcl
module "remediation" {
  source = "../terraform-volcenginecc-ecs-instance-eip-binding"

  deployment_phase   = var.deployment_phase
  target_resource_id = var.target_resource_id
  binding_targets    = var.binding_targets
  bandwidth_mbps     = var.bandwidth_mbps
  billing_mode       = var.billing_mode
  project_name       = var.project_name
}
```

在 root 配置 `volcengine/volcenginecc` 0.0.84、与原 ECS 相同的地域和持久 backend。用 `VOLCENGINE_ACCESS_KEY`、`VOLCENGINE_SECRET_KEY` 或受管身份注入凭据。

```hcl
provider "volcenginecc" {
  region = var.region
}
```

先分配 EIP，再在同一 State 上绑定。两个阶段都要检查保存的 Plan。完整步骤见[生命周期手册](tests/lifecycle/README.md)。

## 3. 示例（Examples）

- basic：从 0 个 EIP 补 2 个。
- complete：从 1 个 EIP 补 1 个，包含重试、跳过新建和清理。

## 4. 版本要求（Requirements）

| 名称 | 版本 |
| --- | --- |
| Terraform | `1.5.7` (执行版本) |
| volcengine/volcenginecc | `= 0.0.84` |

## 5. Providers

| 名称 | 来源 |
| --- | --- |
| volcenginecc | volcengine/volcenginecc |

## 6. 资源（Resources）

| 模式 | 类型 | 名称 |
| --- | --- | --- |
| managed | [volcenginecc_vpc_eip](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.84/docs/resources/vpc_eip) | `this` |

## 7. 输入（Inputs）

| 名称 | 类型 | 默认值 | 创建模式下是否必填 | 说明 |
| --- | --- | --- | --- | --- |
| `deployment_phase` | string | — | 是 | 首次使用 `allocate`；同一 State 记录全部 EIP ID 后切换到 `bind`。 |
| `target_resource_id` | string | — | 是 | 原 ECS 实例 ID。 |
| `binding_targets` | map(object) | — | 是 | 端点映射：`instance_type`、`instance_id`、`private_ip_address`。EcsInstance 必须指向原 ECS；ENI 归属由调用方核验。 |
| `bandwidth_mbps` | number | — | 是 | 整数，按带宽计费为 1–500，按流量计费为 1–200。 |
| `billing_mode` | string | — | 是 | `pay_by_bandwidth` 或 `pay_by_traffic`。 |
| `project_name` | string | — | 是 | 执行账号内已核验的 EIP 项目。 |
| `remediation_strategy` | string | `create_and_bind` | 否 | 唯一允许的修正策略。 |
| `eip_name` | string | `null` | 否 | 可选名称；留空时使用服务默认行为。 |
| `tags` | map(string) | `{}` | 否 | 可选标签；禁止 `volc:`、`sys:` 等保留前缀。 |

## 8. 输出（Outputs）

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| `target_resource_id` | string | 原 ECS ID。 |
| `selected_strategy` | string | 固定为 `create_and_bind`。 |
| `eip_ids` | map(string) | 按端点 key 返回新 EIP 的分配 ID。 |
| `eip_addresses` | map(string) | 按端点 key 返回新 EIP 的公网 IPv4。 |
| `binding_results` | map(object) | State 中的目标类型、目标 ID、私网 IPv4 和 EIP 状态；绑定前可为空，需以云端查询复核。 |

## 9. 其他说明（Notes）

- 首次用实时核验结果决定缺口：0 个补 2 个、1 个补 1 个、至少 2 个跳过新 Deploy。后续保留原端点映射和同一 State。State 不明或疑有残留时停止并先核对。
- 原 ECS、网卡、VPC、子网、磁盘、安全组和已有 EIP 由原管理方负责。不创建端口规则，也无需导入。清理只解绑和释放本栈新 EIP。
- 项目和线路是创建时属性；更换项目、端点、目标或者 key 走独立流程。调用方使用保存的 Plan 与冻结记录检查，禁止在绑定阶段创建、替换或删除 EIP。
- `DirectMode` 是服务端只写字段，模块省略以使用普通模式；空标签省略，绑定字段和标签的回读及二次 Plan 仍需云端验证。
- 当前只执行离线检查。Deploy 接入、真实绑定、清理及原 ECS 的多 EIP 关系采集见[验证记录](docs/real-cloud-validation.md)。单有网卡关系不会让本规则通过。
