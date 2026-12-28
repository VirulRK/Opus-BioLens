# BioLens Core API (`backend/core-api`)

Unified Python FastAPI backend for BioLens (MongoDB Atlas + 3-layer **Router -> Service -> Repository** architecture).

> **Note:** `backend/core-api` integrates and supersedes `backend/admin-service` so all 5 team modules run cleanly inside one shared FastAPI server alongside `backend/ocr-pii-service`.

## Team Module Ownership (Zero File Overlap)

Every teammate owns their own dedicated router + service files inside `app/`:

| Member | Module | Router File (`app/routers/`) | URL Prefix |
| :--- | :--- | :--- | :--- |
| **TL (Virul)** | System Admin & Home Preferences | `admin.py` *(implemented + tested)* | `/api/v1/admin` |
| **AI (Raneesha)** | Auth (Sign-Up / Login / JWT) & AI Chat | `auth.py`, `chat.py`, `goals.py` | `/api/v1/auth`, `/api/v1/chat`, `/api/v1/goals` |
| **FAM (Anuththara)** | Family Profiles, Switching & Invites | `family.py` | `/api/v1/family` |
| **DOC (Sandun)** | Doctor Share QR Passes & Audit Logs | `doctor_share.py` | `/api/v1/doctor-share` |
| **REP (Vidath)** | Multi-Lab Trends & Lab Admin Delivery | `trends.py`, `labs.py` | `/api/v1/trends`, `/api/v1/labs` |

## Architecture Rules (IN2901 Code Review Standard)
1. **Routers (`app/routers/*.py`)** only parse HTTP requests and call a service via `Depends(...)`.
2. **Services (`app/services/*.py`)** hold business logic, validation rules, and audit logging.
3. **Repositories (`app/db.py` / `app/repositories/`)** hold MongoDB queries using native UTC BSON `datetime`.
4. **Never hardcode secrets or URLs** — read all configuration from `.env` via `app/config.py`.

## Quick Start (Local Development)

```bash
cd backend/core-api
python -m venv .venv
# Windows PowerShell:
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
cp .env.example .env
uvicorn app.main:app --reload --port 8001
```

- Swagger interactive API docs: `http://localhost:8001/docs`
- Health check: `http://localhost:8001/health`

## Run Linter & Automated Tests

```bash
ruff check app tests
pytest -v
```
