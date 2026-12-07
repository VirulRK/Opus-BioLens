"""Local Stage 2C patient identification extraction and ownership verification.

Extracts Report Owner fields strictly in RAM before Presidio masking:
  - name, dob, age, gender, nic
"""
from __future__ import annotations

import re
from difflib import SequenceMatcher
from typing import Any

from app.schemas import OwnershipResult

_SEP = r"(?:\s*[:\-\|]\s*|\s)+"
_STOP_BOUNDARY = r"(?=\s*(?:\||\(|\b(?:age|sex|gender|dob|d\.o\.b|date|nic|id|ref|referred|doctor|consultant|phone|tel|mob|bht|bill|visit|uhid|mrn|sample|report)\b|$))"

_NAME_LABEL_RE = re.compile(
    r"(?:patient'?s?\s*name|name\s*of\s*(?:the\s*)?patient|pt\.?\s*name|patient|(?<!test\s)(?<!lab\s)name)" + _SEP +
    r"(?:mrs\.?|miss\.?|master\.?|mr\.?|ms\.?|rev\.?|dr\.?)?\s*"
    r"([A-Za-z][A-Za-z.\s]{1,55}?)" + _STOP_BOUNDARY,
    re.IGNORECASE,
)
_NAME_LABEL_ONLY_RE = re.compile(r"^(?:patient'?s?\s*name|name\s*of\s*patient|pt\.?\s*name|patient|name)\s*[:\-\|]*$", re.IGNORECASE)
_HONORIFIC_NAME_RE = re.compile(
    r"\b(?:mr|mrs|ms|miss|master|rev)\.?\s*([A-Z][A-Za-z.\s]{2,45}?)" + _STOP_BOUNDARY,
    re.IGNORECASE,
)
_DOB_RE = re.compile(
    r"(?:dob|d\.o\.b\.?|date\s*of\s*birth|birth\s*date)" + _SEP +
    r"(\d{1,2}[\/\-\.\s](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.\s]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
    re.IGNORECASE,
)
_AGE_SEX_RE = re.compile(
    r"(?:age\s*[\/&]\s*(?:sex|gender)|(?:sex|gender)\s*[\/&]\s*age)?(?:\s*[:\-\|]\s*)*"
    r"(?:(?P<a1>\d{1,3})\s*(?:y|yr|yrs|years)\s*[\/\s,|]+\s*(?P<g1>male|female|m|f)\b|"
    r"(?P<g2>male|female)\s*[\/\s,|]+\s*(?P<a2>\d{1,3})\s*(?:y|yr|yrs|years)\b)",
    re.IGNORECASE,
)
_AGE_RE = re.compile(r"\bage" + _SEP + r"(\d{1,3})\s*(?:y|yr|yrs|years)?\b", re.IGNORECASE)
_STANDALONE_AGE_RE = re.compile(r"\b(\d{1,3})\s*(?:yrs|years)\b", re.IGNORECASE)
_GENDER_RE = re.compile(r"(?:sex|gender)" + _SEP + r"(male|female|m|f)\b", re.IGNORECASE)
_STANDALONE_GENDER_RE = re.compile(r"\b(male|female)\b", re.IGNORECASE)
# Strict Sri Lankan NIC: 9 digits + V/X OR 12 digits starting with 19/20
_NIC_RE = re.compile(r"\b(\d{9}[VvXx]|(?:19|20)\d{10})\b")

_BAD_NAME_WORDS = (
    "hospital", "laboratory", "laboratories", "diagnostics", "report", "medical", "clinic", "test",
    "referred", "ref by", "consultant", "doctor", "sample", "reference", "uhid", "date", "time", "profile",
)


def _norm(val: str | None) -> str:
    if not val:
        return ""
    return re.sub(r"[^a-z0-9\s]", "", val.lower()).strip()


def _first_name(full_name: str | None) -> str:
    tokens = [t for t in _norm(full_name).split() if len(t) > 1]
    return tokens[0] if tokens else ""


def _name_similarity(a: str | None, b: str | None) -> float:
    na, nb = _norm(a), _norm(b)
    if not na or not nb:
        return 0.0
    return SequenceMatcher(None, na, nb).ratio()


def _norm_gender(raw: str | None) -> str | None:
    if not raw:
        return None
    g = raw.strip().lower()
    if g in {"m", "male"}:
        return "Male"
    if g in {"f", "female"}:
        return "Female"
    return None


def _is_valid_name(cand: str) -> bool:
    c = cand.strip(" .|:-")
    if len(c) < 2 or any(ch.isdigit() for ch in c):
        return False
    low = c.lower()
    return not any(w in low for w in _BAD_NAME_WORDS)


# Asiri / Sri Lankan compact format: "AGE : 23 Y/M 07/05/2003" or "AGE: 23 Y/F 12/05/1998"
_AGE_YM_DOB_RE = re.compile(
    r"\bage(?:\s*[:\-\|]\s*|\s)+(\d{1,3})\s*(?:y|yr|yrs|years)\s*/\s*(male|female|m|f)\b"
    r"(?:\s+(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2}))?",
    re.IGNORECASE,
)


def extract_patient_fields(raw_rows: list[str]) -> dict[str, str | None]:
    """Extract Report Owner fields (name, dob, age, gender, nic) from the Page 1 header block."""
    header_lines = raw_rows[:35]
    fields: dict[str, str | None] = {
        "name": None,
        "dob": None,
        "age": None,
        "gender": None,
        "nic": None,
    }

    for idx, line in enumerate(header_lines):
        # 1. Name (labeled on same line, or stacked on next line)
        if not fields["name"]:
            m = _NAME_LABEL_RE.search(line)
            if m and _is_valid_name(m.group(1)):
                fields["name"] = m.group(1).strip(" .|:-")
            elif _NAME_LABEL_ONLY_RE.match(line.strip()) and idx + 1 < len(header_lines):
                nxt = re.sub(r"^(?:mr|mrs|ms|miss|master|rev|dr)\.?\s+", "", header_lines[idx + 1].strip(), flags=re.I)
                nxt = nxt.split("|")[0].strip(" .|:-")
                if _is_valid_name(nxt):
                    fields["name"] = nxt

        # 2. Compact Asiri format: "AGE : 23 Y/M 07/05/2003" (extracts Age + Gender + DOB together)
        m_ym = _AGE_YM_DOB_RE.search(line)
        if m_ym:
            if not fields["age"]:
                fields["age"] = f"{m_ym.group(1).strip()} Yrs"
            if not fields["gender"]:
                fields["gender"] = _norm_gender(m_ym.group(2))
            if m_ym.group(3) and not fields["dob"]:
                fields["dob"] = m_ym.group(3).strip()

        # 3. Explicit DOB
        if not fields["dob"]:
            m = _DOB_RE.search(line)
            if m:
                fields["dob"] = m.group(1).strip()

        # 4. Combined Age/Sex (e.g., "Age/Sex: 28Y / M" or "28 Yrs / Male")
        if not fields["age"] or not fields["gender"]:
            m = _AGE_SEX_RE.search(line)
            if m:
                age_val = m.group("a1") or m.group("a2")
                gen_val = m.group("g1") or m.group("g2")
                if age_val and not fields["age"]:
                    fields["age"] = f"{age_val} Yrs"
                if gen_val and not fields["gender"]:
                    fields["gender"] = _norm_gender(gen_val)

        # 5. Individual Age / Gender / NIC
        if not fields["age"]:
            m = _AGE_RE.search(line) or _STANDALONE_AGE_RE.search(line)
            if m:
                fields["age"] = f"{m.group(1).strip()} Yrs"
        if not fields["gender"]:
            m = _GENDER_RE.search(line)
            if m:
                fields["gender"] = _norm_gender(m.group(1))
        if not fields["nic"]:
            m = _NIC_RE.search(line)
            if m:
                fields["nic"] = m.group(1).upper()

    # Fallback passes inside top 14 header lines if unlabeled
    for line in header_lines[:14]:
        if not fields["name"] and not re.search(r"\b(?:ref\.?\s*by|doctor|consultant|dr\.)\b", line, re.I):
            m = _HONORIFIC_NAME_RE.search(line)
            if m and _is_valid_name(m.group(1)):
                fields["name"] = m.group(1).strip(" .|:-")
        if not fields["gender"]:
            m = _STANDALONE_GENDER_RE.search(line)
            if m:
                fields["gender"] = _norm_gender(m.group(1))
            elif re.search(r"\b(?:patient|pt\.?\s*name|name)\b", line, re.I):
                if re.search(r"\b(?:mrs|ms|miss)\.?\b", line, re.I):
                    fields["gender"] = "Female"
                elif re.search(r"\b(?:mr|master)\.?\b", line, re.I):
                    fields["gender"] = "Male"

    return fields


def _match_profile(extracted: dict[str, str | None], profile: dict[str, Any]) -> tuple[bool, list[str]]:
    notes: list[str] = []
    ext_nic = _norm(extracted.get("nic"))
    prof_nic = _norm(profile.get("nic"))
    if ext_nic and prof_nic:
        if ext_nic == prof_nic:
            notes.append("NIC matched exactly.")
            return True, notes
        notes.append("NIC did not match profile.")
        return False, notes

    ext_name = extracted.get("name")
    prof_name = profile.get("name")
    ext_first = _first_name(ext_name)
    prof_first = _first_name(prof_name)
    first_ok = bool(ext_first and prof_first and SequenceMatcher(None, ext_first, prof_first).ratio() >= 0.82)
    full_sim = _name_similarity(ext_name, prof_name)

    ext_dob = _norm(extracted.get("dob"))
    prof_dob = _norm(profile.get("dob"))
    dob_ok = bool(ext_dob and prof_dob and ext_dob == prof_dob)

    if first_ok and (dob_ok or full_sim >= 0.85):
        notes.append("First name and profile details matched.")
        return True, notes

    if not first_ok and full_sim >= 0.45:
        notes.append("Shared surname detected without first-name match.")
    return False, notes


def verify_ownership(
    raw_rows: list[str],
    user_profile: dict[str, Any] | None = None,
    family_profiles: list[dict[str, Any]] | None = None,
) -> OwnershipResult:
    extracted = extract_patient_fields(raw_rows)
    has_identity = any(extracted.get(k) for k in ("name", "nic", "dob"))

    if not has_identity:
        return OwnershipResult(
            status="unverifiable_no_header",
            extracted_fields=extracted,
            notes=["No patient header found on this page."],
        )

    if not user_profile or not any(user_profile.get(k) for k in ("name", "nic", "dob")):
        return OwnershipResult(
            status="unverifiable_no_header",
            extracted_fields=extracted,
            notes=["Extracted report owner details."],
        )

    matched, notes = _match_profile(extracted, user_profile)
    if matched:
        return OwnershipResult(
            status="verified",
            extracted_fields=extracted,
            matched_profile=user_profile.get("name"),
            notes=notes,
        )

    for fam in family_profiles or []:
        f_matched, f_notes = _match_profile(extracted, fam)
        if f_matched:
            return OwnershipResult(
                status="family_profile",
                extracted_fields=extracted,
                matched_profile=fam.get("name"),
                notes=f_notes,
            )

    return OwnershipResult(
        status="mismatch_warning",
        extracted_fields=extracted,
        notes=notes or ["Extracted patient identity does not match the authenticated user."],
    )
