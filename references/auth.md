# Filez 登录与认证状态

登录状态由 CLI 管理，不读取、输出、复制或手工修改凭据。

## 连接器模式（WorkBuddy 专用，DeepSeek Harness 不适用）

DeepSeek Harness 没有连接器，直接跳到下文「独立模式」。连接器模式仅用于 WorkBuddy：首次连接、安装、登录和退出由 WorkBuddy 连接器管理。业务使用与连接器相同的 CLI 默认凭据位置；不要设置另一份凭据路径，不要从网页登录状态推断 CLI 已登录。

任务开始时检查本地凭据：

```bash
if "${FILEZ_CLI}" ccp status --readiness-only; then
  :
else
  FILEZ_STATUS_EXIT=$?
  printf 'Filez 凭据检查未通过，退出码=%s；请读取上方 JSON\n' "$FILEZ_STATUS_EXIT" >&2
  exit "$FILEZ_STATUS_EXIT"
fi
```

Windows Git Bash／MSYS 调用原生 EXE 时加 `MSYS_NO_PATHCONV=1`。

- `ready: true`：可以尝试业务命令；`remoteVerified: false` 表示尚未联网核验，不向用户声称已通过远端验证。
- `credentialState: refresh_required`：后续业务请求会先尝试刷新，不因此重新登录。
- `missing_token`、`token_expired` 或 `invalid_credentials`：停止业务；DeepSeek Harness 中按下文「独立模式」发起一次 `ccp auth`，由用户在浏览器完成授权后再继续。
- 凭据读取、配置错误：报告错误，不清理或替换文件，不探测凭据内容。

`ccp status` 不带选项时联网检查当前访问凭据，最长约 8 秒；检查本身不会刷新或保存凭据。退出码 `0` 表示联网验证通过；`3` 表示未通过检查，必须继续读取 JSON 的 `reason` / `message`；`1` 为运行错误，`2` 为参数错误。`refresh_required` 不表示必须重新登录；网络故障也不应触发 SSO。状态检查和登录必须分开执行；不要使用 `status && auth` 或 `|| true`。

实际业务请求失败后如实报告：明确的认证失效才引导重新授权；403 权限不足、404、429 限流、5xx 或网络错误不触发反复登录。429 后停止后续调用。CLI 不自动重试业务请求。

## 独立模式登录与认证恢复（DeepSeek Harness 使用本节）

按 runtime.md 的独立安装流程取得 `FILEZ_CLI`。业务命令明确返回认证失效（如 HTTP 401）且需要重新授权时，复用同一个 CLI 的下方登录命令一次。不重装 CLI、不改凭据位置。授权成功前停止业务，之后由 Agent 根据原任务决定是否继续。

```bash
FILEZ_AUTH_TIMEOUT_SECS=270 "${FILEZ_CLI}" ccp auth
```

Windows Git Bash／MSYS 调用原生 EXE 时使用：

```bash
MSYS_NO_PATHCONV=1 FILEZ_AUTH_TIMEOUT_SECS=270 "${FILEZ_CLI}" ccp auth
```

1. 认证必须在可持续等待的命令会话中运行。DeepSeek Harness 中优先使用带较大 `timeoutMs` 的 bash 调用；超过超时上限时改用后台任务，读取其输出拿到授权链接，并始终等待同一个后台任务，不要重新发起认证。不得使用 `&`、`nohup`、`Start-Job` 或脱离原会话的终端。
2. CLI 输出完整授权链接后立即展示给用户，由用户在运行 CLI 的同一台电脑的系统默认浏览器中完成 SSO。普通 Skill 不假设内置浏览器与命令环境共享网络，不重复启动浏览器，不将页面已打开当作登录成功。
3. 同一链接仅对应当前登录进程；浏览器自动打开被阻止时仍使用原链接，不创建新授权。回调地址 `127.0.0.1` 必须能够访问正在等待的 CLI。连接失败或端口不通不能判为认证成功。
4. 用户完成授权后继续等待原进程；只有进程成功退出才报告登录成功。需要联网核验时再执行 `ccp status`。登录被拒绝或超时后停止，旧 URL 已失效；只有用户明确要求重新认证时才能新建进程。

## 无头任务与评测

评测准备阶段应由测试人员在评测使用的同一执行环境、同一系统用户下完成一次登录。随后用 `status --readiness-only` 检查凭据就绪，再用 `status` 核验当前访问凭据；准备完成后才开始业务评测。测试数据、登录环境和账号访问权限由评测方提供。

纯无头环境若没有现成登录态，且用户浏览器无法访问 CLI 的本机回调，首次登录前置条件不满足。停止并说明需要先完成登录，不发起循环认证，不把未执行搜索写成未找到文件，也不交付伪造的空清单。已有凭据的无头任务直接复用，由 CLI 在业务请求前处理必要刷新。

默认凭据由 CLI 保存在用户目录的 `.filez-wb-cli/tokens.json`，跨重启复用。不要修改 `HOME`、`USERPROFILE`，不要删除、移动、备份或复制 `tokens.json`。若部署方明确配置了 `FILEZ_TOKEN_FILE`，认证、状态、登出和业务调用必须继承同一个设置；Agent 不自行更换。历史 Skill 的 `.state` 不自动迁移，缺少默认登录态时通过正常流程重新授权。

`unauth` / `logout` 清理本地凭据，并尝试撤销远端凭据；结果中的 `localCleared` 和 `remoteRevocation` 分别报告两者。远端撤销无法确认时会返回失败，保留真实错误，不把它描述为已完成远端撤销。
