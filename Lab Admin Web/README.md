# BioLens — Lab Admin Web Portal

Partner laboratory web portal (React 19 + Vite + TypeScript + Tailwind CSS v4 + `react-router-dom`) for pushing verified lab reports directly to patient BioLens accounts with live OCR + PII preview and visual Biomarker Range Bar cards.

## Routes
- `/login` — Partner Lab Staff Sign-In
- `/dashboard` — Delivery KPI overview & recent verified deliveries
- `/upload` — Push Lab Report (Patient lookup → OCR/PII Biomarker Card preview → Verify & Deliver)
- `/deliveries` — Searchable & filterable delivery history with Biomarker inspection drawer
- `/branch` — Verified partner laboratory branch metadata

## Run Locally
```bash
npm install
npm run dev      # http://localhost:5175
npm test         # Vitest unit tests
npm run build    # TypeScript check + production bundle
```
