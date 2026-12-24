# BASIC 闲置 AK 清理 示例



## 1. 概述

本示例将一个已存在且经复核的主账号 AK 绑定到当前栈，并将它设为禁用。请准备目标资源 ID、实际 Config 阈值和独立的执行凭证。

## 2. 用法

在本示例目录运行。Terraform 会从 Registry 下载 `terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc`，版本为 `1.0.0`。本目录的 `scripts/` 提供执行所需的门禁工具。

复制 `inputs.example.json` 到 `terraform.tfvars.json`，按实际规则修改；用可信来源生成 `inventory.local.json`。样例只有合成 ID。配置锁定的 backend，并在持有同一栈锁的执行器中渲染、验证和执行。以下仅适用于已获授权、已确认主账号目标及独立执行凭据的环境。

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
| `target_access_key_id` | 一个已确认存在且符合修正条件的主账号 AK ID。 |

## 7. 输出

| 名称 | 说明 |
| --- | --- |
| `managed_access_key_ids` | Provider 记录的受管 AK ID。以服务端回读为准；Config 合规状态需另行复查。 |

## 8. 示例

本目录为 basic 示例，固定一个主账号和一个目标 AK。

## 9. 说明

- Apply 后再次执行 `terraform plan`，确认无变化。
- 凭据只从执行环境传入；输入、Plan 和 State 存在受限位置。
- 计划只能导入目标 AK 或修改其状态，任何 AK 创建、替换或删除均须中止。若已绑定目标缺失，重新采集并交原管理方处理。
- 退出须交接 State。不得执行 `terraform destroy` 或删除父对象和目标 AK。
- 本示例只完成离线检查；等待平台和 Config 重新采集验收。
