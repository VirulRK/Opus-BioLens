"""Biomarker catalog lookup, Sri Lankan lab synonym normalization, unit conversion,
and human-readable report title derivation."""
from __future__ import annotations

import re
from typing import Any

from app.schemas import BiomarkerItem

# Built-in fallback matching the 25 Sri Lankan biomarkers seeded in MongoDB `biomarker_catalog`
DEFAULT_BIOMARKER_CATALOG: list[dict[str, Any]] = [
    {
        "canonical_key": "fasting_glucose",
        "display_name": "Fasting Blood Glucose",
        "loinc_code": "1558-6",
        "category": "Glycemic",
        "synonyms": ["FBS", "Fasting Glucose", "Fasting Blood Sugar", "Fasting Plasma Glucose", "Glucose Fasting"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 18.0182}],
        "default_ref_min": 70.0,
        "default_ref_max": 99.0,
    },
    {
        "canonical_key": "ppbs",
        "display_name": "Post-Prandial Blood Sugar (PPBS)",
        "loinc_code": "1521-4",
        "category": "Glycemic",
        "synonyms": ["PPBS", "2-Hour Post Prandial Glucose", "Postprandial Blood Sugar"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 18.0182}],
        "default_ref_min": 70.0,
        "default_ref_max": 139.0,
    },
    {
        "canonical_key": "hba1c",
        "display_name": "HbA1c (Glycated Hemoglobin)",
        "loinc_code": "4548-4",
        "category": "Glycemic",
        "synonyms": ["HbA1c", "Glycated Haemoglobin", "Hemoglobin A1c", "A1C"],
        "canonical_unit": "%",
        "unit_conversions": [],
        "default_ref_min": 4.0,
        "default_ref_max": 5.6,
    },
    {
        "canonical_key": "total_cholesterol",
        "display_name": "Total Cholesterol",
        "loinc_code": "2093-3",
        "category": "Lipid Profile",
        "synonyms": ["Cholesterol Total", "Serum Cholesterol", "TC"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}],
        "default_ref_min": 0.0,
        "default_ref_max": 199.0,
    },
    {
        "canonical_key": "ldl_cholesterol",
        "display_name": "LDL Cholesterol",
        "loinc_code": "13457-7",
        "category": "Lipid Profile",
        "synonyms": ["LDL", "LDL-C", "Low Density Lipoprotein"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}],
        "default_ref_min": 0.0,
        "default_ref_max": 129.0,
    },
    {
        "canonical_key": "hdl_cholesterol",
        "display_name": "HDL Cholesterol",
        "loinc_code": "2085-9",
        "category": "Lipid Profile",
        "synonyms": ["HDL", "HDL-C", "High Density Lipoprotein"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}],
        "default_ref_min": 40.0,
        "default_ref_max": 100.0,
    },
    {
        "canonical_key": "vldl_cholesterol",
        "display_name": "VLDL Cholesterol",
        "loinc_code": "13458-5",
        "category": "Lipid Profile",
        "synonyms": ["VLDL", "VLDL-C"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}],
        "default_ref_min": 2.0,
        "default_ref_max": 30.0,
    },
    {
        "canonical_key": "triglycerides",
        "display_name": "Triglycerides",
        "loinc_code": "2571-8",
        "category": "Lipid Profile",
        "synonyms": ["TG", "Serum Triglycerides", "Triacylglycerol"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 88.57}],
        "default_ref_min": 0.0,
        "default_ref_max": 149.0,
    },
    {
        "canonical_key": "hemoglobin",
        "display_name": "Hemoglobin (Hb)",
        "loinc_code": "718-7",
        "category": "Complete Blood Count (CBC)",
        "synonyms": ["Hb", "Haemoglobin", "HGB", "Hemoglobin"],
        "canonical_unit": "g/dL",
        "unit_conversions": [{"from_unit": "g/L", "factor": 0.1}],
        "default_ref_min": 12.0,
        "default_ref_max": 17.5,
    },
    {
        "canonical_key": "wbc",
        "display_name": "White Blood Cell Count (WBC)",
        "loinc_code": "6690-2",
        "category": "Complete Blood Count (CBC)",
        "synonyms": ["WBC", "Total WBC Count", "Leukocytes", "White Cell Count"],
        "canonical_unit": "x10^9/L",
        "unit_conversions": [{"from_unit": "/uL", "factor": 0.001}],
        "default_ref_min": 4.0,
        "default_ref_max": 11.0,
    },
    {
        "canonical_key": "rbc",
        "display_name": "Red Blood Cell Count (RBC)",
        "loinc_code": "789-8",
        "category": "Complete Blood Count (CBC)",
        "synonyms": ["RBC", "Red Cell Count", "Erythrocytes"],
        "canonical_unit": "x10^12/L",
        "unit_conversions": [],
        "default_ref_min": 4.2,
        "default_ref_max": 5.9,
    },
    {
        "canonical_key": "platelets",
        "display_name": "Platelet Count",
        "loinc_code": "777-3",
        "category": "Complete Blood Count (CBC)",
        "synonyms": ["PLT", "Platelets", "Thrombocytes"],
        "canonical_unit": "x10^9/L",
        "unit_conversions": [{"from_unit": "/uL", "factor": 0.001}],
        "default_ref_min": 150.0,
        "default_ref_max": 450.0,
    },
    {
        "canonical_key": "pcv_hematocrit",
        "display_name": "PCV / Hematocrit",
        "loinc_code": "4544-3",
        "category": "Complete Blood Count (CBC)",
        "synonyms": ["PCV", "HCT", "Haematocrit", "Packed Cell Volume"],
        "canonical_unit": "%",
        "unit_conversions": [],
        "default_ref_min": 36.0,
        "default_ref_max": 50.0,
    },
    {
        "canonical_key": "alt_sgpt",
        "display_name": "ALT (SGPT)",
        "loinc_code": "1742-6",
        "category": "Liver Function (LFT)",
        "synonyms": ["SGPT", "ALT", "Alanine Aminotransferase", "SGPT (ALT)"],
        "canonical_unit": "U/L",
        "unit_conversions": [],
        "default_ref_min": 7.0,
        "default_ref_max": 45.0,
    },
    {
        "canonical_key": "ast_sgot",
        "display_name": "AST (SGOT)",
        "loinc_code": "1920-8",
        "category": "Liver Function (LFT)",
        "synonyms": ["SGOT", "AST", "Aspartate Aminotransferase", "SGOT (AST)"],
        "canonical_unit": "U/L",
        "unit_conversions": [],
        "default_ref_min": 8.0,
        "default_ref_max": 40.0,
    },
    {
        "canonical_key": "alp",
        "display_name": "Alkaline Phosphatase (ALP)",
        "loinc_code": "6768-6",
        "category": "Liver Function (LFT)",
        "synonyms": ["ALP", "Alk Phos", "Alkaline Phosphatase"],
        "canonical_unit": "U/L",
        "unit_conversions": [],
        "default_ref_min": 40.0,
        "default_ref_max": 129.0,
    },
    {
        "canonical_key": "gamma_gt",
        "display_name": "Gamma-GT (GGT)",
        "loinc_code": "2324-2",
        "category": "Liver Function (LFT)",
        "synonyms": ["GGT", "Gamma GT", "Gamma Glutamyl Transferase"],
        "canonical_unit": "U/L",
        "unit_conversions": [],
        "default_ref_min": 8.0,
        "default_ref_max": 60.0,
    },
    {
        "canonical_key": "total_bilirubin",
        "display_name": "Total Bilirubin",
        "loinc_code": "1975-2",
        "category": "Liver Function (LFT)",
        "synonyms": ["Bilirubin Total", "Serum Bilirubin Total"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "umol/L", "factor": 0.05847}],
        "default_ref_min": 0.1,
        "default_ref_max": 1.2,
    },
    {
        "canonical_key": "serum_creatinine",
        "display_name": "Serum Creatinine",
        "loinc_code": "2160-0",
        "category": "Renal Function (RFT)",
        "synonyms": ["Creatinine", "S. Creatinine", "Creatinine - Serum"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "umol/L", "factor": 0.01131}],
        "default_ref_min": 0.6,
        "default_ref_max": 1.3,
    },
    {
        "canonical_key": "blood_urea",
        "display_name": "Blood Urea",
        "loinc_code": "3094-0",
        "category": "Renal Function (RFT)",
        "synonyms": ["Urea", "Serum Urea", "BUN"],
        "canonical_unit": "mg/dL",
        "unit_conversions": [{"from_unit": "mmol/L", "factor": 6.006}],
        "default_ref_min": 15.0,
        "default_ref_max": 45.0,
    },
    {
        "canonical_key": "egfr",
        "display_name": "eGFR",
        "loinc_code": "33914-3",
        "category": "Renal Function (RFT)",
        "synonyms": ["Estimated GFR", "eGFR (CKD-EPI)"],
        "canonical_unit": "mL/min/1.73m2",
        "unit_conversions": [],
        "default_ref_min": 90.0,
        "default_ref_max": 120.0,
    },
    {
        "canonical_key": "tsh",
        "display_name": "TSH (Thyroid Stimulating Hormone)",
        "loinc_code": "3016-3",
        "category": "Thyroid & Vitamins",
        "synonyms": ["TSH", "Serum TSH", "Thyrotropin"],
        "canonical_unit": "uIU/mL",
        "unit_conversions": [],
        "default_ref_min": 0.27,
        "default_ref_max": 4.2,
    },
    {
        "canonical_key": "crp",
        "display_name": "C-Reactive Protein (CRP)",
        "loinc_code": "1988-5",
        "category": "Inflammatory & Vitamins",
        "synonyms": ["CRP", "hs-CRP", "C Reactive Protein"],
        "canonical_unit": "mg/L",
        "unit_conversions": [],
        "default_ref_min": 0.0,
        "default_ref_max": 5.0,
    },
    {
        "canonical_key": "vitamin_d_25oh",
        "display_name": "Vitamin D (25-OH)",
        "loinc_code": "1989-3",
        "category": "Inflammatory & Vitamins",
        "synonyms": ["25-OH Vitamin D", "Vitamin D Total", "Vit D"],
        "canonical_unit": "ng/mL",
        "unit_conversions": [{"from_unit": "nmol/L", "factor": 0.4}],
        "default_ref_min": 30.0,
        "default_ref_max": 100.0,
    },
    {
        "canonical_key": "vitamin_b12",
        "display_name": "Vitamin B12",
        "loinc_code": "2132-9",
        "category": "Inflammatory & Vitamins",
        "synonyms": ["Vit B12", "Cobalamin", "Serum B12"],
        "canonical_unit": "pg/mL",
        "unit_conversions": [{"from_unit": "pmol/L", "factor": 1.355}],
        "default_ref_min": 200.0,
        "default_ref_max": 900.0,
    },
]


def _norm_key(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", " ", (text or "").lower()).strip()


def _slugify(text: str) -> str:
    slug = re.sub(r"[^a-z0-9]+", "_", (text or "").lower()).strip("_")
    return slug or "unknown_biomarker"


def _norm_unit(unit: str | None) -> str:
    if not unit:
        return ""
    u = unit.strip().lower().replace("µ", "u").replace("μ", "u")
    u = re.sub(r"\s+", "", u)
    return u.replace("×", "x")


def _build_lookup(catalog: list[dict[str, Any]]) -> dict[str, dict[str, Any]]:
    lookup: dict[str, dict[str, Any]] = {}
    for entry in catalog:
        for cand in [
            entry.get("canonical_key", ""),
            entry.get("display_name", ""),
            *(entry.get("synonyms") or []),
        ]:
            nk = _norm_key(str(cand))
            if nk and nk not in lookup:
                lookup[nk] = entry
    return lookup


def normalize_biomarkers(
    items: list[BiomarkerItem],
    catalog: list[dict[str, Any]] | None = None,
) -> list[BiomarkerItem]:
    """Enrich extracted BiomarkerItems with canonical_key, LOINC code, category,
    unit conversion, and consistent status/is_high/is_low flags."""
    entries = catalog if catalog else DEFAULT_BIOMARKER_CATALOG
    lookup = _build_lookup(entries)

    out: list[BiomarkerItem] = []
    for item in items:
        raw_name = item.raw_name or item.name
        matched = lookup.get(_norm_key(raw_name)) or lookup.get(_norm_key(item.name))
        if not matched and item.canonical_key:
            matched = lookup.get(_norm_key(item.canonical_key))

        canonical_key = item.canonical_key
        loinc_code = item.loinc_code
        category = item.category
        display_name = item.name
        canonical_val = item.value_numeric
        canonical_unit = item.unit
        ref_min = item.ref_min
        ref_max = item.ref_max

        if matched:
            canonical_key = matched["canonical_key"]
            loinc_code = matched.get("loinc_code")
            category = matched.get("category")
            display_name = matched.get("display_name") or item.name
            target_unit = matched.get("canonical_unit")

            in_unit_norm = _norm_unit(item.unit)
            target_unit_norm = _norm_unit(target_unit)
            converted_factor: float | None = None
            if in_unit_norm and target_unit_norm and in_unit_norm != target_unit_norm:
                for conv in matched.get("unit_conversions") or []:
                    if _norm_unit(conv.get("from_unit")) == in_unit_norm:
                        converted_factor = float(conv["factor"])
                        break
            if converted_factor is not None and item.value_numeric is not None:
                canonical_val = round(item.value_numeric * converted_factor, 3)
                canonical_unit = target_unit
                if ref_min is not None:
                    ref_min = round(ref_min * converted_factor, 3)
                if ref_max is not None:
                    ref_max = round(ref_max * converted_factor, 3)
            elif target_unit:
                canonical_unit = (
                    target_unit if (not in_unit_norm or in_unit_norm == target_unit_norm) else item.unit
                )

            if (
                ref_min is None
                and ref_max is None
                and (not in_unit_norm or _norm_unit(canonical_unit) == target_unit_norm)
            ):
                ref_min = matched.get("default_ref_min")
                ref_max = matched.get("default_ref_max")
        else:
            canonical_key = canonical_key or _slugify(raw_name)
            category = category or "General"

        status = item.status
        if status == "unknown" and canonical_val is not None:
            if ref_min is not None and canonical_val < ref_min:
                status = "low"
            elif ref_max is not None and canonical_val > ref_max:
                status = "high"
            elif ref_min is not None or ref_max is not None:
                status = "normal"

        out.append(
            item.model_copy(
                update={
                    "canonical_key": canonical_key,
                    "loinc_code": loinc_code,
                    "category": category,
                    "name": item.name or display_name,
                    "raw_name": raw_name,
                    "canonical_value": canonical_val,
                    "canonical_unit": canonical_unit,
                    "ref_min": ref_min,
                    "ref_max": ref_max,
                    "status": status,
                    "is_high": status == "high",
                    "is_low": status == "low",
                }
            )
        )
    return out


def derive_report_title(
    biomarkers: list[BiomarkerItem],
    masked_rows: list[str] | None = None,
    fallback_filename: str | None = None,
) -> str:
    """Derive a human-readable panel title (e.g., 'Complete Blood Count', 'Lipid Profile')."""
    for row in (masked_rows or [])[:25]:
        match = re.search(
            r"test\s*/?\s*profile\s*[:\|\-]+\s*([A-Za-z][A-Za-z0-9\s,&/\-]{3,55})",
            row,
            re.IGNORECASE,
        )
        if match:
            cand = " ".join(match.group(1).split()).strip(" :|-")
            if len(cand) >= 4:
                return cand.title() if cand.isupper() else cand

    cats: list[str] = []
    for item in biomarkers:
        if item.category and item.category != "General" and item.category not in cats:
            cats.append(item.category)
    if len(cats) == 1:
        return cats[0]
    if len(cats) == 2:
        short = [re.sub(r"\s*\([^)]*\)", "", c).strip() for c in cats]
        return f"{short[0]} & {short[1]}"
    if len(cats) >= 3:
        return "Comprehensive Laboratory Panel"

    if biomarkers:
        return f"{biomarkers[0].name} Report"
    if fallback_filename:
        stem = re.sub(r"\.[^.]+$", "", fallback_filename)
        clean = re.sub(r"[_\-]+", " ", stem).strip()
        if clean:
            return clean.title()[:64]
    return "Laboratory Report"
