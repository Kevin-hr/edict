# AGENTS.md - Agent Coding Guidelines for Edict

## Project Overview

Edict (三省六部) is an AI multi-agent orchestration system with a Chinese imperial bureaucracy metaphor. It consists of 12 specialized agents (太子, 三省, 六部, 吏部, 早朝官) coordinated through a real-time dashboard.

**Tech Stack:**
- Backend: Python 3.9+ (stdlib-only, ~2200 lines in server.py)
- Frontend: React 18 + TypeScript + Vite + Zustand + TailwindCSS
- Database: PostgreSQL + Redis (via Docker)
- Testing: pytest

---

## Build / Lint / Test Commands

### Python Backend

```bash
# Syntax check (runs in CI)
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

# Run data refresh loop
bash scripts/run_loop.sh
```

### React Frontend (edict/frontend/)

```bash
cd edict/frontend

# Development server
npm run dev

# Build for production
npm run build

# Preview production build
npm run preview

# TypeScript check (included in build)
tsc -b
```

### E2E Testing

```bash
# Run E2E kanban tests (17 assertions, 9 scenarios)
python3 tests/test_e2e_kanban.py
```

### Docker

```bash
# Build and run with docker-compose
docker compose up

# Run demo only (pre-built, no OpenClaw required)
docker run -p 7891:7891 cft0808/sansheng-demo
```

---

## Code Style Guidelines

### Python (Backend)

**Imports & Organization:**
```python
# Standard library first, then third-party
import fcntl
import json
import os
import pathlib
import tempfile
from typing import Any, Callable

# Avoid relative imports; use absolute paths
import kanban_update as kb
```

**Path Handling:**
- Always use `pathlib.Path` instead of `os.path` or string paths
- Use `/` operator for path joining: `path.parent / 'subdir'`

**Naming Conventions:**
- `snake_case` for functions, variables, file names
- `PascalCase` for classes
- `CONSTANTS_IN_UPPER` for module-level constants

**Error Handling:**
- Return default values on exception (don't crash)
- Use specific exception types when catching
- Example: `except Exception: return default`

**File Operations:**
- Use atomic operations (temp file + rename)
- Always use file locks for concurrent access (see `scripts/file_lock.py`)
- Use `json.dump(data, f, ensure_ascii=False, indent=2)` for readable JSON

**Type Hints:**
- Add type hints for function parameters and return types
- Use `Any` for complex dynamic types

**Docstrings:**
- Use Google-style docstrings for public functions
- Keep brief: summarize purpose in one line

```python
def atomic_json_read(path: pathlib.Path, default: Any = None) -> Any:
    """持锁读取 JSON 文件。"""
    ...
```

### TypeScript / React (Frontend)

**Components:**
- Use functional components with Hooks only
- No class components

```tsx
// Good
function TaskCard({ title, state }: TaskCardProps) {
  return <div className="task-card">{title}</div>;
}

// Avoid class components
class TaskCard extends React.Component { ... }
```

**State Management:**
- Use Zustand for global state
- Use `useState` for local component state
- Use `useEffect` for side effects

**TypeScript:**
- Enable strict mode in tsconfig
- Define interfaces for props
- Avoid `any` type

```tsx
interface TaskCardProps {
  id: string;
  title: string;
  state: TaskState;
}
```

**CSS:**
- Use TailwindCSS utility classes first
- CSS variables for theming: `--bg`, `--text`, `--accent`
- BEM-style custom class names: `task-card__title--active`

### CSS Variables (Dashboard)

The dashboard uses CSS custom properties for theming:

```css
:root {
  --bg: #ffffff;
  --bg-secondary: #f5f5f5;
  --text: #333333;
  --accent: #1890ff;
  --border: #e8e8e8;
  /* ... */
}
```

---

## Project Structure

```
edict/
├── agents/                    # 12 Agent personality templates (SOUL.md)
├── dashboard/
│   ├── dashboard.html        # Single-file dashboard (~2500 lines)
│   ├── server.py             # API server (stdlib, ~2200 lines)
│   └── dist/                 # Built React frontend
├── scripts/                  # Automation scripts
│   ├── kanban_update.py     # Kanban CLI + data sanitization
│   ├── file_lock.py         # File locking utilities
│   └── *.py                 # Various sync scripts
├── tests/                   # Test suite
│   ├── test_kanban.py
│   ├── test_file_lock.py
│   └── test_e2e_kanban.py
├── edict/                   # Main project (Dockerized)
│   ├── frontend/            # React + TypeScript + Vite
│   └── backend/            # FastAPI requirements
└── docs/                    # Documentation
```

---

## Testing Guidelines

### Writing Tests

```python
def test_feature_name(tmp_path):
    """Brief description of what is tested."""
    # Use tmp_path for file operations
    test_file = tmp_path / 'test.json'
    
    # Test logic
    result = my_function(test_file)
    
    # Assertions
    assert result == expected_value
```

### Running Tests

- All tests: `pytest tests/ -v`
- Single file: `pytest tests/test_kanban.py -v`
- Single test: `pytest tests/test_file_lock.py::test_write_and_read -v`

---

## Commit Message Convention

Use [Conventional Commits](https://www.conventionalcommits.org/):

```
feat:     ✨ New feature
fix:      🐛 Bug fix
docs:     📝 Documentation
style:    🎨 Code formatting (no logic change)
refactor: ♻️ Code refactoring
perf:     ⚡ Performance improvement
test:     ✅ Tests
chore:    🔧 Maintenance
ci:       👷 CI/CD configuration
```

Examples:
```
feat: Add memorial archive export to PDF
fix: Fix Gateway not restarting after model switch
docs: Update README screenshots
```

---

## API Endpoints (server.py)

Key endpoints for development:

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/healthz` | Health check |
| GET | `/api/live-status` | Current task status |
| GET | `/api/tasks` | All tasks |
| POST | `/api/task/create` | Create task |
| POST | `/api/task/move` | Move task to column |
| POST | `/api/scheduler-scan` | Trigger stuck task scan |

---

## Key Patterns

### Atomic File Operations
Always use file locks for concurrent access:
```python
from file_lock import atomic_json_read, atomic_json_update, atomic_json_write

# Read
data = atomic_json_read(path, default=[])

# Update (read → modify → write, all atomic)
atomic_json_update(path, lambda data: data.append(new_item), default=[])
```

### Task State Machine
States: `Inbox` → `Planning` → `Review` → `Dispatched` → `Doing` → `Review` → `Done`
Special states: `Blocked`

### Agent Communication
Messages flow: 太子 → 中书省 → 门下省 → 尚书省 → 六部 (parallel)

---

## Common Tasks

### Add New Agent
1. Create `agents/<agent_id>/SOUL.md` with personality
2. Register in `openclaw.json` permissions matrix
3. Add to dashboard agent list

### Add New Kanban Column
1. Update column definitions in `dashboard/server.py`
2. Add state handling in `scripts/kanban_update.py`

### Add Frontend Component
1. Create in `edict/frontend/src/components/`
2. Add to Zustand store if global state needed
3. Import in main App

---

## Useful Commands

```bash
# Verify Python syntax on all scripts
find scripts dashboard -name '*.py' | xargs python3 -m py_compile

# Shell script lint
bash -n scripts/run_loop.sh

# Check dashboard API
curl -s http://localhost:7891/api/live-status | python3 -m json.tool
```

---

## Notes

- The dashboard (dashboard/dashboard.html) is a single-file SPA - no build step needed
- server.py embeds the HTML and serves it directly
- React frontend is optional - dashboard works standalone
- All file I/O must use atomic operations with locks
- Python code should be compatible with stdlib-only (no external deps for server.py)
