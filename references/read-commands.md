# 查询命令

先读取 references/runtime.md 与 references/auth.md。以下片段均追加到 `"${FILEZ_CLI}" ccp` 后执行。仅 Windows Git Bash／MSYS 调用原生 EXE 时再加 `MSYS_NO_PATHCONV=1`，不要用于 macOS 或原生 PowerShell／CMD。

| 命令 | 参数与边界 |
| --- | --- |
| `search-files --query 关键词` | `--path-type self\|ent` 可选，未指定默认 ent；可选 `--search-mode name\|fulltext\|tag`、`--offset N`；未指定时当前默认 name / 0。每页 30 条；需要下一页且 `has_more` 为 true 时，将 offset 增加 30。若连续页面大量重复或没有新条目，停止翻页并说明结果可能不完整。搜索整个所选空间，不支持 `--path` 或目录过滤；不能静默扩大用户要求的范围 |
| `resolve-file --path /文件` | 按路径取得节点和命名空间信息；可选 `--path-type self\|ent`、`--nsid` |
| `file-info --neid ID --nsid ID` | 按节点 ID 查询元数据；nsid 为整数，neid 按返回值原样使用 |
| `user-detail` | 不传 `--slug` 为本人；指定用户信息仍受权限限制 |
| `file-revisions --neid ID` | 可选 `--nsid ID`、`--rev-limit N`（未指定时当前默认 20）；服务端限制返回规模 |
| `file-preview --neid ID --nsid ID` | nsid 为正整数；可选 `--rev`、`--path-type self\|ent`、`--thumbtail [true\|false]`、`--width N`、`--height N`、`--watermark-text 文本`。只取得预览信息，不自动打开页面或下载 |
| `delivery-list` | 可选 `--include-expired [true\|false]`、`--limit N`、`--offset N`；读取已有链接，不创建分享。与交付链接自身授权的 delivery-metadata 等命令不同 |
| `notice-list` | 可选 `--limit N`、`--offset N`；只读通知，不标记已读 |

`search-files` 不支持 `--limit`，不得把用户给出的 `limit=N` 直接拼进命令。“查询 N 条”“前 N 条”表示从搜索结果开头最多取 N 条；“一页 N 条”表示为用户合并成一个 N 条的逻辑页面；`offset:O, limit:N` 表示从第 O 条开始最多取 N 条。把 N 视为最终目标条数，保持服务端顺序，按固定 30 条的物理页面取数并裁剪目标窗口；从非 30 整数倍的 O 开始时，先取不大于 O 的最近一页，再丢弃窗口前的条目。只在 `has_more=true` 且尚未取够时继续，按物理页增加 offset。达到目标时只返回窗口中的 N 条，`has_more=false` 时说明实际数量。若连续页面大量重复、没有新条目、分页信息不可靠或请求失败，立即停止，并用自然语言说明实际取得的数量以及结果可能不完整。

如果仍发生不支持参数或其他 CLI 参数错误，将底层输出仅作为内部诊断；不得向用户直接返回退出码、完整 stderr 或原始参数错误。应说明哪个请求条件不受支持、当前支持的处理方式以及接下来会怎样执行。例如：`search-files` 每页固定返回 30 条，我会自动分页并合并为你需要的 100 条。如果用户要求的目标仍可通过合法分页完成，直接按合法方式继续；只有缺少关键词、空间等必要信息时才向用户询问。若用户明确要求单次服务端请求返回 N 条或原样传递 `limit`，说明当前接口无法做到，不声称已经按该参数执行。

节点 ID 必须来自实际目录/搜索结果，不能猜测。每条命令只读取当前页；分页字段和对象结构按服务端实际返回处理，不能把 `items`、`files` 等字段互相混用或假定所有结果都有总数。存在 `has_more` 时按其判断；服务端未提供可靠分页信息时不要循环探测。

`search-files` 的 `files[].neid` 统一输出为字符串，可原样传给 `read-file --neid` 等命令。不要转成浮点数或 JavaScript Number，以免大整数 ID 丢失精度；`nsid` 和其他数值字段不套用这一规则，按各命令参数要求传递。

空间配额与用量查询暂未开放；不要从用户信息中的账号 ID 推算用量，也不要把字段缺失当作容量为零或改用其他接口绕过限制。

预览地址、分享链接、用户信息属于敏感结果，不粘贴原始响应或向无关方发送。仅按用户目的展示必要字段；是否打开链接由用户意图和运行环境决定。

CLI 不自动重试。401/403/404/429/5xx、参数错误或其他失败应按实际错误码和信息报告，由 Agent 判断下一步；不要把失败当作空列表，也不要因为功能不可用反复登录。


文件恢复、收藏、评论和标签管理本期暂未开放；不尝试接口或绕过限制，不为此重新登录。空间搜索的按标签检索仍可使用。
