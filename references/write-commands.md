# 写操作命令

先读取 references/runtime.md 与 references/auth.md。下表为追加到 `"${FILEZ_CLI}" ccp` 后的参数片段。仅 Windows Git Bash／MSYS 调用原生 EXE 时再加 `MSYS_NO_PATHCONV=1`；macOS、原生 PowerShell／CMD 不套用本条。

只在用户要求时执行，目标 ID 必须来自实际返回。执行前核对变更影响，不依赖未确认的默认设置推断安全性。

`file-delete`、`file-rename`、`file-copy`、`file-move` 的 `--confirm` 只接受小写 `yes` / `no`。显式 `--confirm no` 会在本地取消，退出码为 1，不认证、不发请求；非法值或空值报参数错误。未传时保持原有行为，不等于取消，也不替代执行前向用户确认。`yes` 不保证覆盖同名冲突或忽略共享风险。收到取消结果后，不得擅自移除 `--confirm no`、改成 yes 或换命令重试，须等用户重新授权。

| 命令 | 行为与边界 |
| --- | --- |
| `create-folder --path /目标/目录 --path-type ent` | 空间必填；可自动创建缺失父目录，不额外检查父目录是否存在。同名行为交服务端处理 |
| `file-copy --from-path /源 --to-path /目标目录 --to-path-type ent` | 源空间可通过 `--from-path-type` 指定，否则默认企业空间 ent；目标空间必填。源也可用 `--from-neid`（别名 `--from-neids`，逗号分隔批量 ID）/ `--from-nsid`，目标可用 `--to-neid` / `--to-nsid` |
| `file-move --from-path /源 --to-path /目标目录 --to-path-type ent` | 同复制参数；移动后以实际返回/查询到的新路径和 ID 为准，不猜测原 ID 永远不变 |
| `file-delete --neid ID --nsid ID` | 支持重复 `--neid` 或 `--neids ID1,ID2`；也可 `--path /文件 --path-type ent`。移入回收站，并连带删除共享副本。执行前明确告知影响并获得确认；不传 `--ignore-share` 不代表保护共享副本 |
| `create-delivery --neid ID --mode rp --expiration YYYY-MM-DD` | 必填 `--expiration YYYY-MM-DD`，以用户确认的到期日期替换占位符，不自动补默认日期。可选 `--nsid`、`--delivery-password`（别名 `--password`）、`--dl-limit`（别名 `--limited-download`）、`--description`；也可按路径定位。普通 rp 不要求登录，mode 含 e 时要求登录验证。创建前确认访问范围、权限和有效期，不能擅自开放分享 |
| `delivery-delete --codes CODE1,CODE2` | 撤销自己创建的外链，使访问者无法再访问；不删除文件。code 必须来自实际建链/列表结果，不是文件 neid |

返回中的 `accepted`、`partial_conflict`、`warning` 分别表示已受理、部分冲突或警告，不能一概报告为全部完成。CLI 不自动复查、轮询、重试或补偿；Agent 按任务需要决定是否做一次只读复查，不可无条件重发写命令。失败时报告实际错误，不擅自换参数或其他方式再次执行。

高级参数仅在用户明确需要时使用，例如建目录的 `--pid` / `--disable-rename`、复制移动的 `--auto-rename` / `--confirm` / `--success-msg`、删除的 `--ignore-share` / `--confirm`、建链的 `--staff-only` / 水印 / 指定访问者。使用这些组合时，建目录、删除和建链须明确 `--path-type`；复制/移动须明确 `--from-path-type` 和 `--to-path-type`。所有建链均须显式确认权限并提供 `--expiration YYYY-MM-DD`，没有默认有效期。不要自动追加、忽略或改写用户参数。


文件恢复、收藏、评论和标签管理本期暂未开放；不尝试接口或绕过限制，不为此重新登录。空间搜索的按标签检索仍可使用。
