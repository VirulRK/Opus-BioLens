from __future__ import annotations

import httpx

from app.config import Settings, get_settings
from app.schemas import PresidioForwardStatus, PresidioHandoffPayload


async def forward_to_presidio(
    payload: PresidioHandoffPayload,
    settings: Settings | None = None,
) -> PresidioForwardStatus:
    """Forwards the extracted full-text payload to the next teammate's Presidio
    anonymization service if PRESIDIO_SERVICE_URL is configured in `.env`.
    """
    cfg = settings or get_settings()
    if not cfg.presidio_service_url:
        return PresidioForwardStatus(
            forwarded=False,
            targetUrl=None,
            detail="PRESIDIO_SERVICE_URL not set — JSON payload returned directly for Presidio handoff.",
        )

    body = payload.model_dump() if hasattr(payload, "model_dump") else payload.dict()
    try:
        async with httpx.AsyncClient(timeout=cfg.presidio_timeout_seconds) as client:
            res = await client.post(cfg.presidio_service_url, json=body)
            data = None
            try:
                data = res.json()
            except Exception:
                data = {"raw": res.text[:500]}
            return PresidioForwardStatus(
                forwarded=res.is_success,
                targetUrl=cfg.presidio_service_url,
                statusCode=res.status_code,
                detail="Forwarded to Presidio service" if res.is_success else f"Presidio returned {res.status_code}",
                presidioResponse=data if isinstance(data, dict) else {"result": data},
            )
    except Exception as exc:
        return PresidioForwardStatus(
            forwarded=False,
            targetUrl=cfg.presidio_service_url,
            detail=f"Could not reach Presidio service: {exc}",
        )
