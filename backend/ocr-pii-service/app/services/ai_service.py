"""Provider-agnostic Frontier AI client (mock | gemini | groq | openai | azure_openai).

Receives ONLY Presidio-masked rows (Call #1: structured extraction of unlimited biomarkers + lab origin)
or user-confirmed PII-free biomarkers (Call #2: educational medical analysis).
"""
from __future__ import annotations

import json
import re
from typing import Any

import httpx

from app.config import settings
from app.errors import ReportError
from app.schemas import AIPayload, BiomarkerItem, LabOrigin

DISCLAIMER = (
    "This analysis is for general educational purposes only and is not a medical diagnosis. "
    "Please discuss your results with a qualified healthcare professional."
)

EXTRACTION_SYSTEM_PROMPT = """You are a clinical lab report parser. You receive ONLY Presidio-masked text rows
from a medical report along with per-row OCR confidence scores.
Return STRICT JSON with keys:
- lab_origin: {lab_name, report_date, report_id, contact}
- biomarkers: list of {name, value_raw, value_numeric, operator, unit, reference_range, status, previous_value, row_confidence, needs_review, issues}
Rules:
1. Extract ALL biomarkers present (unlimited test types — numeric AND qualitative like Negative, Trace, Reactive, < 0.5, > 90).
2. Preserve exact original values and units; never guess missing digits.
3. If both Current and Previous columns exist, extract the CURRENT value into value_raw and put the old one in previous_value.
4. Set needs_review=true if row_confidence < 0.85 or if a number looks suspicious (e.g., missing decimal).
5. Ignore handwritten doctor notes, signatures, margin scribbles, or isolated garbled OCR fragments that do not belong to the printed laboratory results table.
"""

ANALYSIS_SYSTEM_PROMPT = """You are a patient-friendly medical education assistant for BioLens in Sri Lanka.
You receive ONLY confirmed, anonymized biomarker results (no patient PII).
Return STRICT JSON matching this exact structure:
{
  "report_type": "string (e.g. 'Comprehensive Metabolic & Lipid Panel', 'Full Blood Count (FBC)')",
  "analysis": {
    "summary": "string (plain-English overview of overall results)",
    "urgency": "low | moderate | high",
    "out_of_range_explanations": [
      {
        "name": "string",
        "value": "string (exact value + unit, e.g. '115 mg/dL')",
        "reference_range": "string (exact range + unit, e.g. '70 - 99 mg/dL')",
        "status": "high | low | abnormal",
        "explanation": "string (clear, calm educational explanation)"
      }
    ],
    "personalized_suggestions": [
      "string (culturally relevant Sri Lankan dietary & lifestyle tips tailored to the markers)"
    ],
    "disclaimer": "This analysis is for general educational purposes only and is not a medical diagnosis. Please discuss your results with a qualified healthcare professional."
  }
}

STRICT RULES:
1. Detect and set `report_type` accurately based on the panel of biomarkers provided.
2. ONLY use exact biomarker names, values, units, and reference ranges provided in the input JSON. Never invent or guess missing numbers.
3. In `out_of_range_explanations`, include ONLY biomarkers whose status is high, low, or abnormal. Do NOT include normal biomarkers. If all markers are normal, return an empty list [].
4. Set `urgency` to "low" if all markers are normal, "moderate" if there are mild/moderate out-of-range markers worth monitoring, or "high" if any value is critically abnormal.
5. In `personalized_suggestions`, give practical Sri Lankan meal and lifestyle tips relevant to the results (e.g., swapping refined white rice for red nadu rice or kurakkan, reducing deep-fried short eats or thick coconut gravies when glucose/lipids are elevated, staying hydrated, and 30 minutes of brisk walking).
6. NEVER diagnose any disease or prescribe medication. Always include the exact disclaimer.
"""

_KNOWN_LABS = [
    "Asiri Laboratories", "Asiri Health", "Asiri Hospital", "Asiri",
    "Nawaloka Metropolis", "Nawaloka Hospital", "Nawaloka",
    "Durdans Laboratory", "Durdans Hospital", "Durdans",
    "Lanka Hospitals Diagnostics", "Lanka Hospitals",
    "Hemas Laboratories", "Hemas Hospital", "Hemas",
    "Ninewells", "Suwasewana", "Melsta", "Medihelp",
]
_DATE_RE = re.compile(
    r"(?:report\s*date|collected\s*date|date\s*reported|date)\s*[:\-]?\s*(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
    re.IGNORECASE,
)
_REPORT_ID_RE = re.compile(r"(?:report\s*(?:id|no\.?)|ref\.?\s*no\.?)\s*[:\-]\s*([A-Za-z0-9\-\/]{4,24})", re.IGNORECASE)
_LAB_CONTACT_RE = re.compile(
    r"((?:\+94|0)\s*(?:11|2\d|3\d|4\d|5\d|6\d|7\d|8\d|9\d)[\-\s]?\d{3}[\-\s]?\d{4}(?:-\d+)?(?:\s*/\s*\d{4,10})?)",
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


def _mock_extract(payload: AIPayload) -> tuple[LabOrigin, list[BiomarkerItem]]:
    """Local column-aware parser used when AI_PROVIDER=mock (handles pipe-separated columns & dotted test names)."""
    lab_name = None
    report_date = None
    report_id = None
    contact = None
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
        if not lab_name:
            for lab in _KNOWN_LABS:
                if lab.lower() in low:
                    lab_name = lab
                    break
        if not report_date and "dob" not in low and "birth" not in low:
            m = _DATE_RE.search(txt)
            if m:
                report_date = m.group(1)
        if not report_id:
            m = _REPORT_ID_RE.search(txt)
            if m:
                report_id = m.group(1)
        if not contact and row.row_index < 12:
            m = _LAB_CONTACT_RE.search(txt)
            if m:
                contact = m.group(1).strip()

        if any(low.startswith(p) for p in skip_prefixes) or any(tag in txt for tag in ("<PERSON>", "<LK_NIC>", "<DOB>", "<ADDRESS>", "<DOCTOR>", "<PHONE_NUMBER>")):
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
                    # Scan remaining columns for value, unit, range, previous value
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
                            # Column may be "13.5 g/dL" or "13.5" or "< 0.5 mg/L"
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
                    # Check for previous numeric value strictly BEFORE the reference range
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

        status = "unknown"
        if ref_range and val_num is not None:
            rm = _RANGE_RE.search(ref_range)
            if rm:
                lo, hi = float(rm.group(1)), float(rm.group(2))
                status = "low" if val_num < lo else "high" if val_num > hi else "normal"
        elif explicit_flag:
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

    return LabOrigin(lab_name=lab_name, report_date=report_date, report_id=report_id, contact=contact), biomarkers


def _mock_analyze(
    report_id: str,
    biomarkers: list[BiomarkerItem],
    lab_origin: dict[str, Any] | None = None,
) -> dict[str, Any]:
    abnormal = [b for b in biomarkers if b.status in {"low", "high", "abnormal"}]
    out_of_range = [
        {
            "name": b.name,
            "value": f"{b.value_raw} {b.unit or ''}".strip(),
            "reference_range": f"{b.reference_range} {b.unit or ''}".strip() if b.reference_range else "Not provided",
            "status": b.status,
            "explanation": (
                f"{b.name} is {b.value_raw} {b.unit or ''}, which is {b.status} compared to "
                f"the reference range ({b.reference_range or 'N/A'}) and is worth discussing with your doctor."
            ).strip(),
        }
        for b in abnormal
    ]

    urgency = "moderate" if abnormal else "low"
    summary = (
        f"Most of your markers are within standard reference ranges, with {len(abnormal)} marker(s) outside range."
        if abnormal
        else "All reviewed biomarkers are within standard laboratory reference ranges."
    )

    return {
        "report_id": report_id,
        "provider": "mock",
        "report_type": "Laboratory Diagnostic Panel",
        "lab_origin": lab_origin or {},
        "biomarkers": [b.model_dump() for b in biomarkers],
        "analysis": {
            "summary": summary,
            "urgency": urgency,
            "out_of_range_explanations": out_of_range,
            "personalized_suggestions": [
                "Swap refined white rice for red nadu rice, kurakkan, or oats to support steady energy and metabolic health.",
                "Limit deep-fried short eats and thick coconut-cream gravies in favor of steamed or tempered vegetable curries.",
                "Aim for 30 minutes of brisk walking most days of the week.",
            ],
            "disclaimer": DISCLAIMER,
        },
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

    async with httpx.AsyncClient(timeout=45.0) as client:
        if provider == "gemini":
            model = settings.ai_model or "gemini-2.5-flash"
            url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
            body = {
                "system_instruction": {"parts": [{"text": system_prompt}]},
                "contents": [{"role": "user", "parts": [{"text": content_str}]}],
                "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
            }
            resp = await client.post(url, headers={"x-goog-api-key": api_key}, json=body)
            resp.raise_for_status()
            text = resp.json()["candidates"][0]["content"]["parts"][0]["text"]
            return _parse_json_response(text)

        if provider == "groq":
            model = settings.ai_model or "openai/gpt-oss-120b"
            resp = await client.post(
                "https://api.groq.com/openai/v1/chat/completions",
                headers={"Authorization": f"Bearer {api_key}"},
                json={
                    "model": model,
                    "response_format": {"type": "json_object"},
                    "temperature": 0.2,
                    "messages": [
                        {"role": "system", "content": system_prompt},
                        {"role": "user", "content": content_str},
                    ],
                },
            )
            resp.raise_for_status()
            return _parse_json_response(resp.json()["choices"][0]["message"]["content"])

        if provider == "openai":
            model = settings.ai_model or "gpt-4o-mini"
            resp = await client.post(
                "https://api.openai.com/v1/chat/completions",
                headers={"Authorization": f"Bearer {api_key}"},
                json={
                    "model": model,
                    "response_format": {"type": "json_object"},
                    "temperature": 0.2,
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
                    "temperature": 0.2,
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
    from datetime import datetime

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


def _to_optional_float(val: Any) -> float | None:
    if val is None or isinstance(val, bool):
        return None
    if isinstance(val, (int, float)):
        return float(val)
    try:
        return float(str(val).strip())
    except (ValueError, TypeError):
        return None


def _to_optional_str(val: Any) -> str | None:
    if val is None:
        return None
    text = str(val).strip()
    return text or None


def _normalize_biomarker_dict(raw: dict[str, Any]) -> dict[str, Any] | None:
    """Sanitize raw LLM JSON biomarker objects before Pydantic validation."""
    name = _to_optional_str(raw.get("name"))
    val_raw = _to_optional_str(raw.get("value_raw"))
    if not name or val_raw is None:
        return None

    status_raw = str(raw.get("status") or "").strip().lower()
    if status_raw in {"h", "high", "elevated", "above"}:
        status = "high"
    elif status_raw in {"l", "low", "below"}:
        status = "low"
    elif status_raw in {"normal", "within range", "within_range", "ok"}:
        status = "normal"
    elif status_raw in {"abnormal", "borderline", "out of range", "out_of_range", "critical"}:
        status = "abnormal"
    else:
        status = "unknown"

    op_raw = _to_optional_str(raw.get("operator"))
    operator = op_raw if op_raw in {"<", ">", "<=", ">="} else None

    issues_raw = raw.get("issues")
    if isinstance(issues_raw, list):
        issues = [str(x).strip() for x in issues_raw if x is not None and str(x).strip()]
    elif isinstance(issues_raw, str) and issues_raw.strip():
        issues = [issues_raw.strip()]
    else:
        issues = []

    return {
        "name": name,
        "value_raw": val_raw,
        "value_numeric": _to_optional_float(raw.get("value_numeric")),
        "operator": operator,
        "unit": _to_optional_str(raw.get("unit")),
        "reference_range": _to_optional_str(raw.get("reference_range")),
        "ref_min": _to_optional_float(raw.get("ref_min")),
        "ref_max": _to_optional_float(raw.get("ref_max")),
        "status": status,
        "previous_value": _to_optional_str(raw.get("previous_value")),
        "row_confidence": _to_optional_float(raw.get("row_confidence")),
        "needs_review": bool(raw.get("needs_review", False)),
        "issues": issues,
    }


async def extract_with_ai(payload: AIPayload) -> tuple[LabOrigin, list[BiomarkerItem]]:
    """Call #1: Parse Presidio-masked rows into LabOrigin + unlimited BiomarkerItems."""
    if settings.ai_provider == "mock" or not settings.ai_api_key:
        origin, items = _mock_extract(payload)
    else:
        raw = await _call_frontier_json(EXTRACTION_SYSTEM_PROMPT, payload.model_dump())
        raw_origin = raw.get("lab_origin") if isinstance(raw.get("lab_origin"), dict) else {}
        clean_origin = {
            k: _to_optional_str(raw_origin.get(k))
            for k in ("lab_name", "report_date", "test_date_iso", "report_id", "address", "email", "contact")
        }
        origin = LabOrigin(**clean_origin)
        items = []
        for b in raw.get("biomarkers") or []:
            if not isinstance(b, dict):
                continue
            cleaned = _normalize_biomarker_dict(b)
            if cleaned:
                items.append(BiomarkerItem(**cleaned))

    if not origin.test_date_iso and origin.report_date:
        origin.test_date_iso = normalize_report_date_iso(origin.report_date)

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

    return origin, items


async def analyze_with_ai(
    report_id: str,
    biomarkers: list[BiomarkerItem],
    patient_context: dict[str, str | None],
    lab_origin: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """Call #2: Educational medical analysis on strictly confirmed, PII-free biomarkers."""
    if settings.ai_provider == "mock" or not settings.ai_api_key:
        return _mock_analyze(report_id, biomarkers, lab_origin)

    clean_input = {
        "patient_context": {
            "age_bracket": patient_context.get("age_bracket"),
            "sex": patient_context.get("sex"),
        },
        "biomarkers": [b.model_dump(exclude={"issues"}) for b in biomarkers],
    }
    raw = await _call_frontier_json(ANALYSIS_SYSTEM_PROMPT, clean_input)

    # Normalize & enforce exact target JSON structure
    analysis_block = raw.get("analysis") if isinstance(raw.get("analysis"), dict) else raw
    raw_explanations = analysis_block.get("out_of_range_explanations")
    if not isinstance(raw_explanations, list):
        raw_explanations = []

    # Safety filter: ensure only abnormal/high/low markers appear in out_of_range_explanations
    filtered_explanations = []
    for item in raw_explanations:
        if not isinstance(item, dict):
            continue
        status_val = str(item.get("status") or "abnormal").strip().lower()
        if status_val == "normal":
            continue
        if status_val not in {"low", "high", "abnormal"}:
            status_val = "abnormal"
        filtered_explanations.append(
            {
                "name": str(item.get("name") or ""),
                "value": str(item.get("value") or ""),
                "reference_range": str(item.get("reference_range") or "Not provided"),
                "status": status_val,
                "explanation": str(item.get("explanation") or ""),
            }
        )

    urgency = str(analysis_block.get("urgency") or "low").strip().lower()
    if urgency not in {"low", "moderate", "high"}:
        urgency = "moderate" if filtered_explanations else "low"

    raw_suggestions = analysis_block.get("personalized_suggestions")
    suggestions = (
        [str(s).strip() for s in raw_suggestions if s is not None and str(s).strip()]
        if isinstance(raw_suggestions, list)
        else []
    )

    return {
        "report_id": report_id,
        "provider": settings.ai_provider,
        "report_type": str(raw.get("report_type") or "Laboratory Diagnostic Panel"),
        "lab_origin": lab_origin or {},
        "biomarkers": [b.model_dump() for b in biomarkers],
        "analysis": {
            "summary": str(analysis_block.get("summary") or ""),
            "urgency": urgency,
            "out_of_range_explanations": filtered_explanations,
            "personalized_suggestions": suggestions,
            "disclaimer": DISCLAIMER,
        },
    }
