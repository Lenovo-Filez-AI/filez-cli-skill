# CCP 文件操作规范

以下命令名仅描述业务子命令；实际执行时必须使用完整形式 `"${FILEZ_CLI}" ccp <command>`。

仅 Windows Git Bash／MSYS 调用原生 EXE 时，每次在上述前缀前加 `MSYS_NO_PATHCONV=1`。Filez 的远端路径仍用 `/目录/文件`；`SKILL_DIR`、`FILEZ_CLI`、凭据路径及 `--file`、`--save-path` 使用带引号的 Windows 本地绝对路径，例如 `--file "C:/Users/用户名/Documents/报告.pdf"`，不能依赖 `/c/...` 或 `/tmp/...` 的自动转换。macOS 保持原调用和本地路径习惯；原生 PowerShell／CMD 不套用本条或 Bash 语法。详见 references/runtime.md。

- 上传前确认源文件存在、目标目录与个人/企业空间。`file-upload --path /目标目录 --path-type ent --file 本地文件`：`--path` 仍是目录，使用本地文件名或 `--file-name` 指定保存名称。空间必填；用户未指定空间或目录时先询问，不自动创建个人空间 `/Filez助手` 或失败后换目录。如有同名文件，先告知用户并确认处理方式，不擅自覆盖或改名。
- 下载先用 `metadata` 核实节点；`file-download --path /文件 --path-type ent --save-path 新的本地路径`，或 `--neid ID --nsid ID`（此时无需空间）；可选 `--rev` 下载指定历史版本。下载由 CLI 完成，不手工获取或拼接下载凭据。普通下载要求本地目标不存在；所有下载都应使用新的保存路径，防止覆盖文件或写入符号链接，父目录可自动创建。断流时可能留下不完整文件，报告错误，不将其当成功；不要自行覆盖或重试。目标已存在时，先停止并确认新的保存路径。
- 普通 `file-delete` 会连带删除共享副本；执行前告知影响并确认。不要自动追加 `--ignore-share` 或 `--confirm` 改变操作行为。删除、重命名、复制、移动若显式传 `--confirm no` 会本地取消，不发请求；不得擅自移除该参数或改成 yes 重试。`accepted` / 异步状态只代表已受理，按任务需要只读复查后再报告完成。具体写命令见 references/write-commands.md。
- `file-move` / `file-copy` 的源必须是文件或目录，目标应是已存在的目标目录；先核实两个路径。`file-rename` 仅设置新文件名，不应自行改变路径。
- `create-folder --path /新目录 --path-type ent` 可自动创建缺失父目录；空间必填，不额外加存在性预检查。`create-file` 目前仅支持 docx/pptx/xlsx，需明确目标空间。普通 `create-delivery` 的 rp 模式不要求登录；所有建链必须显式提供 `--expiration YYYY-MM-DD`，不自动补日期；创建前明确确认目标、访问范围、权限和有效期，不能假定分享仅登录可见。
- `delivery-upload` 仅上传到用户指定的交付链接与路径，不要转存到别处。交付链接或密码按敏感凭据处理。

只使用用户任务需要的命令与参数，遇到下载不可用、参数被拒或权限错误时如实反馈；不要擅自改参数、换空间、关闭安全校验或改用公开外链。
