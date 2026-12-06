# macOS CLI 安装

DeepSeek Harness 没有 WorkBuddy 连接器，固定按独立模式安装：按 references/runtime.md 运行 `scripts/bootstrap-cli.sh`，不自行下载 DMG。

使用 `scripts/bootstrap-cli.sh`，步骤见 references/runtime.md。Intel Mac 与 Apple Silicon 均支持；npm 根据 Node.js 的系统和架构选择对应平台包，Rosetta 下的 x64 Node.js 使用 x64 包。首次安装与更新使用最新版，并检查最低兼容版本及原生程序版本一致性。

凭据由 CLI 保存在用户目录中；不要读取、复制、移动或清理凭据。后续认证见 references/auth.md。
