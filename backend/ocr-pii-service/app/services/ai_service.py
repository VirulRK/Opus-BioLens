"""Provider-agnostic Frontier AI client (mock | gemini | openai | azure_openai).

Receives ONLY Presidio-masked rows (Call #1: structured extraction of unlimited biomarkers + report date)
or user-confirmed PII-free biomarkers (Call #2: educational medical analysis).
"""
from __future__ import annotations

from datetime import datetime
import json
import re
from typing import Any

import httpx

from app.config import settings
from app.errors import ReportError
from app.schemas import AIPayload, BiomarkerItem

DISCLAIMER = (
    "This analysis is for general educational purposes only and is not a medical diagnosis. "
    "Please discuss your results with a qualified healthcare professional."
)

EXTRACTION_SYSTEM_PROMPT = """You are a clinical lab report parser. You receive ONLY Presidio-masked text rows
from a medical report along with per-row OCR confidence scores.
Return STRICT JSON with keys:
- report_date: string (report or test date as printed, or null if absent)
- biomarkers: list of {name, value_raw, value_numeric, operator, unit, reference_range, status, previous_value, row_confidence, needs_review, issues}
Rules:
1. Extract ALL biomarkers present (unlimited test types — numeric AND qualitative like Negative, Trace, Reactive, < 0.5, > 90).
2. Preserve exact original values and units; never guess missing digits.
3. If both Current and Previous columns exist, extract the CURRENT value into value_raw and put the old one in previous_value.
4. Set needs_review=true if row_confidence < 0.85 or if a number looks suspicious (e.g., missing decimal).
5. Ignore handwritten doctor notes, signatures, margin scribbles, or isolated garbled OCR fragments that do not belong to the printed laboratory results table.
"""

ANALYSIS_SYSTEM_PROMPT = """You are a medical education assistant. You receive ONLY confirmed, anonymized
biomarker results (no patient PII). Return STRICT JSON with keys:
- summary (string)
- biomarker_explanations (list of {name, value, status, explanation})
- abnormal_highlights (list of strings)
- cross_biomarker_patterns (list of strings)
- questions_for_doctor (list of strings)
Never diagnose diseases. Always frame insights as educational and encourage consulting a doctor.
"""

_DATE_RE = re.compile(
    r"(?:report(?:ed)?\s*(?:date|time)|date\s*reported|printed\s*(?:date|time)|collect(?:ed|ion)\s*(?:date|time)|sample\s*(?:date|time)|test\s*date|date)"
    r"(?:\s*(?:&|and)\s*time)?(?:\s*[:\-\|]\s*|\s)+"
    r"(\d{1,2}[\/\-\.\s](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.\s]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
    re.IGNORECASE,
)
_BIOMARKER_NAME_RE = re.compile(r"^[A-Za-z][A-Za-z0-9\s,\.\-\(\)\/&%]{1,46}$")
_VAL_TOKEN_RE = re.compile(
    r"^(?P<flag1>[*HL]\s+)?(?P<op><=|>=|<|>)?\s*(?P<val>\d+(?:\.\d+)?|Negative|Positive|Reactive|Non[\-\s]?Reactive|Trace|Nil|Present|Absent|Normal|1\+|2\+|3\+)\s*(?P<flag2>[*HL]|High|Low)?$",
    re.IGNORECASE,
)
_INLINE_BIO_RE = re.compile(
    r"^(?P<name>[A-Za-z][A-Za-z0-9\s,\.\-\(\)\/&]{1,44}?)\s+"
    r"(?P<op><=|>=|<|>)?\s*(?P<val>\d+(?:\.\d+)?|Negative|Positive|Reactive|Non[\-\s]?Reactive|Trace|Nil|1\+|2\+|3\+)\s*"
    r"(?P<flag>[*HL])?\s*(?P<unit>[A-Za-zµμ%\/0-9\^\.\-]+)?(?:\s+(?P<rest>.*))?$",
    re.IGNORECASE,
)
_RANGE_RE = re.compile(r"(\d+(?:\.\d+)?)\s*[-–to]+\s*(\d+(?:\.\d+)?)", re.IGNORECASE)
_ONE_SIDED_RANGE_RE = re.compile(r"((?:<=|>=|<|>|≤|≥|up\s*to)\s*\d+(?:\.\d+)?)", re.IGNORECASE)
_UNIT_RE = re.compile(r"^(?:%|x?\s*10\^?\d\/[A-Za-zµμ]+|[A-Za-zµμ%]+(?:\/[A-Za-zµμ0-9\^\.]+)?)$")

_ASYNC_POOL: dict[str, httpx.AsyncClient | None] = {"client": None}


def get_ai_http_client() -> httpx.AsyncClient:
    """Return a shared connection-pooled httpx.AsyncClient for Frontier LLM calls."""
    client = _ASYNC_POOL["client"]
    if client is None or client.is_closed:
        client = httpx.AsyncClient(timeout=45.0)
        _ASYNC_POOL["client"] = client
    return client


async def close_ai_http_client() -> None:
    """Close the shared Frontier LLM AsyncClient on application shutdown."""
    client = _ASYNC_POOL["client"]
    _ASYNC_POOL["client"] = None
    if client is not None and not client.is_closed:
        await client.aclose()


def _mock_extract(payload: AIPayload) -> tuple[str | None, list[BiomarkerItem]]:
    """Local column-aware parser used when AI_PROVIDER=mock (handles pipe-separated columns & dotted test names)."""
    report_date = None
    biomarkers: list[BiomarkerItem] = []

    skip_prefixes = (
        "patient", "pt.", "name", "dob", "d.o.b", "age", "sex", "gender",
        "ref.", "referred", "consultant", "doctor", "address", "test",
        "parameter", "investigation", "comment", "note", "remarks", "page",
        "report ", "sample ", "collected", "printed", "specimen", "bht", "bill",
    )
    bad_name_kw = ("date", "page", "hospital", "laboratory", "laboratories", "report", "phone", "tel", "nic", "dob", "age", "sex", "address", "hotline")

    for row in payload.masked_rows:
        txt = row.text.strip()
        low = txt.lower()
        if not report_date and "<dob>" not in low and "dob" not in low and "birth" not in low:
            m_date = _DATE_RE.search(txt)
            if m_date:
                report_date = m_date.group(1).strip()

        if any(low.startswith(p) for p in skip_prefixes) or any(
            tag in txt for tag in ("<PERSON>", "<LK_NIC>", "<DOB>", "<ADDRESS>", "<DOCTOR>", "<PHONE_NUMBER>")
        ):
            continue

        name = None
        op = None
        val_str = None
        unit = None
        ref_range = None
        prev_val = None
        explicit_flag = None

        # Strategy 1: Pipe-separated columns (e.g. "Hemoglobin | 13.5 | g/dL | 13.0 - 17.0")
        if "|" in txt:
            cols = [c.strip() for c in txt.split("|") if c.strip()]
            if len(cols) >= 2 and _BIOMARKER_NAME_RE.match(cols[0]):
                cand_name = cols[0].strip(" :|-")
                if not any(k in cand_name.lower() for k in bad_name_kw):
                    for col in cols[1:]:
                        rng = _RANGE_RE.search(col)
                        if rng and not ref_range:
                            ref_range = f"{rng.group(1)} - {rng.group(2)}"
                            continue
                        if not ref_range and val_str:
                            one_rng = _ONE_SIDED_RANGE_RE.search(col)
                            if one_rng:
                                ref_range = one_rng.group(1).strip()
                                continue
                        if not val_str:
                            mv = _VAL_TOKEN_RE.match(col)
                            if mv:
                                op = mv.group("op")
                                val_str = mv.group("val")
                                explicit_flag = mv.group("flag1") or mv.group("flag2")
                                continue
                            parts = col.split()
                            if len(parts) >= 2:
                                mv2 = _VAL_TOKEN_RE.match(parts[0])
                                if mv2:
                                    op = mv2.group("op")
                                    val_str = mv2.group("val")
                                    explicit_flag = mv2.group("flag1") or mv2.group("flag2")
                                    if not unit and _UNIT_RE.match(parts[1]):
                                        unit = parts[1]
                                    continue
                                if parts[0] in {"<", ">", "<=", ">="} and len(parts) >= 2:
                                    mv3 = _VAL_TOKEN_RE.match(f"{parts[0]} {parts[1]}")
                                    if mv3:
                                        op = mv3.group("op")
                                        val_str = mv3.group("val")
                                        if len(parts) >= 3 and _UNIT_RE.match(parts[2]):
                                            unit = parts[2]
                                        continue
                        else:
                            if not unit and _UNIT_RE.match(col) and not re.fullmatch(r"\d+(?:\.\d+)?", col):
                                unit = col
                                continue
                            if not prev_val and re.fullmatch(r"\d+(?:\.\d+)?", col) and col != val_str:
                                prev_val = col
                                continue
                    if val_str:
                        name = cand_name

        # Strategy 2: Space-separated row (normalize any remaining pipe separators first)
        if not name:
            norm_txt = re.sub(r"\s*\|\s*", " ", txt)
            m = _INLINE_BIO_RE.match(norm_txt)
            if m:
                cand_name = m.group("name").strip(" :|-")
                if len(cand_name) >= 2 and not any(k in cand_name.lower() for k in bad_name_kw):
                    name = cand_name
                    op = m.group("op")
                    val_str = m.group("val")
                    explicit_flag = m.group("flag")
                    cand_unit = m.group("unit")
                    rest = (m.group("rest") or "").strip()
                    if cand_unit and not re.fullmatch(r"\d+(?:\.\d+)?", cand_unit) and cand_unit not in {"-", "–"}:
                        unit = cand_unit
                    elif cand_unit:
                        rest = f"{cand_unit} {rest}".strip()
                    rng = _RANGE_RE.search(rest)
                    one_rng = None
                    if rng:
                        ref_range = f"{rng.group(1)} - {rng.group(2)}"
                    else:
                        one_rng = _ONE_SIDED_RANGE_RE.search(rest)
                        if one_rng:
                            ref_range = one_rng.group(1).strip()
                    rng_match = rng or one_rng
                    if not prev_val and rest:
                        pre_rng = rest[: rng_match.start()] if rng_match else rest
                        nums = re.findall(r"\b\d+(?:\.\d+)?\b", pre_rng)
                        if nums and nums[0] != val_str:
                            prev_val = nums[0]

        if not name or not val_str:
            continue

        if unit and unit.lower() == "pmol/l" and "creatinine" in name.lower():
            unit = "µmol/L"

        val_num = None
        try:
            val_num = float(val_str)
        except ValueError:
            pass

        # Numeric range comparisons (both 2-sided and 1-sided) are resolved uniformly in extract_with_ai()
        status = "unknown"
        if explicit_flag and not ref_range:
            fl = explicit_flag.strip().lower()
            if fl in {"h", "high"}:
                status = "high"
            elif fl in {"l", "low"}:
                status = "low"
            elif fl == "*":
                status = "abnormal"

        issues: list[str] = []
        needs_review = row.needs_review
        if row.needs_review:
            issues.append("low_ocr_confidence")
        if val_str.startswith("0") and len(val_str) >= 2 and "." not in val_str:
            needs_review = True
            issues.append("possible_missing_decimal")

        biomarkers.append(
            BiomarkerItem(
                name=name,
                value_raw=f"{op or ''}{val_str}".strip(),
                value_numeric=val_num,
                operator=op,  # type: ignore[arg-type]
                unit=unit,
                reference_range=ref_range,
                status=status,  # type: ignore[arg-type]
                previous_value=prev_val,
                row_confidence=row.confidence,
                needs_review=needs_review,
                issues=issues,
            )
        )

    return report_date, biomarkers


def _mock_analyze(report_id: str, biomarkers: list[BiomarkerItem]) -> dict[str, Any]:
    abnormal = [b for b in biomarkers if b.status in {"low", "high", "abnormal"}]
    explanations = [
        {
            "name": b.name,
            "value": f"{b.value_raw} {b.unit or ''}".strip(),
            "status": b.status,
            "explanation": f"{b.name} is recorded as {b.value_raw} {b.unit or ''} (reference: {b.reference_range or 'not provided'}).",
        }
        for b in biomarkers
    ]
    highlights = [
        f"{b.name}: {b.value_raw} {b.unit or ''} is {b.status.upper()} (ref: {b.reference_range or 'N/A'})."
        for b in abnormal
    ]
    patterns = []
    names_low = {b.name.lower() for b in biomarkers}
    if any("glucose" in n for n in names_low) and any("hba1c" in n for n in names_low):
        patterns.append("Both Glucose and HbA1c are present — review short-term and 3-month blood sugar trends together.")
    if any("hdl" in n for n in names_low) and any("ldl" in n for n in names_low):
        patterns.append("Lipid markers (HDL/LDL) appear together — discuss overall cardiovascular lipid balance with your doctor.")

    return {
        "report_id": report_id,
        "provider": "mock",
        "summary": f"Reviewed {len(biomarkers)} confirmed biomarkers ({len(abnormal)} outside reference range).",
        "biomarker_explanations": explanations,
        "abnormal_highlights": highlights or ["No biomarkers flagged outside reference ranges."],
        "cross_biomarker_patterns": patterns or ["No major cross-biomarker patterns detected in mock mode."],
        "questions_for_doctor": [
            "Which out-of-range markers require a follow-up test?",
            "Should any lifestyle or dietary adjustments be considered based on these trends?",
        ],
        "disclaimer": DISCLAIMER,
    }


def _parse_json_response(text: str) -> dict[str, Any]:
    """Parse JSON from an LLM response, cleanly stripping accidental markdown code fences."""
    clean = (text or "").strip()
    if clean.startswith("```"):
        clean = re.sub(r"^```(?:json)?\s*", "", clean, flags=re.IGNORECASE)
        clean = re.sub(r"\s*```$", "", clean)
    try:
        parsed = json.loads(clean)
    except Exception as exc:
        raise ReportError("ai_invalid_json", f"AI provider returned invalid JSON: {exc}", 502) from exc
    if not isinstance(parsed, dict):
        raise ReportError("ai_invalid_json", "AI provider returned a non-object JSON payload.", 502)
    return parsed


async def _call_frontier_json(system_prompt: str, user_payload: dict[str, Any]) -> dict[str, Any]:
    provider = settings.ai_provider
    api_key = settings.ai_api_key
    if not api_key:
        raise ReportError("ai_key_missing", f"AI_API_KEY is required for provider '{provider}'.", 500)

    content_str = json.dumps(user_payload, ensure_ascii=False)
    client = get_ai_http_client()

    if provider == "gemini":
        model = settings.ai_model or "gemini-2.5-flash"
        url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
        body = {
            "system_instruction": {"parts": [{"text": system_prompt}]},
            "contents": [{"role": "user", "parts": [{"text": content_str}]}],
            "generationConfig": {"responseMimeType": "application/json"},
        }
        resp = await client.post(url, headers={"x-goog-api-key": api_key}, json=body)
        resp.raise_for_status()
        text = resp.json()["candidates"][0]["content"]["parts"][0]["text"]
        return _parse_json_response(text)

    if provider == "openai":
        model = settings.ai_model or "gpt-4o-mini"
        resp = await client.post(
            "https://api.openai.com/v1/chat/completions",
            headers={"Authorization": f"Bearer {api_key}"},
            json={
                "model": model,
                "response_format": {"type": "json_object"},
                "messages": [
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": content_str},
                ],
            },
        )
        resp.raise_for_status()
        return _parse_json_response(resp.json()["choices"][0]["message"]["content"])

    if provider == "azure_openai":
        if not settings.azure_openai_endpoint or not settings.ai_model:
            raise ReportError("azure_ai_misconfigured", "Set AZURE_OPENAI_ENDPOINT and AI_MODEL deployment name.", 500)
        url = (
            f"{settings.azure_openai_endpoint.rstrip('/')}/openai/deployments/{settings.ai_model}"
            f"/chat/completions?api-version={settings.azure_openai_api_version}"
        )
        resp = await client.post(
            url,
            headers={"api-key": api_key},
            json={
                "response_format": {"type": "json_object"},
                "messages": [
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": content_str},
                ],
            },
        )
        resp.raise_for_status()
        return _parse_json_response(resp.json()["choices"][0]["message"]["content"])

    raise ReportError("unsupported_ai_provider", f"Unsupported AI_PROVIDER: {provider}", 500)


def parse_reference_bounds(ref_range: str | None) -> tuple[float | None, float | None]:
    """Parse numeric (ref_min, ref_max) bounds from strings like '70 - 99', '< 130', or '>= 40'."""
    if not ref_range:
        return None, None
    txt = ref_range.strip()
    m_pair = _RANGE_RE.search(txt)
    if m_pair:
        return float(m_pair.group(1)), float(m_pair.group(2))
    m_upper = re.search(r"(?:<=|<|≤|up\s*to)\s*(\d+(?:\.\d+)?)", txt, re.IGNORECASE)
    if m_upper:
        return None, float(m_upper.group(1))
    m_lower = re.search(r"(?:>=|>|≥)\s*(\d+(?:\.\d+)?)", txt, re.IGNORECASE)
    if m_lower:
        return float(m_lower.group(1)), None
    return None, None


def normalize_report_date_iso(raw_date: str | None) -> str | None:
    """Normalize Sri Lankan DD/MM/YYYY, DD-MMM-YYYY, or YYYY-MM-DD strings into strict ISO YYYY-MM-DD."""
    if not raw_date:
        return None

    clean = re.sub(r"\s+", " ", raw_date.strip())
    for fmt in (
        "%Y-%m-%d",
        "%Y/%m/%d",
        "%d/%m/%Y",
        "%d-%m-%Y",
        "%d.%m.%Y",
        "%d/%m/%y",
        "%d-%m-%y",
        "%d %b %Y",
        "%d-%b-%Y",
        "%d %B %Y",
        "%d-%B-%Y",
    ):
        try:
            return datetime.strptime(clean, fmt).strftime("%Y-%m-%d")
        except ValueError:
            continue
    return None


async def extract_with_ai(payload: AIPayload) -> tuple[str | None, list[BiomarkerItem]]:
    """Call #1: Parse Presidio-masked rows into normalized ISO test_date + unlimited BiomarkerItems."""
    if settings.ai_provider == "mock" or not settings.ai_api_key:
        raw_date, items = _mock_extract(payload)
    else:
        raw = await _call_frontier_json(EXTRACTION_SYSTEM_PROMPT, payload.model_dump())
        raw_date = raw.get("report_date")
        if not raw_date and isinstance(raw.get("lab_origin"), dict):
            raw_date = raw["lab_origin"].get("report_date")
        items = [BiomarkerItem(**b) for b in (raw.get("biomarkers") or []) if isinstance(b, dict)]

    test_date_iso = normalize_report_date_iso(str(raw_date)) if raw_date else None

    for item in items:
        if item.ref_min is None and item.ref_max is None and item.reference_range:
            r_min, r_max = parse_reference_bounds(item.reference_range)
            item.ref_min = r_min
            item.ref_max = r_max
        if item.status == "unknown" and item.value_numeric is not None:
            if item.ref_min is not None and item.value_numeric < item.ref_min:
                item.status = "low"
            elif item.ref_max is not None and item.value_numeric > item.ref_max:
                item.status = "high"
            elif item.ref_min is not None or item.ref_max is not None:
                item.status = "normal"

    return test_date_iso, items


async def analyze_with_ai(
    report_id: str,
    biomarkers: list[BiomarkerItem],
    patient_context: dict[str, str | None],
) -> dict[str, Any]:
    """Call #2: Educational medical analysis on strictly confirmed, PII-free biomarkers."""
    if settings.ai_provider == "mock" or not settings.ai_api_key:
        return _mock_analyze(report_id, biomarkers)

    clean_input = {
        "patient_context": {
            "age_bracket": patient_context.get("age_bracket"),
            "sex": patient_context.get("sex"),
        },
        "biomarkers": [b.model_dump(exclude={"issues"}) for b in biomarkers],
    }
    raw = await _call_frontier_json(ANALYSIS_SYSTEM_PROMPT, clean_input)
    raw["report_id"] = report_id
    raw["provider"] = settings.ai_provider
    raw["disclaimer"] = DISCLAIMER
    return raw
