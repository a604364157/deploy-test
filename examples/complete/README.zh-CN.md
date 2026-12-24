# COMPLETE 闲置 AK 清理 示例



## 1. 概述

本示例为同一主账号或同一 IAM 子用户批量禁用存量 AK，并复用原 State 处理重复事件。尚未绑定的目标由调用方生成字面量导入。

## 2. 用法

在本示例目录运行。Terraform 会从 Registry 下载 `terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc`，版本为 `1.0.0`。本目录的 `scripts/` 提供执行所需的门禁工具。

主账号参考 `inputs.example.json` 和 `inventory.example.json`；子用户参考 `inputs.user.example.json` 和 `inventory.user.example.json`。按实际规则准备 `terraform.tfvars.json`，用可信来源生成 `inventory.local.json`。子用户的 `user_name` 要与身份清单、每个目标的真实归属一致，不能拿用户 ID 代替。配置支持锁的 backend，持有同一栈锁完成渲染、计划校验和执行；使用同账号下不属于目标 AK 的独立执行凭据。

```shell
(
  set -e
  umask 077
  terraform init
  python3 ./scripts/prepare_imports.py render terraform.tfvars.json inventory.local.json --out imports.tf
  terraform plan -var-file=terraform.tfvars.json -out=approved.tfplan
  terraform show -json approved.tfplan > approved.plan.json
  python3 ./scripts/prepare_imports.py check-plan terraform.tfvars.json inventory.local.json --plan-json approved.plan.json && terraform apply approved.tfplan || exit $?
  terraform plan -var-file=terraform.tfvars.json
)
# terraform destroy — prohibited for this example
```

首次操作后，用同一 State 验证已绑定并改为空导入映射，再重新生成导入文件；不要覆盖或复用旧文件。只允许应用门禁通过的同一 Plan。最后一次 Plan 应无变化。

## 3. 依赖要求

| 名称 | 版本 |
| --- | --- |
| Terraform | `>= 1.5.7`；本流程固定执行 `1.5.7` |
| `volcengine/volcenginecc` | `= 0.0.83` |

## 4. Providers

| 名称 | 来源 |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 5. 资源

| 名称 | 说明 |
| --- | --- |
| `module.remediation` | 通过 `source = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"`，`version = "1.0.0"` 调用 Module；该 root 不直接声明云资源。 |

## 6. 输入

| 名称 | 说明 |
| --- | --- |
| `region` | 执行环境的地域，由调用方配置。 |
| `import_ids` | 仅填未绑定目标，键和值均为对应 AK ID；没有新导入时留空。 |
| `account_id` | 目标归属的账号 ID；必须核对执行身份。 |
| `target_resource_id` | Config 审计父对象 ID，用于身份锁定；不用于 AK 导入。 |
| `unused_days` | 实际 Config 阈值，正整数；主账号取 `MaxUnusedDays`，子用户取 `UnusedDays`。 |
| `principal_type` | 首次选择 `account` 或 `user`，之后不得切换。 |
| `user_name` | 仅子用户需传真实 IAM UserName；主账号留空。 |
| `target_access_key_ids` | 原规则命中并经复核的存量 AK ID；保留已绑定的 ID。 |
| `management_mode` | `adopt` 允许导入尚未绑定的目标；`current_state` 要求全部目标已绑定。 |
| `remediation_strategy` | 仅接受 `disable`；用于禁用已有 AK。 |

## 7. 输出

| 名称 | 说明 |
| --- | --- |
| `selected_strategy` | 固定为 `disable`。 |
| `principal_type` | 当前请求选择的身份类型。 |
| `requested_access_key_ids` | 请求包含的目标及保留的受管 AK ID。 |
| `managed_access_key_ids` | Provider 记录的受管 AK ID。以服务端回读为准；Config 合规状态需另行复查。 |

## 8. 示例

本目录为 complete 示例。同一身份可批量增加目标：保留已有 ID，`adopt` 下只为新增未绑定目标填写 `import_ids`；重复事件用 `current_state` 和空映射。主账号和不同子用户分别使用自己的 State。

## 9. 说明

- Apply 后再次执行 `terraform plan`，确认无变化。
- 凭据只从执行环境传入；输入、Plan 和 State 存在受限位置。
- 计划只能导入目标 AK 或修改其状态，任何 AK 创建、替换或删除均须中止。若已绑定目标缺失，重新采集并交原管理方处理。
- 退出须交接 State。不得执行 `terraform destroy` 或删除父对象和目标 AK。
- 本示例只完成离线检查；等待平台和 Config 重新采集验收。
