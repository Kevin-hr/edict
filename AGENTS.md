# AGENTS.md - Agent Coding Guidelines for Edict

## Project Overview

Edict (三省六部) - AI multi-agent orchestration system with Chinese imperial bureaucracy metaphor.

**Tech Stack:** Python 3.9+ (stdlib-only) | React 18 + TypeScript + Vite + Zustand + TailwindCSS | PostgreSQL + Redis (Docker) | pytest

## Build / Lint / Test Commands

### Python Backend
```bash
# Syntax check (CI required)
python3 -m py_compile dashboard/server.py
python3 -m py_compile scripts/kanban_update.py

# Run all tests
pytest tests/ -v

# Run single test file
pytest tests/test_kanban.py -v

# Run single test function
pytest tests/test_kanban.py::test_create_and_get -v

# Start dashboard server
python3 dashboard/server.py
```

### React Frontend (edict/frontend/)
```bash
cd edict/frontend
npm run dev          # Dev server
npm run build       # TypeScript check + build
npm run preview     # Preview production build
```

### Docker
```bash
docker compose up --build -d   # Build and run (use build: . not image:)
docker run -p 7891:7891 cft0808/sansheng-demo  # Demo only
```

---

## Code Style Guidelines

### Python (Backend)

**Imports:** Standard library first, then third-party
```python
import fcntl
import json
import os
import pathlib
from typing import Any, Callable
import kanban_update as kb  # Absolute imports only
```

**Path Handling:** Use `pathlib.Path`, not `os.path`
```python
path = pathlib.Path("/data") / "file.json"  # Use / operator
```

**Naming:** `snake_case` (functions/vars), `PascalCase` (classes), `CONSTANTS_IN_UPPER`

**Error Handling:** Return defaults, don't crash
```python
except Exception: return default_value
```

**File Operations:** Always use atomic operations with locks
```python
from scripts.file_lock import atomic_json_read, atomic_json_update
data = atomic_json_read(path, default=[])
atomic_json_update(path, lambda d: d.append(item), default=[])
```

**JSON:** Use `json.dump(data, f, ensure_ascii=False, indent=2)`

**Docstrings:** Google-style, one-line summary
```python
def func(path: pathlib.Path) -> str:
    """Brief description."""
    ...
```

### TypeScript / React (Frontend)

**Components:** Functional + Hooks only, no class components
```tsx
function TaskCard({ title, id }: TaskCardProps) {
  return <div>{title}</div>;
}
```

**State:** Zustand for global, `useState`/`useEffect` for local

**TypeScript:** Strict mode, define interfaces, avoid `any`
```tsx
interface TaskCardProps { id: string; title: string; }
```

**CSS:** TailwindCSS first, CSS variables for theming (`--bg`, `--text`, `--accent`)

---

## WSL/Windows Deployment Notes

| Issue | Solution |
|-------|----------|
| `exec format error` | Use `build: .` in docker-compose.yml, not `image:` |
| `$'\r': command not found` | Run `find . -name '*.sh' -exec sed -i 's/\r$//' {} +` |
| Port 7891 in use | `docker ps` → `docker stop <id>` |
| White screen | Access `http://127.0.0.1:7891`, clear browser cache |
| Mobile can't access | Run: `netsh interface portproxy add v4tov4 listenport=7891 listenaddress=0.0.0.0 connectport=7891 connectaddress=127.0.0.1` |

---

## Project Structure

```
edict/
├── agents/                 # 12 Agent personality templates (SOUL.md)
├── dashboard/
│   ├── dashboard.html    # Single-file SPA (~2500 lines)
│   └── server.py         # API server (stdlib, ~2200 lines)
├── scripts/              # kanban_update.py, file_lock.py
├── tests/                # test_*.py (pytest)
└── edict/frontend/       # React + TypeScript + Vite
```

---

## Key Patterns

**Task States:** `Inbox` → `Planning` → `Review` → `Dispatched` → `Doing` → `Review` → `Done` | `Blocked`

**Message Flow:** 太子 → 中门下省 → 书省 → 尚书省 → 六部 (parallel)

---

## Commit Convention

```
feat: ✨ New feature | fix: 🐛 Bug fix | docs: 📝 Docs
style: 🎨 Formatting | refactor: ♻️ Refactor | perf: ⚡ Perf
test: ✅ Tests | chore: 🔧 Maintenance | ci: 👷 CI/CD
```

---

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/healthz` | Health check |
| GET | `/api/live-status` | Current task status |
| GET | `/api/tasks` | All tasks |
| POST | `/api/task/create` | Create task |
| POST | `/api/task/move` | Move task |

---

*Dashboard works standalone (no build step needed). server.py embeds HTML directly. Python code must be stdlib-only (no external deps).*
