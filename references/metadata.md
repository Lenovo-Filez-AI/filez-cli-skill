# Filez 的 CCP 文件目录查询

默认读取根目录：

```bash
"${FILEZ_CLI}" ccp metadata --path / --limit 100 --offset 0
```

仅 Windows Git Bash／MSYS 调用原生 EXE 时，使用下例；`SKILL_DIR` 和 `FILEZ_CLI` 使用已确认的 `C:/...` 本地绝对路径。`--path /` 是远端 Filez 路径，不能改成本地 Windows 路径。macOS 使用上面的原示例；原生 PowerShell／CMD 不套用本条或 Bash 语法。详见 references/runtime.md。

```bash
MSYS_NO_PATHCONV=1 "${FILEZ_CLI}" ccp metadata --path / --limit 100 --offset 0
```

常用参数：

```text
--path <PATH>             目录路径，默认 /
--path-type <self|ent>     可选；未指定时普通查询默认企业空间 ent
--limit <N>               可选每页数量；普通查询当前默认 50，实际限制以服务端为准
--offset <N>              可选分页偏移，默认 0
--include-deleted         包含已删除对象（开关）
--list [true|false]       列目录（默认 true；查单个节点可设 false）
--neid <ID>               可选节点 ID
--nsid <ID>               可选命名空间 ID
--extra-metadata          附加额外元数据
```

普通目录查询每次只读取一页。响应的目录项位于 `entries` 数组，使用 `has_more` 判断后续页；下一页保持目录和空间不变，将 `offset` 加上实际返回条目数。没有 `total_size` 时不要猜测总数；`has_more: true` 但没有条目时停止并报告异常，避免空转请求。

查询单个节点时使用 `--list false --path /文件`，已知节点 ID 时使用 `--list false --neid ID --nsid ID`。路径与节点 ID 二选一，不要同时提供。普通查询未指定时默认企业空间 `ent`，个人空间必须显式传 `--path-type self`，不因失败自动换空间。

高级参数只在用户需要时使用：`--include-deleted`、`--extra-metadata`、按 ID 列目录或单节点 ID 查询缺少 `--nsid` 时，必须显式提供 `--path-type`。这些查询的目录项可能位于 `content` 数组；按实际返回的条目、`total_size` 和 `offset` 处理，不假定所有响应都有相同结构或总数。

面向用户只展示实际存在的名称、文件/目录类型、大小、路径和更新时间，不展示原始敏感字段。CLI 不自动重试；Agent 根据实际错误判断下一步。
