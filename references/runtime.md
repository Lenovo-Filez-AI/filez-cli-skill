# Filez CLI 运行环境

每次任务开始前读取本文件。本 Skill 只覆盖 Filez 的 CCP 组件。

DeepSeek Harness 环境固定使用**独立 Skill 模式**：本环境没有 WorkBuddy 连接器，不进入连接器模式，也不尝试 `command -v filez-wb-cli` 之类的全局入口。同一任务固定使用同一个 CLI 入口，不因认证失败改换安装方式。

## 独立 Skill 模式（DeepSeek Harness 唯一模式）

运行 `scripts/bootstrap-cli.sh` 安装与校验，需要当前环境已有 Node.js 20+ 与 npm。`${SKILL_DIR}` 是当前 `SKILL.md` 所在目录的绝对路径，即 skill 加载结果中的 `Base directory for this skill`；安装到 `${SKILL_DIR}/.cli`，不修改凭据位置。缺少运行时则报告前置条件，不自行安装 Node/npm，不切换 WSL。macOS 补充说明见 references/install-macos.md。

```sh
SKILL_DIR=<skill 基目录>
FILEZ_CLI=$(sh "${SKILL_DIR}/scripts/bootstrap-cli.sh")
"${FILEZ_CLI}" --version
```

后续命令统一为 `"${FILEZ_CLI}" ccp <command>`。默认凭据位于 CLI 自己管理的用户目录，不依赖 Skill 或 npm 安装目录。管理员若配置了 `FILEZ_TOKEN_FILE`，所有调用必须继承同一配置；不要读取、复制或清理凭据文件。

安装完可用 `"${FILEZ_CLI}" ccp status --help` 验证启动；这不是登录状态检查。认证检查与无头环境准备见 references/auth.md。

脚本要求最低兼容稳定版本 0.2.16，首次安装、版本过低或修复时使用 `@latest`，禁用安装生命周期脚本并保留平台依赖。已安装版本通过校验时，最多每 4 小时查询一次 npm `latest`，仅发现更新版本才安装查询到的精确版本，不降级；查询失败时继续使用已校验的本地版本，退避 1 小时。并发调用由脚本串行处理，不复制或改写脚本内容。

仅用户明确要求立即检查更新时设置 `FILEZ_FORCE_UPDATE=1`。安装失败立即停止，不运行残留旧文件，不切换来源。不同命令会话不保证保留变量，每次重新设置 `FILEZ_CLI`。后续直接调用输出的原生程序，不通过 `npx` 重复安装，也不自行全局安装。

## Windows Git Bash／MSYS

所有远端路径保持 `/目录/文件`。本地绝对路径使用带引号的 `C:/...`。

1. 当 `uname -s` 为 `MINGW*` / `MSYS*`，调用原生 EXE 时每次加 `MSYS_NO_PATHCONV=1`，包括版本、status、auth 和业务命令；只对本次调用设置。
2. 不依赖 `/c/...` 或 `/tmp/...` 的自动转换，不切换 WSL。原生 PowerShell／CMD 不套用 Bash 的环境变量语法。

```bash
MSYS_NO_PATHCONV=1 "${FILEZ_CLI}" ccp metadata --path / --limit 100
```

Linux 静态程序需要系统可信 CA 证书。
