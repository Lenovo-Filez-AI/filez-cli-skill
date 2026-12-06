---
name: filezcli-enterprise
description: Filez 企业网盘 CLI 套件，覆盖全文检索、目录浏览、云端阅读、下载、上传、重命名、移动/复制、分享链接。当用户要搜索网盘文件、浏览目录、读取或总结网盘文档、上传下载、归档整理、生成分享链接时使用；提到 Filez、企业网盘、个人空间或 ccp 命令时也应使用。
version: 0.2.16
author: filez
---

# Filez 企业网盘套件

用自然语言查找、阅读和整理网盘资料，完成文件上传下载、归档管理与链接交付。

| 使用信息 | 说明 |
| --- | --- |
| 适用场景 | 日常资料检索、项目归档、文件管理和对外交付 |
| 支持系统 | Windows x64、Linux x64、macOS Intel / Apple Silicon |
| 使用条件 | 完成 Filez 登录，并具备目标空间的访问权限 |
| 能力范围 | 以当前账号权限和服务端配置为准 |

## 运行环境（DeepSeek Harness）

- 本 skill 以独立 Skill 模式运行。DeepSeek Harness 没有 WorkBuddy 连接器，因此不进入连接器模式，直接使用包内 `scripts/bootstrap-cli.sh` 安装与校验 CLI。
- 技能基目录由 skill 加载结果中的 `Base directory for this skill` 给出，即后文的 `SKILL_DIR`；`references/` 与 `scripts/` 都按该目录解析。
- 需要长时间等待的操作（如首次 `ccp auth`）必须放在同一个可持续等待的 bash 会话里执行；超时较长时使用后台任务，并继续等待同一个进程，不要重复发起。

## 按需执行

每次任务开始前，必须先读取 references/runtime.md，按当前使用模式完成 CLI 定位与版本验证。

独立模式运行包内 `scripts/bootstrap-cli.sh` 安装与更新。具体流程见 references/runtime.md，macOS 补充说明见 references/install-macos.md。

| 用户需求 | 必须读取 |
| --- | --- |
| 登录或检查认证状态 | references/auth.md |
| 浏览目录、查询文件或确认元数据 | references/metadata.md |
| 阅读、摘取或总结文件正文 | references/read-file.md |
| 搜索文件、查看用户/版本/预览/通知/已有外链 | references/read-commands.md、references/commands.md |
| 撤销外链 | references/write-commands.md、references/file-operations.md |
| 上传、下载及其他文件或交付操作 | references/file-operations.md、references/commands.md |
| 查看场景示例和结果格式 | references/use-cases.md |

只加载当前任务需要的参考文件，并严格遵循其中的命令前缀、平台限制、认证流程和分页规则；不得猜测参数或绕过验证步骤。

## 安全边界

- 知识库列表与知识库问答暂未开放，不尝试相关接口或绕过限制；文件搜索、正文读取和总结仍可按现有命令执行。
- 空间配额与用量查询暂未开放；明确告知当前不可用，不把缺失字段解释为零，不通过其他接口绕过限制，也不反复登录。
- 文件恢复、收藏、评论和标签管理本期暂未开放；遇到相关需求应告知当前不可用，不尝试其他命令或接口绕过限制，不反复登录。按标签搜索文件仍可使用空间搜索。
- 仅在用户明确要求时执行会改变文件、目录或共享状态的操作。
- 删除、覆盖或对外分享前，必须核对目标和影响，不得自行扩大操作范围。
- 不得读取、输出、复制或手工修改认证凭据；不得向无关方发送敏感链接或密码。
- 只有操作实际成功并完成必要复查后才能报告完成。CLI 不自动重试业务请求；Agent 应根据实际错误判断下一步，不能无条件重复请求或反复 SSO。面向用户说明操作结果、影响和必要的错误信息，不复述内部实现或粘贴大段原始响应。


## 独立 Skill 的 CLI 安装与校验

Linux x64、Windows x64 和 macOS x64/arm64 使用 npm 包 `@filez/filez-wb-cli`，最低兼容稳定版本为 0.2.16，推荐最新版。需要当前环境已有 Node.js 20+ 和 npm；缺失时报告前置条件，不自行安装运行时或切换到 WSL。

仅独立 Skill 模式按 references/runtime.md 确定 `SKILL_DIR`，执行 `FILEZ_CLI=$(sh "${SKILL_DIR}/scripts/bootstrap-cli.sh")`。脚本首次安装或修复时使用 `@latest`，之后最多每 4 小时检查一次更新；输出校验后的原生程序绝对路径。仅用户明确要求立即检查更新时设置 `FILEZ_FORCE_UPDATE=1`。安装失败则停止，不运行残留程序或切换来源。
