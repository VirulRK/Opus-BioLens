# BioLens System Admin FastAPI Service

Dedicated governance REST API (`Rule 5`: clients never connect directly to MongoDB Atlas).

## Quick Start

```bash
cd "backend/admin-service"
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
# Fill in MONGO_URI and JWT_SECRET inside .env
uvicorn app.main:app --reload --port 8001
```

## Endpoints Overview (`/api/v1/admin/*`)
- `POST /auth/login` — Authenticate active `system_admin` and issue JWT
- `GET /overview` — Aggregated platform KPIs (zero PII)
- `GET|POST /labs`, `PATCH /labs/{id}/status`, `GET /labs/{id}/deliveries` — Lab verification & provenance
- `GET /users`, `PATCH /users/{id}/status`, `PATCH /users/{id}/role`, `POST /users/{id}/unlock` — Identity metadata & lockout controls (no medical records)
- `GET /biomarker-catalog`, `PUT /biomarker-catalog/{canonical_key}` — LOINC clinical dictionary with Sri Lankan synonym collision check
- `GET /support-tickets`, `POST /support-tickets/{id}/reply` — Help desk reply/resolve + auto in-app notification
- `GET /audit-logs`, `GET /audit-logs/export` — Immutable compliance log query & CSV export
- `GET /doctor-grants`, `POST /doctor-grants/{id}/revoke` — Doctor Share oversight & emergency revoke
- `POST /broadcasts`, `PUT /config` — System broadcasts & global platform feature flags
