"""Idempotent MongoDB initializer for BioLens (biolens_dev, biolens_staging, biolens).

Creates all 15 unified collections, applies production indexes (never adding TTL to
temporary_access_grants), and upserts the 25 Sri Lankan clinical biomarker_catalog items.

Usage:
    set MONGO_URI=mongodb+srv://<user>:<pass>@<cluster>/?retryWrites=true&w=majority
    python backend/scripts/init_db.py --db biolens_dev
    python backend/scripts/init_db.py --db biolens_staging
    python backend/scripts/init_db.py --db biolens
    python backend/scripts/init_db.py --all
"""
from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path
from typing import Any

from pymongo import ASCENDING, DESCENDING, MongoClient, TEXT

try:
    from dotenv import load_dotenv

    for cand in (
        Path(__file__).resolve().parents[1] / "ocr-pii-service" / ".env",
        Path(__file__).resolve().parents[1] / "admin-service" / ".env",
        Path(__file__).resolve().parents[2] / ".env",
    ):
        if cand.exists():
            load_dotenv(cand, override=False)
except ImportError:
    pass


COLLECTIONS: list[str] = [
    "users",
    "profiles",
    "profile_access",
    "family_invites",
    "reports",
    "biomarker_observations",
    "biomarker_catalog",
    "health_goals",
    "chat_sessions",
    "temporary_access_grants",
    "labs",
    "lab_deliveries",
    "notifications",
    "support_tickets",
    "audit_logs",
]

# Format: collection -> list of (keys, options)
INDEX_SPECS: dict[str, list[tuple[list[tuple[str, Any]], dict[str, Any]]]] = {
    "users": [
        ([("email", ASCENDING)], {"name": "idx_users_email", "unique": True}),
        ([("username", ASCENDING)], {"name": "idx_users_username", "unique": True}),
        ([("role", ASCENDING), ("status", ASCENDING)], {"name": "idx_users_role_status"}),
    ],
    "profiles": [
        ([("user_id", ASCENDING)], {"name": "idx_profiles_user_id"}),
        ([("created_by_user_id", ASCENDING)], {"name": "idx_profiles_created_by"}),
    ],
    "profile_access": [
        ([("grantee_user_id", ASCENDING), ("status", ASCENDING)], {"name": "idx_profile_access_grantee"}),
        ([("profile_id", ASCENDING), ("status", ASCENDING)], {"name": "idx_profile_access_profile"}),
    ],
    "family_invites": [
        ([("status", ASCENDING), ("to_user_id", ASCENDING)], {"name": "idx_family_invites_to_status"}),
        ([("status", ASCENDING), ("target_user_id", ASCENDING)], {"name": "idx_family_invites_target_status"}),
        ([("sender_user_id", ASCENDING), ("status", ASCENDING)], {"name": "idx_family_invites_sender_status"}),
    ],
    "reports": [
        ([("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("test_date", DESCENDING), ("created_at", DESCENDING)], {"name": "idx_reports_timeline"}),
        ([("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("report_hash", ASCENDING)], {"name": "idx_reports_duplicate_hash"}),
        ([("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("abnormal_count", DESCENDING)], {"name": "idx_reports_needs_attention"}),
        ([("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("source", ASCENDING)], {"name": "idx_reports_source"}),
        ([("user_id", ASCENDING), ("created_at", DESCENDING)], {"name": "idx_reports_user_created"}),
        ([("user_id", ASCENDING), ("report_hash", ASCENDING)], {"name": "idx_user_hash"}),
        ([("user_id", ASCENDING), ("test_date", ASCENDING)], {"name": "idx_user_test_date"}),
        ([("lab_origin.lab_name", TEXT), ("report_type", TEXT), ("biomarkers.name", TEXT)], {"name": "idx_reports_search_text"}),
    ],
    "biomarker_observations": [
        ([("profile_id", ASCENDING), ("canonical_key", ASCENDING), ("test_date", ASCENDING)], {"name": "idx_obs_trend_series"}),
        ([("report_id", ASCENDING)], {"name": "idx_obs_report_cascade"}),
        ([("profile_id", ASCENDING), ("status", ASCENDING), ("test_date", DESCENDING)], {"name": "idx_obs_profile_abnormal"}),
    ],
    "biomarker_catalog": [
        ([("canonical_key", ASCENDING)], {"name": "idx_catalog_key", "unique": True}),
        ([("loinc_code", ASCENDING)], {"name": "idx_catalog_loinc"}),
        ([("synonyms", ASCENDING)], {"name": "idx_catalog_synonyms"}),
    ],
    "health_goals": [
        ([("profile_id", ASCENDING), ("user_id", ASCENDING)], {"name": "idx_health_goals_user_profile"}),
        ([("profile_id", ASCENDING), ("status", ASCENDING), ("due_date", ASCENDING)], {"name": "idx_goals_profile_status_due"}),
        ([("profile_id", ASCENDING), ("canonical_key", ASCENDING)], {"name": "idx_goals_profile_biomarker"}),
    ],
    "chat_sessions": [
        ([("profile_id", ASCENDING), ("updated_at", DESCENDING)], {"name": "idx_chat_profile_updated"}),
        ([("profile_id", ASCENDING), ("linked_report_ids", ASCENDING)], {"name": "idx_chat_linked_reports"}),
    ],
    "temporary_access_grants": [
        # IMPORTANT: Never attach a TTL index here so audit_logs compliance links remain intact.
        ([("access_token_hash", ASCENDING)], {"name": "idx_grants_token_hash", "unique": True}),
        ([("profile_id", ASCENDING), ("is_revoked", ASCENDING), ("expires_at", ASCENDING)], {"name": "idx_grants_profile_active"}),
    ],
    "labs": [
        ([("lab_name", ASCENDING)], {"name": "idx_labs_name"}),
        ([("status", ASCENDING)], {"name": "idx_labs_status"}),
    ],
    "lab_deliveries": [
        ([("lab_id", ASCENDING), ("delivered_at", DESCENDING)], {"name": "idx_lab_deliveries_lab_date"}),
        ([("target_profile_id", ASCENDING), ("status", ASCENDING)], {"name": "idx_lab_deliveries_profile"}),
    ],
    "notifications": [
        ([("user_id", ASCENDING), ("is_read", ASCENDING), ("created_at", DESCENDING)], {"name": "idx_notifications_user_read"}),
    ],
    "support_tickets": [
        ([("user_id", ASCENDING), ("status", ASCENDING)], {"name": "idx_support_tickets_user_status"}),
        ([("status", ASCENDING), ("created_at", DESCENDING)], {"name": "idx_support_status_created"}),
    ],
    "audit_logs": [
        ([("profile_id", ASCENDING), ("timestamp", DESCENDING)], {"name": "idx_audit_profile_time"}),
        ([("grant_id", ASCENDING), ("timestamp", DESCENDING)], {"name": "idx_audit_grant"}),
        ([("event_category", ASCENDING), ("timestamp", DESCENDING)], {"name": "idx_audit_category_time"}),
    ],
}

BIOMARKER_CATALOG_SEED: list[dict[str, Any]] = [
    {"_id": "fasting_glucose", "canonical_key": "fasting_glucose", "display_name": "Fasting Blood Glucose", "category": "Glycemic", "canonical_unit": "mg/dL", "default_ref_min": 70, "default_ref_max": 99, "loinc_code": "1558-6", "synonyms": ["FBS", "Fasting Glucose", "Fasting Blood Sugar", "Fasting Plasma Glucose", "Glucose Fasting"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 18.0182}]},
    {"_id": "ppbs", "canonical_key": "ppbs", "display_name": "Post-Prandial Blood Sugar (PPBS)", "category": "Glycemic", "canonical_unit": "mg/dL", "default_ref_min": 70, "default_ref_max": 139, "loinc_code": "1521-4", "synonyms": ["PPBS", "2-Hour Post Prandial Glucose", "Postprandial Blood Sugar"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 18.0182}]},
    {"_id": "hba1c", "canonical_key": "hba1c", "display_name": "HbA1c (Glycated Hemoglobin)", "category": "Glycemic", "canonical_unit": "%", "default_ref_min": 4, "default_ref_max": 5.6, "loinc_code": "4548-4", "synonyms": ["HbA1c", "Glycated Haemoglobin", "Hemoglobin A1c", "A1C"], "unit_conversions": []},
    {"_id": "hemoglobin", "canonical_key": "hemoglobin", "display_name": "Hemoglobin (Hb)", "category": "Complete Blood Count (CBC)", "canonical_unit": "g/dL", "default_ref_min": 12, "default_ref_max": 17.5, "loinc_code": "718-7", "synonyms": ["Hb", "Haemoglobin", "HGB", "Hemoglobin"], "unit_conversions": [{"from_unit": "g/L", "factor": 0.1}]},
    {"_id": "wbc", "canonical_key": "wbc", "display_name": "White Blood Cell Count (WBC)", "category": "Complete Blood Count (CBC)", "canonical_unit": "x10^9/L", "default_ref_min": 4, "default_ref_max": 11, "loinc_code": "6690-2", "synonyms": ["WBC", "Total WBC Count", "Leukocytes", "White Cell Count"], "unit_conversions": [{"from_unit": "/uL", "factor": 0.001}]},
    {"_id": "rbc", "canonical_key": "rbc", "display_name": "Red Blood Cell Count (RBC)", "category": "Complete Blood Count (CBC)", "canonical_unit": "x10^12/L", "default_ref_min": 4.2, "default_ref_max": 5.9, "loinc_code": "789-8", "synonyms": ["RBC", "Red Cell Count", "Erythrocytes"], "unit_conversions": []},
    {"_id": "platelets", "canonical_key": "platelets", "display_name": "Platelet Count", "category": "Complete Blood Count (CBC)", "canonical_unit": "x10^9/L", "default_ref_min": 150, "default_ref_max": 450, "loinc_code": "777-3", "synonyms": ["PLT", "Platelets", "Thrombocytes"], "unit_conversions": [{"from_unit": "/uL", "factor": 0.001}]},
    {"_id": "pcv_hematocrit", "canonical_key": "pcv_hematocrit", "display_name": "PCV / Hematocrit", "category": "Complete Blood Count (CBC)", "canonical_unit": "%", "default_ref_min": 36, "default_ref_max": 50, "loinc_code": "4544-3", "synonyms": ["PCV", "HCT", "Haematocrit", "Packed Cell Volume"], "unit_conversions": []},
    {"_id": "total_cholesterol", "canonical_key": "total_cholesterol", "display_name": "Total Cholesterol", "category": "Lipid Profile", "canonical_unit": "mg/dL", "default_ref_min": 0, "default_ref_max": 199, "loinc_code": "2093-3", "synonyms": ["Cholesterol Total", "Serum Cholesterol", "TC"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}]},
    {"_id": "ldl_cholesterol", "canonical_key": "ldl_cholesterol", "display_name": "LDL Cholesterol", "category": "Lipid Profile", "canonical_unit": "mg/dL", "default_ref_min": 0, "default_ref_max": 129, "loinc_code": "13457-7", "synonyms": ["LDL", "LDL-C", "Low Density Lipoprotein"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}]},
    {"_id": "hdl_cholesterol", "canonical_key": "hdl_cholesterol", "display_name": "HDL Cholesterol", "category": "Lipid Profile", "canonical_unit": "mg/dL", "default_ref_min": 40, "default_ref_max": 100, "loinc_code": "2085-9", "synonyms": ["HDL", "HDL-C", "High Density Lipoprotein"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}]},
    {"_id": "vldl_cholesterol", "canonical_key": "vldl_cholesterol", "display_name": "VLDL Cholesterol", "category": "Lipid Profile", "canonical_unit": "mg/dL", "default_ref_min": 2, "default_ref_max": 30, "loinc_code": "13458-5", "synonyms": ["VLDL", "VLDL-C"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 38.67}]},
    {"_id": "triglycerides", "canonical_key": "triglycerides", "display_name": "Triglycerides", "category": "Lipid Profile", "canonical_unit": "mg/dL", "default_ref_min": 0, "default_ref_max": 149, "loinc_code": "2571-8", "synonyms": ["TG", "Serum Triglycerides", "Triacylglycerol"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 88.57}]},
    {"_id": "ast_sgot", "canonical_key": "ast_sgot", "display_name": "AST (SGOT)", "category": "Liver Function (LFT)", "canonical_unit": "U/L", "default_ref_min": 8, "default_ref_max": 40, "loinc_code": "1920-8", "synonyms": ["SGOT", "AST", "Aspartate Aminotransferase", "SGOT (AST)"], "unit_conversions": []},
    {"_id": "alt_sgpt", "canonical_key": "alt_sgpt", "display_name": "ALT (SGPT)", "category": "Liver Function (LFT)", "canonical_unit": "U/L", "default_ref_min": 7, "default_ref_max": 45, "loinc_code": "1742-6", "synonyms": ["SGPT", "ALT", "Alanine Aminotransferase", "SGPT (ALT)"], "unit_conversions": []},
    {"_id": "alp", "canonical_key": "alp", "display_name": "Alkaline Phosphatase (ALP)", "category": "Liver Function (LFT)", "canonical_unit": "U/L", "default_ref_min": 40, "default_ref_max": 129, "loinc_code": "6768-6", "synonyms": ["ALP", "Alk Phos", "Alkaline Phosphatase"], "unit_conversions": []},
    {"_id": "gamma_gt", "canonical_key": "gamma_gt", "display_name": "Gamma-GT (GGT)", "category": "Liver Function (LFT)", "canonical_unit": "U/L", "default_ref_min": 8, "default_ref_max": 60, "loinc_code": "2324-2", "synonyms": ["GGT", "Gamma GT", "Gamma Glutamyl Transferase"], "unit_conversions": []},
    {"_id": "total_bilirubin", "canonical_key": "total_bilirubin", "display_name": "Total Bilirubin", "category": "Liver Function (LFT)", "canonical_unit": "mg/dL", "default_ref_min": 0.1, "default_ref_max": 1.2, "loinc_code": "1975-2", "synonyms": ["Bilirubin Total", "Serum Bilirubin Total"], "unit_conversions": [{"from_unit": "umol/L", "factor": 0.05847}]},
    {"_id": "serum_creatinine", "canonical_key": "serum_creatinine", "display_name": "Serum Creatinine", "category": "Renal Function (RFT)", "canonical_unit": "mg/dL", "default_ref_min": 0.6, "default_ref_max": 1.3, "loinc_code": "2160-0", "synonyms": ["Creatinine", "S. Creatinine", "Creatinine - Serum"], "unit_conversions": [{"from_unit": "umol/L", "factor": 0.01131}]},
    {"_id": "blood_urea", "canonical_key": "blood_urea", "display_name": "Blood Urea", "category": "Renal Function (RFT)", "canonical_unit": "mg/dL", "default_ref_min": 15, "default_ref_max": 45, "loinc_code": "3094-0", "synonyms": ["Urea", "Serum Urea", "BUN"], "unit_conversions": [{"from_unit": "mmol/L", "factor": 6.006}]},
    {"_id": "egfr", "canonical_key": "egfr", "display_name": "eGFR", "category": "Renal Function (RFT)", "canonical_unit": "mL/min/1.73m2", "default_ref_min": 90, "default_ref_max": 120, "loinc_code": "33914-3", "synonyms": ["Estimated GFR", "eGFR (CKD-EPI)"], "unit_conversions": []},
    {"_id": "tsh", "canonical_key": "tsh", "display_name": "TSH (Thyroid Stimulating Hormone)", "category": "Thyroid & Vitamins", "canonical_unit": "uIU/mL", "default_ref_min": 0.27, "default_ref_max": 4.2, "loinc_code": "3016-3", "synonyms": ["TSH", "Serum TSH", "Thyrotropin"], "unit_conversions": []},
    {"_id": "vitamin_d_25oh", "canonical_key": "vitamin_d_25oh", "display_name": "Vitamin D (25-OH)", "category": "Inflammatory & Vitamins", "canonical_unit": "ng/mL", "default_ref_min": 30, "default_ref_max": 100, "loinc_code": "1989-3", "synonyms": ["25-OH Vitamin D", "Vitamin D Total", "Vit D"], "unit_conversions": [{"from_unit": "nmol/L", "factor": 0.4}]},
    {"_id": "vitamin_b12", "canonical_key": "vitamin_b12", "display_name": "Vitamin B12", "category": "Inflammatory & Vitamins", "canonical_unit": "pg/mL", "default_ref_min": 200, "default_ref_max": 900, "loinc_code": "2132-9", "synonyms": ["Vit B12", "Cobalamin", "Serum B12"], "unit_conversions": [{"from_unit": "pmol/L", "factor": 1.355}]},
    {"_id": "crp", "canonical_key": "crp", "display_name": "C-Reactive Protein (CRP)", "category": "Inflammatory & Vitamins", "canonical_unit": "mg/L", "default_ref_min": 0, "default_ref_max": 5, "loinc_code": "1988-5", "synonyms": ["CRP", "hs-CRP", "C Reactive Protein"], "unit_conversions": []},
]


def init_database(client: MongoClient, db_name: str) -> None:
    db = client[db_name]
    existing = set(db.list_collection_names())
    created_cols = 0
    for col in COLLECTIONS:
        if col not in existing:
            db.create_collection(col)
            created_cols += 1

    index_count = 0
    for col, specs in INDEX_SPECS.items():
        for keys, opts in specs:
            db[col].create_index(keys, **opts)
            index_count += 1

    upserted = 0
    for item in BIOMARKER_CATALOG_SEED:
        res = db["biomarker_catalog"].update_one(
            {"_id": item["_id"]},
            {"$set": {k: v for k, v in item.items() if k != "_id"}},
            upsert=True,
        )
        if res.upserted_id is not None:
            upserted += 1

    print(
        f"[{db_name}] OK — collections: {len(COLLECTIONS)} ({created_cols} newly created), "
        f"indexes ensured: {index_count}, biomarker_catalog total: {db['biomarker_catalog'].count_documents({})} ({upserted} newly inserted)"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Initialize BioLens MongoDB collections, indexes, and biomarker_catalog.")
    parser.add_argument("--db", action="append", help="Database name to initialize (repeatable, e.g. --db biolens_dev).")
    parser.add_argument("--all", action="store_true", help="Initialize biolens_dev, biolens_staging, and biolens.")
    args = parser.parse_args()

    mongo_uri = os.getenv("MONGO_URI", "").strip()
    if not mongo_uri:
        print("ERROR: MONGO_URI environment variable is not set.", file=sys.stderr)
        return 1

    targets = ["biolens_dev", "biolens_staging", "biolens"] if args.all else (args.db or ["biolens_dev"])

    client = MongoClient(mongo_uri, serverSelectionTimeoutMS=10000)
    try:
        client.admin.command("ping")
        for db_name in targets:
            init_database(client, db_name)
    finally:
        client.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
