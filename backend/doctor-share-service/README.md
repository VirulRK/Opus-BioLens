# BioLens Doctor Share Service

Standalone FastAPI microservice (port `8001`) powering temporary, zero-trust medical report sharing between patients and doctors.

## Security Guarantees

- **Hashed tokens & codes**: Only SHA-256 hashes of the URL token and 8-character unambiguous Access Code (`XXXX-XXXX`) are persisted.
- **No TTL on grants**: `temporary_access_grants` never uses a TTL index so `audit_logs` compliance links remain intact. Startup index checks never drop pre-existing Atlas indexes; enforce `unique: true` on `temporary_access_grants.idx_grants_token_hash` in Atlas UI or via `backend/scripts/init_db.py`.
- **10-minute grace & auto-lock**: Passes are accessible without an access code on any device within 10 minutes of creation; afterward, the access code is required and sessions lock again 10 minutes after the last unlock.
- **Rule 1 RBAC**: Only profile owners or active `privileged` delegates can manage share passes (`view_only` returns `403`).
- **Rule 3 projection**: Doctor portal queries project out `analysis` and `snapshot` (`{"analysis": 0, "snapshot": 0}`) and restrict user lookups to `{"full_name": 1}`.
- **Brute-force protection**: 5 failed code attempts per 10 minutes per `(grant, ip)` returns `429 rate_limited`.
- **90-day blob retention**: Original report files stream with `Cache-Control: no-store, max-age=0`; files older than 90 days or missing return `410 original_file_archived`.

## Local Setup

```bash
python3.12 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt -r requirements-dev.txt
cp .env.example .env
uvicorn app.main:app --reload --port 8001
```

Leave `MONGO_URI` blank to run against the in-memory adapter seeded with sample data in `DEV_MODE=true`. Leave `AZURE_STORAGE_CONNECTION_STRING` blank to fall back to `.local_cache/uploads/`.

## Tests

```bash
pytest -v
```
