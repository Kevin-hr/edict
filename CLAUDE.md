# Edict 项目环境构建与部署备忘录

## 🚨 环境混合部署避坑指南 (Windows 11 + WSL 2 + Docker)

本项目在针对 Windows 原生进行本地从零部署时，极易因多系统底层差异踩坑。以下为验证通过的唯一确定性部署路径及核心避坑经验。

### 核心解题思路
1. **彻底放弃 Windows 原生执行**：由于 `install.sh` 及底层进程间通信（IPC）深度绑定 Linux 原生生态，强行使用 PowerShell + Node.js 在 Windows 上跑会遭遇各类系统权限拦截、路径识别错误(`\` vs `/`) 和执行环境错乱。
2. **Docker AMD64 架构修复**：使用 `build: .` 替代拉取官方构建镜像，因为原版镜像为 ARM64 架构。

---

### 💡 核心问题与唯一解法记忆库

#### 常见坑点 1：Docker `exec format error` (跨架构报错)
- **遇到问题**：运行 `docker-compose up -d` 能够拉起容器，但容器不断重启，日志输出 `exec /usr/local/bin/python3: exec format error`。
- **根本原因**：远程拉取的默认镜像 (`cft0808/sansheng-demo:latest`) 采用 ARM64 (Apple Silicon) 架构编译，与运行机器的 AMD64 框架直接冲突，底层指令无法互斥执行。
- **唯一正确解法**：修改 `docker-compose.yml`，将硬编码拉取改为基于本地 `Dockerfile` 重建镜像。具体操作：移除 `image:` 声明，替换为 `build: .` 并执行 `docker-compose up --build -d`。

#### 常见坑点 2：WSL 下执行脚本报错 `$'\r': command not found`
- **遇到问题**：在 WSL 中运行 `./install.sh` 或 `run_loop.sh`，直接崩溃并报出 `cannot execute: required file not found` 或上述换行符乱码错误。
- **根本原因**：代码仓库如果是通过 Windows Git 客户端 Clone 下来的，默认换行符处理策略 `core.autocrlf` 会将其全部转换为 `CRLF` (Windows 标准)。Linux 解析 `\r` 时将其视为非法命令标识符导致中止。
- **唯一正确解法**：在 WSL 中使用 `sed` 一次性水洗根目录下所有 `.sh` 与 `.py` 脚本：
  ```bash
  find . -type f \( -name "*.sh" -o -name "*.py" \) -exec sed -i 's/\r$//' {} +
  ```

#### 常见坑点 3：GUI 服务器死锁卡 7891 端口
- **遇到问题**：启动 `python3 dashboard/server.py` 时出现 `OSError: [Errno 98] Address already in use`。
- **根本原因**：先前使用的 Docker Compose 启动的容器（通常是看 Demo 用）依然存活在后台守护资源列表中并锁死了宿主机的 7891 端口，导致 WSL 这里的前后台混合编排监听失败。
- **唯一正确解法**：优先停止 Windows/Docker 侧的幽灵容器占用：执行 `docker ps` 后用 `docker stop <id>` 清除。

#### 常见坑点 4：WSL 内部全局 NPM 安装被拒或环境撕裂
- **遇到问题**：用 npx 触发 `find-skills` 因为 `<` 符号被 Powershell 拦截为重定向操作符。
- **根本原因**：在 PowerShell 下不能直接使用带 `>` `<` 的命令流调用，且项目级文档中的 Skill 不能裸奔触发。
- **唯一正确解法**：务必确认是在 `wsl -d Ubuntu` 内部执行所有 `openclaw` 相关操作。

#### 常见坑点 5：前端白屏死机与地址无效 (ERR_ADDRESS_INVALID)
- **遇到问题**：在 WSL 中启动了 `server.py`，但在浏览器访问时出现全白屏（控制台无报错，但无任何元素渲染），或者输入 `http://0.0.0.0:7891` 提示地址无效。
- **根本原因**：
  1. `0.0.0.0` 在 Linux 侧表示绑定所有网卡，但 Windows 浏览器不识别此格式物理地址。
  2. **白屏元凶**是浏览器 LocalStorage 中残留了旧版 Docker 容器运行时的脏数据，前端读取这批旧格式数据时发生致命的隐式解析崩溃。
- **唯一正确解法**：
  1. 浏览器访问地址必须是 `http://127.0.0.1:7891`。
  2. 遇到白屏，直接按 `Ctrl + Shift + N` 打开无痕模式访问，或者按 `F12` 打开控制台，右键左上角刷新按钮选择 **"清空缓存并硬性重新加载" (Empty Cache and Hard Reload)**。

#### 常见坑点 6：移动端（飞书等）局域网无法访问 WSL 服务
- **遇到问题**：在电脑浏览器使用 `127.0.0.1:7891` 正常访问，但在手机端输入电脑局域网 IP（如 `192.168.1.28:7891`）提示拒绝连接。
- **根本原因**：WSL 2 运行在独立的虚拟网络中，默认仅通过 `localhost` (127.0.0.1) 转发至 Windows。Windows 宿主机不会自动将物理网卡收到的流量路由进 WSL 2 的内部网络。
- **唯一正确解法**：在 Windows 宿主机上以管理员身份执行端口代理映射（Port Proxy）：
  ```powershell
  # 建立 Windows 到 WSL 的双向隧道
  netsh interface portproxy add v4tov4 listenport=7891 listenaddress=0.0.0.0 connectport=7891 connectaddress=127.0.0.1
  # 放行防火墙
  New-NetFirewallRule -DisplayName "Edict Dashboard" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 7891
  ```

---

## 🛠️ 项目主要结构与命令维护

- `docker-compose.yml` -> 容器编排入口
- `setup-wsl.bat` -> 帮助 Windows 用户快捷转接至 WSL 并触发初始化的安全桥接脚本。
- `install.sh` -> 初始化所有的 Agent Config 与 Workspace （执行前务必执行清洗换行符操作）。
- `scripts/run_loop.sh` -> 数据流转监控心跳包进程。
