# COMPLETE 子用户权限策略绑定 示例

## 1. 概述

此独立模板支持绑定已有策略，或使用客户权限 JSON 新建 Custom 策略后绑定。两种方式都直接绑定原用户，无需接管。

## 2. 用法

在本目录填入已核对的审计标识及用户名、Provider 地域和选中方式的参数。将运行凭据及持久 State 配置在调用方。Apply 前先核对 Plan 中只有本次绑定和可选的新建策略。

可单独复制本目录。初始化只需安装指定 Provider，无子模块依赖。旧栈沿用原 State 和参数；升级 Plan 应显示地址迁移，不应为此重建策略或绑定。

任选一个 `.tfvars.example` 复制为 `terraform.tfvars`，填入实参。新建方式需要填写完整 `custom_policy_document`。参阅 [State 与退出说明](../../docs/ownership.md)。

在已授权的环境执行。Apply 后第二次正常 Plan 应无变化；只有明确要清理本栈对象时才执行 Destroy。

```shell
terraform init
terraform plan
terraform apply
terraform plan
terraform destroy
```

## 3. 依赖要求

| 名称 | 版本 |
|---|---|
| Terraform | `>= 1.5.7`（验证 1.5.7） |
| volcengine/volcengine | `= 0.0.196` |

## 4. Providers

| 名称 | 来源 |
|---|---|
| volcengine | `volcengine/volcengine` |

## 5. 资源

| 名称 | 说明 |
|---|---|
| `volcengine_iam_user_policy_attachment.target` | 两种方式均直接绑定原用户 |
| `volcengine_iam_policy.custom[0]` | 仅在 `create_and_attach` 方式下新建 |

## 6. 输入

| 名称 | 说明 |
|---|---|
| `region` | Provider 地域，默认 `cn-guilin-boe`。 |
| `iam_endpoint` | IAM 服务主机名，不含 `https://`。`cn-guilin-boe` 默认走 `volcengineapi-boe-stable.byted.org`；其他地域未显式指定时由 Provider 选址。两份 BOE 测试 Rego 均显式传入 BOE 主机名。 |
| `cloud_control_endpoint` | InfraManager 入参，默认 `cloudcontrol.cn-guilin-boe.volcengineapi-test.com`。旧版 IAM Provider 直调 IAM，不使用这个参数。 |
| `remediation_strategy` | 两种方式显式选一，无默认值。 |
| `target_resource_id` | 原审计标识。 |
| `target_user_name` | 同账号下已核验的 IAM UserName。 |
| `existing_policy_name` | 客户选定的已有策略名。 |
| `existing_policy_type` | `System` 或 `Custom`。 |
| `custom_policy_name` | 客户提供的固定策略名。 |
| `custom_policy_document` | 完整 IAM JSON，最多 6144 字符；敏感。 |
| `custom_policy_description` | 可选描述，最多 128 字符。 |

## 7. 输出

| 名称 | 说明 |
|---|---|
| `remediation_strategy` | 选定的修正方式。 |
| `attachment_result` | 直接绑定身份及 Provider ID。 |

## 8. 示例

本目录提供两种模式和各自的运行参数。

## 9. 说明

使用运行环境凭据。复用原 State，停用时默认保留配置与绑定。现有用户、策略及其他绑定不得清理。

新建策略仅在确认归属、解除本栈绑定且无外部使用后才考虑删除。
