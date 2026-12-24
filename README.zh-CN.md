# terraform-volcenginecc-idle-access-key-cleanup

通过独立 IAM AccessKey 资源禁用指定的存量凭证。

## 1. 概述（Overview）

模块按 Config 命中的 AK ID 禁用同一主账号或同一 IAM 子用户的存量 AK。调用方核验归属和 State 后，将目标绑定到独立 IAM AccessKey 资源，再将状态设为禁用。父身份和非目标 AK 继续由原管理方维护。

## 2. 用法（Usage）

使用以下 Registry 地址和版本调用 Module。调用方还需固定 Provider 版本、配置 backend，并在执行环境提供认证。完整步骤见 basic 示例。

InfraManager 可以直接使用仓库根目录 `/`。`cloud_control_endpoint` 默认指向 BOE。根目录首次导入和保存计划校验都要给 `scripts/prepare_imports.py` 加 `--root`，使用无 `module.remediation.` 前缀的地址。脚本使用核实过的资源清单；只应用通过校验的同一份保存计划。已有 State 必须沿用原入口。

```hcl
module "remediation" {
  region                 = var.region
  cloud_control_endpoint = var.cloud_control_endpoint
  source  = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"
  version = "1.0.0"
  principal_type        = "account"
  account_id            = var.account_id
  target_resource_id    = var.target_resource_id
  target_access_key_ids = var.target_access_key_ids
  unused_days           = var.unused_days
  management_mode       = "adopt"
}
```


## 3. 示例（Examples）

- basic：导入一个经复核的主账号 AK，并将状态改为禁用。
- complete：对同一个主账号或子用户批量禁用，复用 State 并检查导入冲突。

## 4. 版本要求（Requirements）

| 名称 | 版本 |
| --- | --- |
| Terraform | `>= 1.5.7`；本流程固定执行 `1.5.7` |
| `volcengine/volcenginecc` | `>= 0.0.83` |

## 5. Providers（Providers）

| 名称 | 来源 |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 6. 资源（Resources）

| 模式 | 类型 | 名称 |
| --- | --- | --- |
| 存量导入 | Resource | [`volcenginecc_iam_accesskey.existing`](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.83/docs/resources/iam_accesskey) |
| 本地身份锁 | Resource | [`terraform_data.identity`](https://developer.hashicorp.com/terraform/language/resources/terraform-data) |

## 7. 输入（Inputs）

| 名称 | 类型 | 默认值 | 创建模式下是否必填 | 说明 |
| --- | --- | --- | --- | --- |
| `cloud_control_endpoint` | `string` | `"cloudcontrol.cn-guilin-boe.volcengineapi-test.com"` | 否 | Cloud Control 端点；传 `null` 使用 Provider 默认行为。 |
| `region` | `string` | `null` | 否 | Provider 地域；省略时使用运行环境。 |
| `account_id` | `string` | 无 | 无创建模式；本流程必填 | 目标归属的账号 ID；必须核对执行身份。 |
| `target_resource_id` | `string` | 无 | 无创建模式；本流程必填 | Config 审计父对象 ID，用于身份锁定；不用于 AK 导入。 |
| `unused_days` | `number` | 无 | 无创建模式；本流程必填 | 实际 Config 阈值，正整数；主账号取 `MaxUnusedDays`，子用户取 `UnusedDays`。 |
| `principal_type` | `string` | 无 | 无创建模式；本流程必填 | 首次选择 `account` 或 `user`，之后不得切换。 |
| `user_name` | `string` | `null` | 仅子用户必填 | 仅子用户需传真实 IAM UserName；主账号留空。 |
| `target_access_key_ids` | `set(string)` | 无 | 无创建模式；本流程必填 | 原规则命中并经复核的存量 AK ID；保留已绑定的 ID。 |
| `management_mode` | `string` | 无 | 无创建模式；本流程必填 | `adopt` 允许导入尚未绑定的目标；`current_state` 要求全部目标已绑定。 |
| `remediation_strategy` | `string` | `"disable"` | 否 | 仅接受 `disable`；用于禁用已有 AK。 |

## 8. 输出（Outputs）

| 名称 | 类型 | 说明 |
| --- | --- | --- |
| `selected_strategy` | `string` | 固定为 `disable`。 |
| `principal_type` | `string` | 当前请求选择的身份类型。 |
| `requested_access_key_ids` | `set(string)` | 请求包含的目标及保留的受管 AK ID。 |
| `managed_access_key_ids` | `set(string)` | Provider 记录的受管 AK ID。以服务端回读为准；Config 合规状态需另行复查。 |

## 9. 其他说明（Notes）

- 执行前，用原规则和完整的实时数据复核目标及实际阈值。对主账号规则，“没有有效使用时间”也会命中；先排除缺采、坏时间或重复记录。执行 AK 必须属于同一主账号且不是任何目标。
- 平台需核实有效的创建/删除拒绝控制，并强制执行 `scripts/prepare_imports.py check-plan`。不满足任一条件时停止。HCL 的 `prevent_destroy` 不能拦截漏导入时的创建。
- 一个持久栈只管理一个身份。重复事件保留已绑定目标；其他 State 已拥有资源时交由原管理方。停止管理须先交接 State，不执行 `destroy`。
- 使用独立于目标 AK 的执行凭据。子用户需同时核实真实 `UserName` 和 Config 审计父对象 ID。禁用后检查同一 AK 仍存在并重新运行对应的 Config 规则。
