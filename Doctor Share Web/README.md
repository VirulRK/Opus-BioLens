# BioLens Doctor Share Web

Read-only React + Vite web portal for clinicians viewing patient-shared lab report bundles.

## Local Development

```bash
cp .env.example .env
npm install
npm run dev
```

Default dev URL: `http://localhost:5173`. Set `VITE_API_BASE_URL` to the running `doctor-share-service` origin (default `http://localhost:8001`).

## Build & Preview

```bash
npm run build
npm run preview
```

## Routes

- `/dr/:token` — Attempts instant access (`POST /portal/access` with `access_code: null`). If within the 10-minute creation grace window, saves the device session and redirects immediately to `/dr`. Otherwise presents the 8-character access code gate.
- `/dr` (and `/`) — Syncs saved sessions from `localStorage` (`POST /portal/sessions/sync`) and listens to cross-tab `storage` events.

## Storage & Privacy

- `localStorage` key `biolens_dr_sessions_v1` stores only:
  - Active sessions: `{ grantId, deviceSessionToken, savedAt }`
  - Deleted metadata: `{ grantId, sessionName, patientName, removedAt, reportsCount }`
- Zero medical data, access codes, or PDFs are cached in browser storage.
- Secret URL tokens are stripped immediately via `history.replaceState` after access succeeds.
- In-browser document previews revoke `URL.createObjectURL` immediately when closed.
- Zero AI analysis and zero trend charts are rendered.

## Azure Static Web Apps

`staticwebapp.config.json` provides SPA rewrites for `/dr/*` and strict security headers (`Referrer-Policy: no-referrer`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`).
