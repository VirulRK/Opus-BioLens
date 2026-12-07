"""Local PII Privacy Firewall using Microsoft Presidio + spaCy + Sri Lankan label-anchored rules
+ document-level identity propagation.

Protects:
  - Report/Collection/Printed dates (must survive)
  - Known Lab/Hospital organization names (must survive)
  - Biomarker numeric values and reference ranges (must survive)

Masks:
  - Patient names (including ALL-CAPS Sri Lankan names, initials like MR. A. B. PERERA, and narrative mentions)
  - Sri Lankan NIC (9-digit + V/X and 12-digit), phone numbers (with or without dashes), emails, addresses
  - Dates of birth (DOB), doctor/consultant names, patient/BHT/bill/visit/passport/UHID IDs
"""
from __future__ import annotations

import re

from presidio_analyzer import AnalyzerEngine, Pattern, PatternRecognizer, RecognizerResult
from presidio_anonymizer import AnonymizerEngine
from presidio_anonymizer.entities import OperatorConfig

_analyzer: AnalyzerEngine | None = None
_anonymizer: AnonymizerEngine | None = None

LAB_ALLOW_LIST = [
    "Asiri", "Asiri Laboratories", "Asiri Health", "Asiri Hospital",
    "Nawaloka", "Nawaloka Hospital", "Nawaloka Metropolis",
    "Durdans", "Durdans Hospital", "Durdans Laboratory",
    "Lanka Hospitals", "Lanka Hospitals Diagnostics",
    "Hemas", "Hemas Hospital", "Hemas Laboratories",
    "Ninewells", "Suwasewana", "Melsta", "Medihelp",
    "Hemoglobin", "Haemoglobin", "Cholesterol", "Creatinine", "Glucose",
    "Triglycerides", "Bilirubin", "Albumin", "Potassium", "Sodium",
    "Platelets", "Leucocytes", "Erythrocytes", "Neutrophils", "Lymphocytes",
    "TSH", "HbA1c", "LDL", "HDL", "VLDL", "ALT", "AST", "SGOT", "SGPT", "ESR", "CRP",
    "Cey", "M.D", "MBBS", "FRCPA", "FAACC", "MAACB", "D. Path", "D.Path", "TEST", "RESULT", "RESULTS", "UNITS", "FLAG", "OPR", "Clinical Microbiologist", "Microbiologist", "Pathologist", "Haematologist",
    "Colombo", "Matara", "Kandy", "Galle", "Negombo", "Gampaha", "Kurunegala", "Nugegoda", "Narahenpita", "Uyanwatta", "Battaramulla", "Ragama", "Maharagama", "Kotte",
]
_ALLOW_LOWER = {a.lower() for a in LAB_ALLOW_LIST}

_REPORT_DATE_LINE_RE = re.compile(
    r"\b(?:report\s*date|collected\s*date|collection\s*date|sample\s*date|printed\s*date|date\s*reported|test\s*date)\b",
    re.IGNORECASE,
)

_SEP_PII = r"(?:\s*[:\-\|]\s*|\s)+"
_STOP_PII = r"(?=\s*(?:\||\(|:\s*|\b(?:age|sex|gender|dob|d\.o\.b|date|nic|id|ref|referred|doctor|consultant|phone|tel|mob|bht|bill|visit|uhid|mrn|sample|report)\b|$))"

# Label-anchored Sri Lankan PII rules (tolerant of single spaces, pipe-colon-pipe, and word boundaries)
_LABEL_RULES: list[tuple[str, re.Pattern[str]]] = [
    (
        "PERSON",
        re.compile(
            r"(?:patient'?s?\s*name|name\s*of\s*(?:the\s*)?patient|pt\.?\s*name|patient|(?<!test\s)(?<!lab\s)(?<!file\s)\bname)" + _SEP_PII +
            r"(?:mrs\.?|miss\.?|master\.?|mr\.?|ms\.?|rev\.?|dr\.?)?\s*"
            r"([A-Za-z][A-Za-z.\s]{1,55}?)" + _STOP_PII,
            re.IGNORECASE,
        ),
    ),
    (
        "PATIENT_ID",
        re.compile(r"\(([A-Z]{2,6}\d{4,12})\)"),
    ),
    (
        "DOCTOR",
        re.compile(
            r"(?:ref\.?\s*by|referred\s*by|consultant|doctor|physician|clinician)" + _SEP_PII +
            r"([A-Za-z][A-Za-z.\(\)\s]{2,55}?)(?=\s*(?:\||\b(?:date|lab|phone|tel|address)\b|$))",
            re.IGNORECASE,
        ),
    ),
    (
        "DOB",
        re.compile(
            r"(?:dob|d\.o\.b\.?|date\s*of\s*birth|birth\s*date)" + _SEP_PII +
            r"(\d{1,2}[\/\-\.\s](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.\s]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})"
            r"|(?:\bage(?:\s*[:\-\|]\s*|\s)+\d{1,3}\s*(?:y|yr|yrs|years)\s*/\s*(?:male|female|m|f)\s+)(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
            re.IGNORECASE,
        ),
    ),
    (
        "PATIENT_ID",
        re.compile(
            r"(?:patient\s*id|uhid|mrn|sample\s*id|reg\.?\s*no\.?|bht\s*no\.?|bill\s*no\.?|invoice\s*no\.?|visit\s*(?:id|no\.?)|passport\s*(?:no\.?)?)" + _SEP_PII + r"([A-Za-z0-9\-\/]{4,28})",
            re.IGNORECASE,
        ),
    ),
    (
        "ADDRESS",
        re.compile(
            r"(?:address|addr\.?)(?:\s*[:\-\|]\s*)+([^\|\n]{5,90})",
            re.IGNORECASE,
        ),
    ),
    # Full doctor names (e.g., "DR. CHAMPIKA GAMAGE", "Dr. B. K. T. P. Dayanath") masked completely as <DOCTOR>
    (
        "DOCTOR",
        re.compile(
            r"\bDr\.?\s*(?:\((?:Mrs|Ms|Mr|Miss)\.?\)\s*)?((?:[A-Z]\.?\s*){0,4}[A-Z][A-Za-z]{2,}(?:\s+[A-Z][A-Za-z]{2,}){0,3})(?=\s*(?:\||,|\b(?:MBBS|MD|M\.D|D\.PATH|CONS|CONSULTANT|DIP)\b|$))",
            re.IGNORECASE,
        ),
    ),
    # Sri Lankan initials + surname (e.g., "MR. A. B. C. PERERA", "MR.K.D.WICKRAMASINGHE")
    # Requires a dot OR whitespace after the honorific so words like "missing" never match "Miss"
    (
        "PERSON",
        re.compile(
            r"\b(?:Mrs|Miss|Master|Mr|Ms|Rev)(?:\.\s*|\s+)((?:[A-Z]\.?\s*){1,4}[A-Z][A-Za-z]{2,})\b",
            re.IGNORECASE,
        ),
    ),
    # Honorific + full name OR free-text narrative mention ("Discussed with Kasun Perera")
    (
        "PERSON",
        re.compile(
            r"(?:\b(?:Mr|Mrs|Ms|Miss|Master)\.?\s*)([A-Z][A-Za-z]{2,}(?:\s+[A-Z][A-Za-z]{2,}){0,3})"
            r"|(?:\b(?:discussed\s+with|advised|informed|patient)\s+)([A-Z][a-z]{2,}(?:\s+[A-Z][a-z]{2,}){0,2})",
        ),
    ),
]


def _build_engines() -> tuple[AnalyzerEngine, AnonymizerEngine]:
    analyzer = AnalyzerEngine()

    lk_nic = PatternRecognizer(
        supported_entity="LK_NIC",
        patterns=[
            Pattern("lk_nic_old", r"\b\d{9}[VvXx]\b", 0.90),
            Pattern("lk_nic_new", r"\b(?:19|20)\d{10}\b", 0.85),
        ],
    )
    lk_phone = PatternRecognizer(
        supported_entity="PHONE_NUMBER",
        patterns=[
            Pattern("lk_mobile", r"(?:\+94|0)(?:7[0-8]|11|2\d|3\d|4\d|5\d|6\d|8\d|9\d)[\-\s]?\d{3}[\-\s]?\d{4}\b", 0.88),
        ],
    )
    analyzer.registry.add_recognizer(lk_nic)
    analyzer.registry.add_recognizer(lk_phone)
    return analyzer, AnonymizerEngine()


def warm_up_masker() -> None:
    """Pre-load Presidio + spaCy once at startup."""
    global _analyzer, _anonymizer
    if _analyzer is None or _anonymizer is None:
        _analyzer, _anonymizer = _build_engines()


def _label_spans(text: str) -> list[RecognizerResult]:
    results: list[RecognizerResult] = []
    for entity, pattern in _LABEL_RULES:
        for m in pattern.finditer(text):
            matched_group = None
            for idx in range(1, (m.lastindex or 0) + 1):
                if m.group(idx):
                    matched_group = idx
                    break
            if matched_group is None:
                continue
            start, end = m.span(matched_group)
            val = text[start:end].strip()
            if not val or val.lower() in _ALLOW_LOWER:
                continue
            if any(w in val.lower() for w in ("hospital", "laboratory", "laboratories", "diagnostics")):
                continue
            results.append(RecognizerResult(entity_type=entity, start=start, end=end, score=0.95))
    return results


def _propagated_spans(text: str, extra_terms: list[tuple[str, str]] | None) -> list[RecognizerResult]:
    """Catch repeated mentions of the patient's extracted name/NIC/DOB anywhere in the document."""
    if not extra_terms:
        return []
    results: list[RecognizerResult] = []
    for entity, term in extra_terms:
        if len(term) < 3 or term.lower() in _ALLOW_LOWER:
            continue
        pat = re.compile(r"\b" + re.escape(term) + r"\b", re.IGNORECASE)
        for m in pat.finditer(text):
            results.append(RecognizerResult(entity_type=entity, start=m.start(), end=m.end(), score=0.96))
    return results


def _merge_overlapping(results: list[RecognizerResult]) -> list[RecognizerResult]:
    if not results:
        return []
    ordered = sorted(results, key=lambda r: (r.start, -(r.end - r.start), -r.score))
    merged: list[RecognizerResult] = []
    for r in ordered:
        if not merged or r.start >= merged[-1].end:
            merged.append(r)
        elif r.end > merged[-1].end and r.score >= merged[-1].score:
            merged[-1] = RecognizerResult(r.entity_type, merged[-1].start, r.end, max(r.score, merged[-1].score))
    return merged


def mask_line(
    text: str,
    extra_pii_terms: list[tuple[str, str]] | None = None,
) -> tuple[str, dict[str, int]]:
    """Mask PII in a single row while preserving lab names, report dates, and numeric biomarker ranges."""
    warm_up_masker()
    assert _analyzer is not None and _anonymizer is not None

    is_report_date_line = bool(_REPORT_DATE_LINE_RE.search(text))

    presidio_res = _analyzer.analyze(
        text=text,
        language="en",
        entities=["PERSON", "LK_NIC", "PHONE_NUMBER", "EMAIL_ADDRESS"],
        allow_list=LAB_ALLOW_LIST,
        score_threshold=0.55,
    )

    filtered: list[RecognizerResult] = []
    for r in presidio_res:
        snippet = text[r.start : r.end].strip()
        snip_low = snippet.lower()
        if r.entity_type == "PHONE_NUMBER" and is_report_date_line:
            continue
        if r.entity_type == "PERSON" and any(ch.isdigit() for ch in snippet):
            continue
        if snip_low in _ALLOW_LOWER or any(
            w in snip_low for w in ("hospital", "laboratory", "laboratories", "diagnostics", "medical")
        ):
            continue
        filtered.append(r)

    combined = _merge_overlapping(filtered + _label_spans(text) + _propagated_spans(text, extra_pii_terms))
    if not combined:
        return text, {}

    operators = {
        entity: OperatorConfig("replace", {"new_value": f"<{entity}>"})
        for entity in {r.entity_type for r in combined}
    }
    anonymized = _anonymizer.anonymize(text=text, analyzer_results=combined, operators=operators)

    counts: dict[str, int] = {}
    for r in combined:
        counts[r.entity_type] = counts.get(r.entity_type, 0) + 1
    return anonymized.text, counts
