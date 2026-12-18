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
- `missing_token`、`token_expired` 或 `invalid_credentials`：停止业务；DeepSeek Harness 中按下文「独立模式」根据环境选择桌面登录或设备码登录，由用户在浏览器完成授权后再继续。
- 凭据读取、配置错误：报告错误，不清理或替换文件，不探测凭据内容。

`ccp status` 不带选项时联网检查当前访问凭据，最长约 8 秒；检查本身不会刷新或保存凭据。退出码 `0` 表示联网验证通过；`3` 表示未通过检查，必须继续读取 JSON 的 `reason` / `message`；`1` 为运行错误，`2` 为参数错误。`refresh_required` 不表示必须重新登录；网络故障也不应触发 SSO。状态检查和登录必须分开执行；不要使用 `status && auth` 或 `|| true`。

实际业务请求失败后如实报告：明确的认证失效才引导重新授权；403 权限不足、404、429 限流、5xx 或网络错误不触发反复登录。429 后停止后续调用。CLI 不自动重试业务请求。

## 独立模式登录与认证恢复（DeepSeek Harness 使用本节）

按 runtime.md 的独立安装流程取得 `FILEZ_CLI`。业务命令明确返回认证失效（如 HTTP 401）且需要重新授权时，复用同一个 CLI 的下方登录命令一次。不重装 CLI、不改凭据位置。授权成功前停止业务，之后由 Agent 根据原任务决定是否继续。下方 `ccp auth` 适用于本机浏览器与 CLI 同机可用的桌面环境；无头或云端环境改用「无头任务与评测」中的 `ccp auth-device` 设备码流程，两者凭据位置相同。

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

评测准备阶段应由测试人员在评测使用的同一执行环境、同一系统用户下完成一次登录（无头环境可用上方设备码流程，由评测人员在任意浏览器完成授权）。随后用 `status --readiness-only` 检查凭据就绪，再用 `status` 核验当前访问凭据；准备完成后才开始业务评测。测试数据、登录环境和账号访问权限由评测方提供。

纯无头或云端环境没有现成登录态、用户浏览器无法访问 CLI 的本机回调，或用户要求使用设备码登录时，使用设备码认证。仅独立 Skill 模式在设备码登录前先执行 `FILEZ_CLI=$(sh "${SKILL_DIR}/scripts/bootstrap-cli.sh" --require-auth-device)`，脚本通过 `ccp auth-device --help` 检查支持情况，缺少命令时立即检查更新。若脚本失败则停止并报告错误。由宿主管理安装时跳过此脚本。随后执行：

1. **只发起一次设备码登录（同步执行，不要使用后台任务工具）：**

```bash
FILEZ_AUTH_TIMEOUT_SECS=270 "${FILEZ_CLI}" ccp auth-device --quick
```

Windows Git Bash／MSYS 在 `"${FILEZ_CLI}"` 前加 `MSYS_NO_PATHCONV=1`。该命令会在数秒内向 stdout 输出 `FILEZ_AUTH_URL=<完整 https 链接>` 与 `FILEZ_USER_CODE=<用户码>`，并在 CLI 内部启动独立的后台轮询进程（持续轮询服务端判断授权是否完成，总等待上限 270 秒，通过后自动保存凭据），随后主命令立即返回。
- 严禁在等待期间重复执行 `ccp auth-device` 或另起登录进程（重复发起会使旧链接失效）。
- 不得使用 `&`、`nohup`、`Start-Job` 或脱离原会话的终端自行后台化。
- 若 CLI 明确报服务端不支持设备码（缺少 `device_authorization_endpoint`），如实报告该前置条件不满足并停止，不回退伪造登录，不发起循环认证，不把未执行搜索写成未找到文件，也不交付伪造的空清单。

2. **在同一条回复里展示链接并立即开始等待（严禁结束回合）：**

拿到 `FILEZ_AUTH_URL` 和 `FILEZ_USER_CODE` 后，**严禁仅输出链接或用户码就结束回合，严禁把“已发起登录”表述为“已登录”**。必须在**同一条助手响应**中同时完成以下两件事（不要先发一条不含工具调用的纯文本消息）：
- **用户可见文本**：原样展示完整 `FILEZ_AUTH_URL` 链接与 `FILEZ_USER_CODE` 用户码，提示用户：“请复制上方链接到自己的浏览器并在 270 秒内完成授权。我正在持续等待认证结果，**无需回复本消息**，授权通过后会自动继续。”不要自动打开链接，也不要停下来等用户发消息。
- **紧接着在同一条响应中发起下方同步等待命令**（每个新 shell 均须沿用本次任务已确认的 `FILEZ_CLI` 绝对路径，不要重新安装或切换入口）：

```bash
for i in 1 2 3 4 5 6 7 8 9 10 11; do
  sleep 5
  if "${FILEZ_CLI}" ccp status --readiness-only >/dev/null 2>&1; then
    if FILEZ_STATUS_OUT=$("${FILEZ_CLI}" ccp status 2>/dev/null); then
      printf '%s\n' "$FILEZ_STATUS_OUT"
      exit 0
    fi
  fi
done
printf '{"status":"pending","authenticated":false}\n'
exit 75
```

Windows Git Bash／MSYS 在两条 `"${FILEZ_CLI}"` 命令前都加 `MSYS_NO_PATHCONV=1`。

3. **设备码登录的完成标准与时间控制：**
- 每轮等待 55 秒（每 5 秒本地只读检查一次凭据是否就绪，真正向服务端轮询设备码由 CLI 后台进程完成），总等待上限覆盖 **270 秒（5 轮 × 55 秒，约 275 秒）**。
- 若等待命令返回退出码 `75`（`status: pending`）且尚未满 **5 轮（覆盖 270 秒上限）**：**严禁结束回合、严禁重新执行 `ccp auth-device`**，必须立即再次执行同一段等待命令继续等待。
- **只有当等待命令返回退出码 `0`，且输出的 `ccp status` 联网核验 JSON 同时包含 `status: valid` 与 `authenticated: true` 时**，才判定登录成功，报告已登录并继续后续业务。仅发起登录、输出链接或本地就绪都不算成功。
- 满 5 轮（超过 270 秒）仍未通过，或用户拒绝、设备码过期时，立即停止等待并结束，如实向用户报告设备码授权超时或未完成、旧链接已失效，不再继续等待，只有用户明确要求重新认证时才再次发起；严禁伪造成功、严禁静默结束、严禁把未执行业务写成空结果。

已有凭据的无头任务直接复用，由 CLI 在业务请求前处理必要刷新。

默认凭据由 CLI 保存在用户目录的 `.filez-wb-cli/tokens.json`，跨重启复用。不要修改 `HOME`、`USERPROFILE`，不要删除、移动、备份或复制 `tokens.json`。若部署方明确配置了 `FILEZ_TOKEN_FILE`，认证、状态、登出和业务调用必须继承同一个设置；Agent 不自行更换。历史 Skill 的 `.state` 不自动迁移，缺少默认登录态时通过正常流程重新授权。

`unauth` / `logout` 清理本地凭据，并尝试撤销远端凭据；结果中的 `localCleared` 和 `remoteRevocation` 分别报告两者。远端撤销无法确认时会返回失败，保留真实错误，不把它描述为已完成远端撤销。
