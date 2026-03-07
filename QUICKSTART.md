# Edict 快速启动指南

## 脚本文件

| 脚本 | 用途 |
|------|------|
| `setup-wsl.bat` | 首次安装：安装OpenClaw + 运行install.sh |
| `run-dashboard.bat` | 每次启动：运行Dashboard |

## 完整流程

### 第一次运行（只需一次）

```bash
# 1. 双击 setup-wsl.bat
# 等待安装完成...

# 2. 手动初始化 OpenClaw（交互式）
wsl -d Ubuntu -u edict
openclaw init
# 选择: minimax
# 输入 API Key: 你的MiniMax密钥

# 3. 启动 Dashboard
python3 dashboard/server.py
```

### 以后每次启动

```bash
# 方式1: 双击 run-dashboard.bat
# 方式2: 手动
wsl -d Ubuntu -u edict
cd ~/edict
python3 dashboard/server.py
```

## 访问地址

- Dashboard: http://localhost:7891
- OpenClaw Gateway: http://localhost:8088

## 故障排除

| 问题 | 解决 |
|------|------|
| openclaw not found | 重新运行 setup-wsl.bat |
| 端口被占用 | 关闭占用7891或8088的进程 |
| API错误 | 检查 openclaw init 是否正确配置 |

## API Key 配置

如果需要修改 OpenClaw 配置：

```bash
wsl -d Ubuntu -u edict
openclaw config
```
