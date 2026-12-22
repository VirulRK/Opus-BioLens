# BioLens System Admin Web Portal

Governance, compliance, and operations dashboard for the BioLens healthcare ecosystem (Mobile App, User Web App, Lab Admin Web, and Doctor Share Web).

## Run Locally (Zero-Config Interactive Demo Mode)

```bash
cd "Admin Web"
npm install
npm run dev
```

Open **http://localhost:5174** and sign in with the pre-filled demo admin credentials:
- **Email:** `admin@biolens.lk`
- **Password:** `admin123`

## Connect to Live FastAPI Admin Service + MongoDB Atlas

1. Start `backend/admin-service` on port `8001`.
2. Copy `.env.example` to `.env` in `Admin Web/`:
   ```env
   VITE_API_BASE_URL=http://localhost:8001/api/v1/admin
   ```
3. Restart `npm run dev`.

For the full walkthrough of every screen and workflow, see [`docs/BioLens_System_Admin_Portal_Guide.pdf`](../docs/BioLens_System_Admin_Portal_Guide.pdf).
