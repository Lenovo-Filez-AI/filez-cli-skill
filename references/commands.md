# CCP 命令参考

所有命令都调用 references/runtime.md 中按平台安装并验证过的 `"${FILEZ_CLI}"`，前缀为 `ccp`。DeepSeek Harness 的每次 bash 调用都是独立 shell，实际执行表中命令时统一使用 `"${FILEZ_CLI}" ccp ...`；每次重新确定 `FILEZ_CLI`。缺少参数时运行对应命令的 `--help`，不要猜测选项名。CLI 的长选项使用连字符，例如 `--path-type`，不是旧版的 `--path_type`。

仅 Windows Git Bash／MSYS 调用原生 EXE 时，遵守 references/runtime.md 的限定规则：每次在上述前缀前加 `MSYS_NO_PATHCONV=1`；远端 Filez 路径保留 `/...`，传给原生程序的本地路径使用带引号的 `C:/...` 绝对路径。macOS 保留原前缀；原生 PowerShell／CMD 不套用本条或 Bash 语法。

| 用途 | 命令与主要参数 |
| --- | --- |
| SSO 登录、状态、退出 | `auth`、`status`、`unauth` |
| 目录/文件元数据 | `metadata --path / --limit 100 --offset 0`；单节点使用 `--list false --neid ID --nsid ID` |
| 文件正文读取 | `read-file --path /文件 --path-type ent --limit 1000`，或 `--neid ID --nsid ID`（两者必填）；下一页保持同一组 ID 并加 `--cursor 上次的next_cursor`，见[读取参考](read-file.md) |
| 空间搜索 | `search-files --query 关键词 --path-type ent --search-mode name --offset 0`；不支持目录范围 |
| 路径定位/直接元数据 | `resolve-file --path /文件`（可选空间/nsid）；`file-info --neid ID --nsid ID` |
| 用户信息 | `user-detail`（可选 `--slug 用户标识`） |
| 文件版本和预览 | `file-revisions --neid ID`；`file-preview --neid ID --nsid ID` |
| 已有外链列表 | `delivery-list --limit 20 --offset 0`；包含已过期链接加 `--include-expired` |
| 通知 | `notice-list --limit 20 --offset 0` |
| 管理日志 | `admin-log --from-date YYYY-MM-DD --to-date YYYY-MM-DD`，需账号权限 |
| 文件上传/下载 | `file-upload --path /目录 --path-type ent --file 本地文件`；`file-download --path /文件 --path-type ent --save-path 新的本地文件`，或按 `--neid ID --nsid ID` 下载 |
| 文件删除/移动/复制/改名 | `file-delete --path /文件 --path-type ent`（会连带删除共享副本）；`file-move --from-path /文件 --to-path /目录 --to-path-type ent`；`file-copy --from-path /文件 --to-path /目录 --to-path-type ent`；`file-rename --path /文件 --path-type ent --file-name 新名` |
| 创建目录/Office 文件 | `create-folder --path /新目录 --path-type ent`（支持缺失父目录自动创建）；`create-file --path /新文件.docx --path-type ent`（仅 docx/pptx/xlsx） |
| 创建交付链接 | `create-delivery --path /文件 --expiration YYYY-MM-DD`；到期日期必填，以用户确认的日期替换占位符；具体权限参数见 `--help` |
| 撤销分享 | `delivery-delete --codes CODE1,CODE2`；参数和影响见 references/write-commands.md |
| 交付链接内读取/上传/下载 | `delivery-metadata --link URL --path /`；`delivery-upload --link URL --path / --file 本地文件`；`delivery-download --link URL --path /文件 --save-path 本地文件` |

各命令统一由 CLI 处理登录，不需要手工传入凭据。`delivery-metadata` / `delivery-upload` / `delivery-download` 使用用户指定的交付链接；`delivery-list/delete` 需当前账号登录。空间、权限、有效期及分页按对应命令参考确认，不因失败切换空间、放宽访问范围或重复执行。认证故障见[认证流程](auth.md)，目录字段见[元数据参考](metadata.md)，查询参数见[查询参考](read-commands.md)，写操作见[写操作参考](write-commands.md)和[文件操作规范](file-operations.md)。

知识库列表与知识库问答暂未开放。遇到相关需求应明确告知当前不可用，不尝试接口、不反复登录，也不通过其他命令绕过限制；文件搜索、正文读取与预览不受影响。

空间配额与用量查询暂未开放，不能回答剩余空间或把缺失值当作零；不要尝试其他接口或要求用户反复登录。

使用当前已配置的服务地址。只有用户明确要求切换环境时，才通过命令帮助确认配置方式；不要自行更换地址、关闭安全校验或手工构造认证请求。


文件恢复、收藏、评论和标签管理本期暂未开放；不尝试接口或绕过限制，不为此重新登录。空间搜索的按标签检索仍可使用。
