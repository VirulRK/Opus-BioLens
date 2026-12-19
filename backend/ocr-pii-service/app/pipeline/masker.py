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
import threading

from presidio_analyzer import AnalyzerEngine, Pattern, PatternRecognizer, RecognizerResult
from presidio_analyzer.nlp_engine import NlpEngineProvider
from presidio_anonymizer import AnonymizerEngine
from presidio_anonymizer.entities import OperatorConfig
import spacy

_analyzer: AnalyzerEngine | None = None
_anonymizer: AnonymizerEngine | None = None
_engine_lock = threading.Lock()

LAB_ALLOW_LIST = [
    "Asiri", "Asiri Laboratories", "Asiri Health", "Asiri Hospital",
    "Nawaloka", "Nawaloka Hospital", "Nawaloka Metropolis",
    "Durdans", "Durdans Hospital", "Durdans Laboratory",
    "Lanka Hospitals", "Lanka Hospitals Diagnostics",
    "Hemas", "Hemas Hospital", "Hemas Laboratories",
    "Ninewells", "Suwasewana", "Melsta", "Medihelp", "Ceymed", "Oasis", "Oasis Hospital",
    "Hemoglobin", "Haemoglobin", "Cholesterol", "Creatinine", "Glucose",
    "Triglycerides", "Bilirubin", "Albumin", "Potassium", "Sodium",
    "Platelets", "Leucocytes", "Erythrocytes", "Neutrophils", "Lymphocytes",
    "TSH", "HbA1c", "LDL", "HDL", "VLDL", "ALT", "AST", "SGOT", "SGPT", "ESR", "CRP",
    "Cey", "M.D", "MBBS", "FRCPA", "FAACC", "MAACB", "D. Path", "D.Path", "TEST", "RESULT", "RESULTS", "UNITS", "FLAG", "OPR", "Clinical Microbiologist", "Microbiologist", "Pathologist", "Haematologist",
    "Colombo", "Matara", "Kandy", "Galle", "Negombo", "Gampaha", "Kurunegala", "Nugegoda", "Narahenpita", "Uyanwatta", "Battaramulla", "Ragama", "Maharagama", "Kotte",
]
_ALLOW_LOWER = {a.lower() for a in LAB_ALLOW_LIST}
_CLINICAL_NON_PERSON_WORDS = {
    "cholesterol", "ldl", "hdl", "vldl", "triglyceride", "triglycerides",
    "glucose", "sugar", "fasting", "random", "hba1c", "fbs", "ppbs", "rbs",
    "hemoglobin", "haemoglobin", "haematocrit", "hematocrit", "platelets", "platelet",
    "leucocytes", "leukocytes", "erythrocytes", "neutrophils", "lymphocytes",
    "monocytes", "eosinophils", "basophils", "reticulocytes", "differential",
    "mcv", "mch", "mchc", "rdw", "mpv", "pcv", "rbc", "wbc", "esr", "crp",
    "creatinine", "urea", "uric", "bilirubin", "albumin", "globulin", "protein",
    "phosphatase", "alkaline", "gamma", "sgot", "sgpt", "alt", "ast", "ggt",
    "sodium", "potassium", "chloride", "bicarbonate", "calcium", "magnesium", "iron", "ferritin",
    "tsh", "thyroid", "triiodothyronine", "thyroxine", "vitamin", "folate",
    "serum", "plasma", "blood", "urine", "cell", "cells", "mean", "packed", "volume",
    "count", "panel", "profile", "ratio", "index", "total", "direct", "indirect",
    "automated", "dengue", "antigen", "antibody", "reactive", "negative", "positive",
    "egfr", "gfr", "psa", "inr", "aptt", "troponin", "amylase", "lipase", "cortisol",
    "hospital", "laboratory", "laboratories", "diagnostics", "medical", "clinic", "pathology",
}
_FAST_CLINICAL_SAFE_WORDS = _CLINICAL_NON_PERSON_WORDS | _ALLOW_LOWER | {
    "mg", "dl", "mmol", "miu", "pg", "ml", "fl", "ul", "iu", "hr", "mm", "umol", "nmol",
    "high", "low", "normal", "ref", "reference", "range", "value", "values", "and",
    "parameters", "parameter", "up", "to", "b12", "d3", "h", "l",
}
_FAST_ALPHA_WORD_RE = re.compile(r"[A-Za-z][A-Za-z0-9]*")
_FAST_LONG_DIGITS_RE = re.compile(r"(?:\+94|\b0\d{2}[\s\-]?\d{3}|\d{7,})")

_REPORT_DATE_LINE_RE = re.compile(
    r"\b(?:report(?:ed)?\s*(?:date|time)|collect(?:ed|ion)\s*(?:date|time)|sample\s*(?:date|time)|printed\s*(?:date|time)|date\s*reported|test\s*date)\b",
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
    # Bare hospital/LIS visit & sample codes like "AHM2300385", "ahm0996" (3+ letters followed by 4+ digits)
    (
        "PATIENT_ID",
        re.compile(r"\b(?!(?:ICD|LOINC|ISO|SNOMED)\d)([A-Za-z]{2,5}\d{4,12})\b"),
    ),
    (
        "DOCTOR",
        re.compile(
            r"(?:ref\.?\s*by|referred\s*by|doctor|physician|clinician|consultant(?!\s+(?:clinical\s+|chemical\s+|medical\s+)?(?:ha?ematologist|histopathologist|microbiologist|pathologist|biochemist|radiologist|cardiologist|oncologist|surgeon|specialist|physician)\b))" + _SEP_PII +
            r"([A-Za-z][A-Za-z.\(\)\s]{2,55}?)(?=\s*(?:\||\b(?:date|lab|phone|tel|address)\b|$))",
            re.IGNORECASE,
        ),
    ),
    (
        "DOB",
        re.compile(
            r"(?:dob|d\.o\.b\.?|date\s*of\s*birth|birth\s*date)" + _SEP_PII +
            r"(\d{1,2}[\/\-\.\s](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.\s]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})"
            r"|(?:\bage(?:\s*[:\-\|]\s*|\s)+\d{1,3}\s*(?:y|yr|yrs|years)\s*/\s*(?:male|female|m|f)(?:\s*[\|\/\-]\s*|\s)+)(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
            re.IGNORECASE,
        ),
    ),
    (
        "PATIENT_ID",
        re.compile(
            r"(?:patient\s*id|uhid|mrn|sample\s*id|reg\.?\s*no\.?|ref(?:erence)?\.?\s*no\.?|bht\s*no\.?|bill\s*no\.?|invoice\s*no\.?|visit\s*(?:id|no\.?)|passport\s*(?:no\.?)?)"
            + _SEP_PII +
            r"([A-Za-z0-9\-\/]+(?:\s+\d{2,6}(?:\s+\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4})?)?)",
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
    # Full doctor/professor names (e.g., "DR. CHAMPIKA GAMAGE", "DR. A. A. DEEPIKA PRIYANTHI", "Prof. K. Perera")
    (
        "DOCTOR",
        re.compile(
            r"\b((?:Dr|Prof)\.?\s*(?:\((?:Mrs|Ms|Mr|Miss)\.?\)\s*)?(?:[A-Z]\.?\s*){0,4}[A-Z][A-Za-z'\-]{2,}(?:\s+(?!(?:Dr|Prof|MBBS|MD|MS|MRCP|FRCS|FRCPA|FRCPATH|MCPS|FCPS|DIP|DIPLOMA|SLMC|PHD|CONS|CONSULTANT|ASIRI|HOSPITAL|HOSPITALS|LABORATORY|LABORATORIES|DIAGNOSTICS)\b)[A-Z][A-Za-z'\-]{2,}){0,4})(?=\s*(?:\||,|;|\(|\b(?:Dr|Prof)\.?|\b(?:MBBS|MD|M\.D|MS|MRCP|FRCS|FRCPA|FRCPATH|MCPS|FCPS|D\.?PATH|D\.?CHEM|DIP|DIPLOMA|SLMC|PHD|CONS|CONSULTANT|ASIRI|HOSPITAL|HOSPITALS|LABORATORY|LABORATORIES|DIAGNOSTICS)\b|$))",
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
    # Honorific + full name (handles both Title Case and ALL CAPS like "MR. SANDUN SUDARAKA",
    # requiring a dot or whitespace after honorific so words like "missing" never match "Miss")
    (
        "PERSON",
        re.compile(
            r"\b(?:Mr|Mrs|Ms|Miss|Master)(?:\.\s*|\s+)([A-Za-z]{2,}(?:\s+[A-Za-z]{2,}){0,3})",
            re.IGNORECASE,
        ),
    ),
    # Free-text narrative mention ("Discussed with Kasun Perera") — strictly case-sensitive on capitalized names
    (
        "PERSON",
        re.compile(
            r"(?:\b(?:[Dd]iscussed\s+with|[Aa]dvised|[Ii]nformed)\s+)([A-Z][a-z]{2,}(?:\s+[A-Z][a-z]{2,}){0,2})",
        ),
    ),
]


def _build_engines() -> tuple[AnalyzerEngine, AnonymizerEngine]:
    model_name = "en_core_web_lg" if spacy.util.is_package("en_core_web_lg") else "en_core_web_sm"
    nlp_engine = NlpEngineProvider(
        nlp_configuration={
            "nlp_engine_name": "spacy",
            "models": [{"lang_code": "en", "model_name": model_name}],
        }
    ).create_engine()
    analyzer = AnalyzerEngine(nlp_engine=nlp_engine, supported_languages=["en"])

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
            Pattern(
                "lk_mobile",
                r"(?<!\d)(?:\+94[\s\-]?|0)(?:7[0-8]|11|2\d|3\d|4\d|5\d|6\d|8\d|9\d)[\-\s]?\d{3}[\-\s]?\d{4}(?:-\d+)?\b",
                0.88,
            ),
        ],
    )
    analyzer.registry.add_recognizer(lk_nic)
    analyzer.registry.add_recognizer(lk_phone)
    return analyzer, AnonymizerEngine()


def warm_up_masker() -> None:
    """Pre-load Presidio + spaCy once at startup (thread-safe)."""
    global _analyzer, _anonymizer
    if _analyzer is None or _anonymizer is None:
        with _engine_lock:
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
) -> str:
    """Mask PII in a single row while preserving lab names, report dates, and numeric biomarker ranges."""
    label_hits = _label_spans(text)
    prop_hits = _propagated_spans(text, extra_pii_terms)

    # Fast bypass for pure clinical/numeric biomarker rows: skip 400 MB spaCy NER when every
    # word is a known clinical/unit token and no email, phone/NIC digits, labels, or propagated PII exist.
    if not label_hits and not prop_hits and "@" not in text and not _FAST_LONG_DIGITS_RE.search(text):
        words = [w.lower() for w in _FAST_ALPHA_WORD_RE.findall(text)]
        if words and all(w in _FAST_CLINICAL_SAFE_WORDS for w in words):
            return text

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
        if r.entity_type == "PERSON":
            snip_words = set(re.findall(r"[a-z0-9]+", snip_low))
            if snip_words & _CLINICAL_NON_PERSON_WORDS:
                continue
        filtered.append(r)

    combined = _merge_overlapping(filtered + label_hits + prop_hits)
    if not combined:
        return text

    operators = {
        entity: OperatorConfig("replace", {"new_value": f"<{entity}>"})
        for entity in {r.entity_type for r in combined}
    }
    anonymized = _anonymizer.anonymize(text=text, analyzer_results=combined, operators=operators)
    return anonymized.text


_CTX_AGE_YM_RE = re.compile(
    r"\bage(?:\s*[:\-\|]\s*|\s)+(\d{1,3})\s*(?:y|yr|yrs|years)\s*/\s*(male|female|m|f)\b",
    re.IGNORECASE,
)
_CTX_AGE_RE = re.compile(r"(?:\bage(?:\s*[:\-\|]\s*|\s)+(\d{1,3})|\b(\d{1,3})\s*(?:yrs|years))\b", re.IGNORECASE)
_CTX_GENDER_RE = re.compile(r"(?:(?:sex|gender)(?:\s*[:\-\|]\s*|\s)+(male|female|m|f)|\b(male|female))\b", re.IGNORECASE)


def _compute_age_bracket(age_val: int) -> str | None:
    if age_val < 0 or age_val > 120:
        return None
    low = (age_val // 10) * 10
    return f"{low}-{low + 9}"


_DOCTOR_NON_PROPAGATE_WORDS = {
    "dr", "prof", "mrs", "miss", "mr", "ms", "consultant", "doctor", "physician", "clinician",
    "haematologist", "hematologist", "histopathologist", "microbiologist", "pathologist",
    "biochemist", "radiologist", "cardiologist", "oncologist", "surgeon", "specialist",
    "clinical", "chemical", "diploma", "haematology", "hematology", "microbiology",
    "mbbs", "slmc", "mrcp", "frcs", "frcpa", "frcpath", "mcps", "fcps", "phd",
}


def collect_document_pii_and_context(raw_rows: list[str]) -> tuple[list[tuple[str, str]], dict[str, str | None]]:
    """Strictly in-RAM helper run before row masking:
      1. Collects PII terms (patient name tokens, doctor name tokens, NIC, DOB, patient IDs)
         so repeated mentions across pages or footers are also masked (never returned or persisted).
      2. Extracts ONLY anonymized non-PII clinical context (`sex`, 10-year `age_bracket`).
    """
    extra_terms: list[tuple[str, str]] = []
    sex: str | None = None
    age_bracket: str | None = None

    for idx, line in enumerate(raw_rows):
        # 1. Gather label-matched PII spans for cross-page propagation
        for sp in _label_spans(line):
            val = line[sp.start : sp.end].strip(" .|:-")
            if not val:
                continue
            if sp.entity_type == "DOCTOR":
                for tok in re.sub(r"[(),.]", " ", val).split():
                    low = tok.lower()
                    if len(tok) >= 3 and low not in _ALLOW_LOWER and low not in _CLINICAL_NON_PERSON_WORDS and low not in _DOCTOR_NON_PROPAGATE_WORDS:
                        extra_terms.append(("DOCTOR", tok))
            elif idx < 65:
                if sp.entity_type == "PERSON":
                    for tok in val.replace(".", " ").split():
                        if len(tok) >= 3 and tok.lower() not in _ALLOW_LOWER and tok.lower() not in _CLINICAL_NON_PERSON_WORDS:
                            extra_terms.append(("PERSON", tok))
                elif sp.entity_type in {"DOB", "PATIENT_ID"} and len(val) >= 4:
                    extra_terms.append((sp.entity_type, val))

        if idx >= 65:
            continue

        # Catch Sri Lankan NIC anywhere in header for cross-page propagation
        for m_nic in re.finditer(r"\b(\d{9}[VvXx]|(?:19|20)\d{10})\b", line):
            extra_terms.append(("LK_NIC", m_nic.group(1)))

        # 2. Extract anonymized sex + 10-year age bracket only
        m_ym = _CTX_AGE_YM_RE.search(line)
        if m_ym:
            if not age_bracket:
                age_bracket = _compute_age_bracket(int(m_ym.group(1)))
            if not sex:
                g = m_ym.group(2).lower()
                sex = "Male" if g in {"m", "male"} else "Female"
        if not age_bracket:
            m_age = _CTX_AGE_RE.search(line)
            if m_age:
                age_bracket = _compute_age_bracket(int(m_age.group(1) or m_age.group(2)))
        if not sex:
            m_gen = _CTX_GENDER_RE.search(line)
            if m_gen:
                g = (m_gen.group(1) or m_gen.group(2)).lower()
                sex = "Male" if g in {"m", "male"} else "Female"

    # Deduplicate propagation terms
    dedup_terms = list(dict.fromkeys(extra_terms))
    return dedup_terms, {"sex": sex, "age_bracket": age_bracket}
