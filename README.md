# YFY Local MCP — Windows 连接与恢复手册

本仓库保存实际使用的 Desktop Commander 0.3.1（MIT）运行代码快照、依赖及启动脚本。ChatGPT → OpenAI Secure MCP Tunnel → 本地 tunnel-client → Desktop Commander STDIO → Windows。PrivateWebAgent 是另一个独立浏览器执行工程。

## 1. 新电脑安装
安装 Git、Node.js（含 npm），使用有仓库权限的 GitHub 账号：
```powershell
git clone https://github.com/YFmika-dot/YFY-LocalMCP.git D:\development\YFY-LocalMCP
cd D:\development\YFY-LocalMCP
.\Install-LocalMCP.cmd
node --version
npm --version
```
建议采用无空格的工程路径，以兼容历史 Tunnel v0.0.20 的命令解析。实际运行 npm-server/node_modules 下的安装包；upstream-snapshot/ 是运行代码归档。Codex 等本机 STDIO 客户端可直接配置 Run-DesktopCommander-Portable.cmd 或 node.exe 与 npm-server/node_modules/@wonderwhy-er/desktop-commander/dist/index.js 的绝对路径，此模式无需 Tunnel。

## 2. OpenAI 授权
1. 按 [官方 Secure MCP Tunnel 指南](https://developers.openai.com/api/docs/guides/secure-mcp-tunnels) 进入 Platform tunnel settings，创建或复用 Tunnel，取得 Tunnel ID。
2. 确认关联实际使用的 ChatGPT 工作区。创建管理需要 Tunnels Read + Manage，运行及选择需要 Tunnels Read + Use。
3. 在 Platform 创建受限 Tunnel runtime API key。通过本机脚本的隐藏输入框录入。
4. tunnel/start_tunnel.ps1 根据官方 v0.0.20 Windows amd64 release 的固定 SHA-256 安装客户端。首次输入 Tunnel ID 和 runtime key。key 通过 Windows DPAPI 加密存入 %LOCALAPPDATA%\YFYChatTunnelPortable\runtime-key.dpapi。更换 Tunnel 或轮换 key 时先停止便携启动器，再清除该文件并重新输入。

## 3. 直连和代理两种方式

### A. 直接联网（无需 Clash）
只要本机能访问 api.openai.com:443，便可优先尝试直接出站 HTTPS；使用 mTLS 的配置另需 mtls.api.openai.com:443。本地 MCP 由 STDIO 启动。无需公开入站端口或路由器端口转发。
```powershell
Test-NetConnection api.openai.com -Port 443
curl.exe --noproxy "*" --connect-timeout 8 --max-time 15 -o NUL -w "%{http_code}" https://api.openai.com/v1/models
```
HTTP 401 通常表示 API 已可达，Tunnel 实际连通以 Dashboard 和工具调用为准。双击 tunnel/00_DIRECT_START.cmd，清除当前启动进程的代理环境变量，运行通用启动脚本。系统或企业网络自身代理策略仍可能生效。

### B. Clash Verge 或其他 HTTP 代理
开启 Clash Verge，检查 mixed/HTTP port（历史实测 7897）：
```powershell
Test-NetConnection 127.0.0.1 -Port 7897
curl.exe --proxy http://127.0.0.1:7897 --connect-timeout 8 --max-time 15 -o NUL -w "%{http_code}" https://api.openai.com/v1/models
```
双击 tunnel/00_CLASH_7897_START.cmd。脚本设置 TUNNEL_CLIENT_HTTP_PROXY、CONTROL_PLANE_HTTP_PROXY、HARPOON_HTTP_PROXY 与常规 HTTP(S)_PROXY，localhost 保持本地访问。其他 HTTP 代理可修改 PROXY_URL。仅影响启动进程及其子进程。

## 4. ChatGPT 连接验收
1. 选择以上任一启动入口，输入 Tunnel ID 和所需 runtime key，保持窗口运行。
2. 双击 tunnel/02_OPEN_DASHBOARD.cmd，打开 http://127.0.0.1:9937/ui，确认健康、就绪和 MCP channel 状态。
3. 在 ChatGPT Plugins 添加自定义 MCP server，Connection 选 Tunnel，选同一 Tunnel 并配置相应认证，创建自定义插件（自定义名称）。已有插件可复用。
4. 从 ChatGPT 调用安全只读工具（如获取工作目录）。实际成功才算端到端连接完成。

## 5. 故障排查
| 现象 | 检查 |
|---|---|
| 启动失败 | Node/npm、依赖、工程路径 |
| 连接超时 | DNS、TCP 443、网络策略、代理节点 |
| 代理端口失败 | Clash mixed port 是否正确 |
| 401/403 | runtime key、Tunnel ID、权限和工作区关联 |
| 429 | 服务端限流，查看 Dashboard、官方服务状态，退避重试 |
| Dashboard 不可达 | 进程是否运行，9937 是否占用 |
| 插件发现失败 | readiness、MCP channel、工作区关联 |
| 新机 DPAPI 无法解密 | 重新录入 runtime key |
| 同一 Tunnel 多实例 | 恢复时先停止旧实例，再启用新实例 |

## 6. 网站连接
MCP 连通后按 [PrivateWebAgent](https://github.com/YFmika-dot/PrivateWebAgent) README 安装、登录目标网站，随后从 ChatGPT 通过自定义 MCP 调用无头浏览器。

## 7. 版本与安全
实际 Tunnel ID、key、Cookie、设备配置、日志、本机 profile 留在本地。便携脚本源自历史实测脚本，已进行 PowerShell 语法检查；新机器直连及重新授权仍需按第 4 节验收。已有连接可继续使用原启动目录。
参考：[官方指南](https://developers.openai.com/api/docs/guides/secure-mcp-tunnels) · [客户端配置](https://github.com/openai/tunnel-client/blob/master/docs/configuration.md) · [v0.0.20](https://github.com/openai/tunnel-client/releases/tag/v0.0.20)

## Related projects and security
This project is a small Windows deployment wrapper, based on Desktop Commander MCP and the official OpenAI Secure MCP Tunnel client. It supports direct HTTPS and optional HTTP proxy launchers. It is not a replacement for either upstream project.
- https://github.com/wonderwhy-er/DesktopCommanderMCP
- https://github.com/openai/tunnel-client
- https://github.com/ThinkerQAQ/remote-desktop-mcp
- https://github.com/w0fv1/ChatGPT-Windows-MCP

The MCP exposes powerful filesystem and terminal tools. Use a trusted private ChatGPT workspace and restrict filesystem and command permissions to the minimum required. Keep credentials and local configuration outside Git. The upstream runtime retains its original MIT license in upstream-snapshot/LICENSE.