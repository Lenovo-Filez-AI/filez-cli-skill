# CCP 文件内容读取

`ccp read-file` 读取文件的提取正文。先按 references/runtime.md 完成 CLI 安装和版本验证，并按 references/auth.md 确认登录状态；登录凭据由 CLI 管理，不要读取凭据文件或手工处理认证。需要保存原始 PDF、Office 等文件时使用 `file-download`。

当前支持 pdf,doc,docx,txt,ppt,pptx,xlsx 七类格式，其余格式全文能力未开放，读取将返回空内容并附带 `content_hint` 提示。xls、md、图片等尚未开放全文提取；支持范围内的加密/图片型文档也可能未提取出明文。

先用 `metadata` 确认目标是文件，以及所属的个人/企业空间。使用完整路径或 `neid` 二选一；不要根据文件名猜节点 ID。`--path-type self` 为个人空间，`--path-type ent` 为企业空间。普通查询未指定空间时默认 `ent`；后续页保持同一文件与空间。admin 账号可能没有个人空间，不要自动尝试个人空间。

按路径读取第一页：

```bash
"${FILEZ_CLI}" ccp read-file \
  --path-type ent --path "/企业目录/报告.pdf" --limit 1000
```

仅 Windows Git Bash／MSYS 调用原生 EXE 时，第一页和后续页都必须在上述调用前加 `MSYS_NO_PATHCONV=1`；`SKILL_DIR` 和 `FILEZ_CLI` 使用已确认的 `C:/...` 本地绝对路径，`--path` 仍是 `/...` 的远端 Filez 路径。macOS 使用本文原示例；原生 PowerShell／CMD 不套用本条或 Bash 语法。详见 references/runtime.md。Windows Git Bash／MSYS 第一页示例：

```bash
MSYS_NO_PATHCONV=1 "${FILEZ_CLI}" ccp read-file \
  --path-type ent --path "/企业目录/报告.pdf" --limit 1000
```

已经用 `metadata` 确认节点 ID 时，可把 `--path` 替换为 `--neid "文件节点ID" --nsid "命名空间ID"`；按节点 ID 读取时，两者必须同时提供。按路径读取可不手填 nsid，由路径定位结果取得；定位结果缺少或与显式指定的 nsid 不一致时停止，不猜测命名空间。

| 参数/响应字段 | 含义 |
| --- | --- |
| `--nsid` | 正整数命名空间 ID；使用 `--neid` 时必填，使用 `--path` 时可从路径定位结果取得。ID 必须来自实际目录/搜索结果，不猜测 |
| `--limit` / `limit` | 可选正文长度上限；未指定时当前默认 65536，显式提供时必须大于零；示例 1000 不是 CLI 默认值；具体长度单位由服务端定义，与目录条目数、文件字节数无关 |
| 退出码 | 0 表示成功；结果不保证包含 `status: 200`。请求失败、业务错误或无效响应均非零退出 |
| `neid`、`nsid`、`path_type` | 文件节点及空间信息 |
| `file_name`、`file_size` | 文件名与原文件字节大小 |
| `content` | 当前页正文字符串；保留服务端返回的换行、空格和编码文本，不保证是完整正文 |
| `content_hint` | 服务端提供的提取提示，可能不返回；空正文时优先查看并按原文报告，不把提示当作正文，也不自行改写原因 |
| `has_more` | `true` 表示还有正文未读取；`false` 表示已到末尾 |
| `next_cursor` | 下一页的原样游标；仅在 `has_more: true` 时继续请求 |

需要继续读取时，优先使用已确认的 `--neid` 和 `--nsid`，避免重复路径定位。每页都必须携带同一组文件/命名空间 ID，保持 `path_type` 和 `limit` 不变，把上一响应的 `next_cursor` **原样**传给 `--cursor`：

```bash
"${FILEZ_CLI}" ccp read-file \
  --path-type ent --neid "文件节点ID" --nsid "命名空间ID" --limit 1000 --cursor "上一响应的next_cursor"
```

游标是不透明字符串，可能包含特殊字符；必须作为一个完整参数正确引用，不得解码、修剪、拆分或自行生成。不要复用其他文件的游标。CLI 每次只读取一页，不自动遍历整个文件；按用户任务范围决定是否继续。用户要求完整阅读或总结时，读取至 `has_more: false`，再根据完整内容回答；若尚未读取完，明确说明当前覆盖范围。

`content` 可能是被分页截断的 JSON 编码文本，例如第一页以 `["` 开头，后续页继续前一页的片段。CLI 保留原始字符串；**不要对每页独立执行 JSON 数组解析**。需要拼接时，先解析每个 CLI 响应的外层 JSON，再按顺序连接其 `content` 字符串，不额外插入换行或删除空格。仅当拼接后的完整字符串确实是合法 JSON 时，才按其实际结构进一步解析。

空正文时优先查看 `content_hint`，有提示则按原文报告；未提供提示时不自行编造提取失败原因。服务端成功返回空正文和提示仍是成功响应（退出码 0），仅表示提取结果为空，不据此断言原文件为空或完整内容已读到。不要把提示拼进正文或当作文件内容进行总结。用户需要原始内容时，按用户要求使用 `file-download`。

如果游标重复、`has_more: true` 却没有有效 `next_cursor`，或服务端拒绝游标，停止该分页流程并报告实际错误；不要用重启 SSO 或猜测分页参数替代诊断。文件不存在、没有读取权限或其他调用失败时，保留服务端实际错误文案并报告，不把失败报告成空文件。HTTP 404 保留 404；其他错误保留实际错误码和必要信息，不擅自改为下载解析或重复请求。
