# S01 验证记录

Cloud acceptance: pending

本记录对应 Terraform **1.5.7**、`volcengine/volcenginecc` **0.0.84**、Config 规则模板 `8180ac00-b722-4a1e-b2d5-5713fb5f42b0`。原规则未声明发布版本，以需求包原始 Rego 的 SHA-256 `9b13727e2044bfb5fcb450aeaf229b8353c25fb25b88125fc6266d5ee71389db` 固定快照。

## Provider 能力

0.0.84 是核验时 Terraform Registry 的最高正式版本，目标目录无现成版本约束。模块只约束到该版本，未把原候选 `>= 0.0.60` 当作兼容性承诺。macOS arm64 发布包 SHA-256 为 `cbbe894fbb769057c368befc8b252f064168e318ba346eebdf15b81d5f605c57`，与 Registry 下载元数据一致。证据来自固定二进制 `terraform providers schema -json`、[0.0.84 资源文档](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.84/docs/resources/vpc_eip)、[EIP 服务 Schema](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/service/cloudcontrol/schemas/Volcengine_VPC_EIP.json) 和 [Provider CRUD 实现](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/generic/resource.go)。实际二进制仅注册一个 EIP 管理资源 `volcenginecc_vpc_eip`；未发现独立 EIP 关联资源。

| Core 能力 | 真实 Schema / 实现 | S01 资源归属与结论 |
|---|---|---|
| 创建普通 EIP | `billing_type` Required，业务计费映射 2/3；`bandwidth`、`isp`、`project_name`、`name`、`tags` Optional+Computed；Create 权限含 AllocateEipAddress | 仅 `volcenginecc_vpc_eip.this[key]`；BGP、默认防护、自动分配、按量。无 ECS 写入 |
| 绑定 | `instance_type`、`instance_id`、`private_ip_address` Optional+Computed，不在 create-only 列表；Update 权限含 AssociateEipAddress；源码以已有 ID 发起 UpdateResource | `allocate` 和 `bind` 沿用同一 EIP 地址，后者原地更新；EcsInstance 使用原 ECS ID，NetworkInterface 需外部核验归属。普通绑定省略只写 DirectMode |
| 读取及列举 | `id`、`allocation_id`、`eip_address`、`status` Computed；GetResource 读取字段；二进制有单个和列表查询 `volcenginecc_vpc_eip` / `volcenginecc_vpc_eips` | Module 输出 State 结果，不引入 data source。绑定完成以独立查询回读为准，同时确认原 ECS 未被改写 |
| 解绑和释放 | Delete 经 Cloud Control DeleteResource；服务 Schema 声明 DescribeEipAddressAttributes、DisassociateEipAddress、ReleaseEipAddress | 原生删除路径覆盖解绑、释放；实际执行顺序、已绑定删除、最终无计费残留仍待云端证据 |
| 失败重试 | Create 在任务成功后才写 ID；Update 取已有 State ID，失败返回 error，不启动 Create | 先分配并核对 State，再绑定。禁止将带绑定参数的 Create 当正常入口。已记录 ID 的绑定失败从同栈重试；分配结果不确定时先对账 |

`ProjectName`、`ISP` 属于服务 create-only；冻结在初次运行。`DirectMode` 为云端只写，省略以使用普通绑定。未配置的 Optional+Computed 字段可能由云端补齐；非空标签完整传入 key/value，空标签省略。Read 对绑定字段空值的归一、项目实际行为、标签回读和正常二次 Plan 均不能从静态 Plan 推断。Provider 的通用 Create 源码还存在同步 `SUCCESS` 路径未给 `event` 赋值便使用其 `Identifier` 的风险；当前未证实 EIP 的 Create 会返回该路径，真实分配需记录任务及 ID，异常时先对账，不盲目重跑。

## 状态与证据

| 门禁 | 状态 | 通过证据 |
|---|---|---|
| 原规则和 Schema | 只读 | 与需求包 `source-manifest.json` 指纹一致；合成关系验证不等于真实采集 |
| Provider 原生能力 | 已核对 Schema、文档和源码 | 现有证据支持生成 Module；未发现必须接管原 ECS 或缺失核心字段 |
| 离线静态 | `static-validated` | Terraform 1.5.7：四个 root 的 fmt、init、validate 和隔离网络 Plan；检查 2/1/0 创建、原地绑定、部分重试、二次无变化、清理和非法输入。OPA 严格检查与合成复审通过；六份 README 的结构和概述长度通过 |
| Deploy 接入 | `deployment-pending` | 真实执行身份、账号/地域/项目核验、事件参数映射、阶段编排、持久 State 路由、计划校验及复审触发分别有证据 |
| 真实分配 / 绑定 | 未执行 | 原 ECS 不进入 Terraform 写计划；0→补 2、1→补 1；现有 ≥2 不创建；两个 EIP 指向不同已准备私网 IPv4；按 ID 逐一回读 |
| 重试 / 幂等 | 未执行 | 部分绑定失败后原地重试；已有分配 ID 不变；二次正常 Plan 退出码 0；重复事件保留原栈和冻结映射 |
| ECS 关系及复审 | 未验证 | 从原 ECS 重新采集至少两个不同有效 EIP ID，包含本次新增的全部 ID；同一发布规则版本或原始快照通过。只出现 ENI 关系判失败 |
| 清理 | 未执行 | 同一 State 仅删除新 EIP。确认原生先解绑再释放，最终 State 无本栈 EIP、云端无残留计费，原 ECS 与既有资源保留 |
| 发布 | 未执行 | 不建远程仓、不推送、不打 Tag、不发布 Registry |

每次授权验收记录运行时间、地域、Terraform/Provider/代码和规则版本、State 路由或 Run ID、脱敏分配和绑定证据、二次 Plan 退出码、Config 采集时间、清理结果。具体执行见[生命周期 fixture](../tests/lifecycle/README.md)。
