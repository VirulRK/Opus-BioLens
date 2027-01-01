import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  AlertTriangle,
  CheckCircle2,
  FileUp,
  Loader2,
  Lock,
  Phone,
  Send,
  ShieldCheck,
  UserCheck,
} from 'lucide-react';
import { LabApiError } from '../api/labApi';
import { BiomarkerRangeBar } from '../components/BiomarkerRangeBar';
import { useLab } from '../context/LabContext';
import type { LabBiomarker, LabExtractPreview, LabPatientCandidate } from '../types/lab';
import { validateDeliveryPayload } from '../utils/labMetrics';

export const UploadReportPage: React.FC = () => {
  const { searchPatients, runOcrPreview, pushDelivery, pushToast } = useLab();
  const navigate = useNavigate();

  // Step 1: Patient & File selection
  const [patientQuery, setPatientQuery] = useState('');
  const [candidates, setCandidates] = useState<LabPatientCandidate[]>([]);
  const [selectedPatient, setSelectedPatient] = useState<LabPatientCandidate | null>(null);
  const [selectedFile, setSelectedFile] = useState<File | null>(null);
  const [pdfPassword, setPdfPassword] = useState('');
  const [needsPassword, setNeedsPassword] = useState(false);

  // Step 2: OCR & PII Extraction Preview
  const [extracting, setExtracting] = useState(false);
  const [preview, setPreview] = useState<LabExtractPreview | null>(null);
  const [reportTitle, setReportTitle] = useState('');
  const [testDate, setTestDate] = useState(new Date().toISOString().slice(0, 10));
  const [biomarkers, setBiomarkers] = useState<LabBiomarker[]>([]);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  // Step 3: Submission
  const [submitting, setSubmitting] = useState(false);

  const handlePatientQueryChange = async (value: string) => {
    setPatientQuery(value);
    setSelectedPatient(null);
    const digits = value.replace(/\D+/g, '');
    if (digits.length >= 3) {
      const results = await searchPatients(value);
      setCandidates(results);
      // Auto-select if the typed mobile number uniquely matches an exact patient
      if (results.length === 1 && digits.length >= 9) {
        setSelectedPatient(results[0]);
      }
    } else {
      setCandidates([]);
    }
  };

  const handleSelectCandidate = (candidate: LabPatientCandidate) => {
    setSelectedPatient(candidate);
    setPatientQuery(candidate.mobile_number);
    setCandidates([]);
  };

  const handleExtract = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedFile) {
      setErrorMsg('Please attach a patient lab report PDF or image first.');
      return;
    }
    setErrorMsg(null);
    setExtracting(true);
    try {
      const result = await runOcrPreview(selectedFile, pdfPassword || undefined);
      setPreview(result);
      setNeedsPassword(false);
      setReportTitle(result.title || 'Verified Laboratory Report');
      setTestDate(result.test_date || new Date().toISOString().slice(0, 10));
      setBiomarkers(result.biomarkers);
    } catch (err) {
      if (
        err instanceof LabApiError &&
        (err.code === 'pdf_password_required' || err.code === 'pdf_invalid_password')
      ) {
        setNeedsPassword(true);
        setErrorMsg(err.message);
      } else {
        setErrorMsg(err instanceof Error ? err.message : 'Failed to scan report.');
      }
    } finally {
      setExtracting(false);
    }
  };

  const handleBiomarkerEdit = (index: number, nextNumeric: number | null, nextRaw: string) => {
    setBiomarkers((prev) =>
      prev.map((bio, i) => {
        if (i !== index) return bio;
        let nextStatus = bio.status;
        if (nextNumeric !== null) {
          if (bio.ref_min != null && nextNumeric < bio.ref_min) {
            nextStatus = 'low';
          } else if (bio.ref_max != null && nextNumeric > bio.ref_max) {
            nextStatus = 'high';
          } else if (bio.ref_min != null || bio.ref_max != null) {
            nextStatus = 'normal';
          }
        }
        return {
          ...bio,
          value_raw: nextRaw,
          value_numeric: nextNumeric,
          canonical_value: nextNumeric,
          status: nextStatus,
          is_high: nextStatus === 'high',
          is_low: nextStatus === 'low',
        };
      })
    );
  };

  const handleDeliver = async () => {
    const mobile = selectedPatient ? selectedPatient.mobile_number : patientQuery.trim();
    const validationErr = validateDeliveryPayload({
      patientMobile: mobile,
      reportTitle,
      testDate,
      biomarkers,
    });
    if (validationErr) {
      setErrorMsg(validationErr);
      return;
    }

    setErrorMsg(null);
    setSubmitting(true);
    try {
      const normalizedDigits = mobile.replace(/\D+/g, '');
      await pushDelivery({
        target_user_id: selectedPatient?.user_id || `mobile_${normalizedDigits}`,
        target_profile_id: selectedPatient?.profile_id || `mobile_${normalizedDigits}`,
        patient_mobile: mobile,
        patient_name: selectedPatient?.full_name ?? null,
        report_title: reportTitle.trim(),
        test_date: testDate.trim(),
        filename: preview?.filename || selectedFile?.name || 'lab_report.pdf',
        report_hash: preview?.report_hash || '',
        status: 'delivered',
        biomarkers,
      });
      pushToast(
        'success',
        selectedPatient
          ? `Verified report delivered to ${selectedPatient.full_name} (${mobile}).`
          : `Verified report delivered to ${mobile}.`
      );
      navigate('/deliveries');
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : 'Could not deliver report.');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-extrabold tracking-tight text-forest">Push Lab Report</h1>
        <p className="mt-1 text-sm text-gray-500">
          Enter the patient&apos;s mobile number, scan the lab PDF/photo through our OCR + PII
          firewall, verify the generated biomarker cards, and deliver.
        </p>
      </div>

      {errorMsg && (
        <div className="flex items-start gap-2.5 rounded-2xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-semibold text-red-800">
          <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0" />
          <span>{errorMsg}</span>
        </div>
      )}

      {/* Step 1: Patient Lookup & File Upload */}
      <form
        onSubmit={handleExtract}
        className="rounded-2xl border border-emerald-100 bg-white p-6 shadow-xs space-y-5"
      >
        <div className="flex items-center gap-2">
          <span className="flex h-6 w-6 items-center justify-center rounded-full bg-forest text-xs font-extrabold text-white">
            1
          </span>
          <h2 className="text-base font-extrabold text-gray-900">
            Select Patient &amp; Attach Report File
          </h2>
        </div>

        <div className="grid grid-cols-1 gap-5 md:grid-cols-2">
          {/* Patient Lookup by Mobile Number */}
          <div className="relative">
            <label htmlFor="patient-lookup" className="block text-xs font-bold text-gray-700">
              Patient Mobile Number
            </label>
            <div className="relative mt-1.5">
              <Phone className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                id="patient-lookup"
                type="tel"
                inputMode="tel"
                value={patientQuery}
                onChange={(e) => void handlePatientQueryChange(e.target.value)}
                placeholder="e.g. 077 412 8890 or +94 77 412 8890"
                className="w-full rounded-xl border border-gray-200 py-2.5 pl-9 pr-3 text-sm focus:border-forest focus:outline-none"
              />
            </div>

            {selectedPatient && (
              <p className="mt-1.5 inline-flex items-center gap-1 text-xs font-bold text-emerald-700">
                <UserCheck className="h-3.5 w-3.5" />
                Matched patient: {selectedPatient.full_name} ({selectedPatient.mobile_number})
              </p>
            )}

            {candidates.length > 0 && !selectedPatient && (
              <ul className="absolute z-10 mt-1 w-full rounded-xl border border-emerald-100 bg-white py-1 shadow-lg">
                {candidates.map((c) => (
                  <li key={c.profile_id}>
                    <button
                      type="button"
                      onClick={() => handleSelectCandidate(c)}
                      className="flex w-full items-center justify-between px-3.5 py-2 text-left text-xs hover:bg-mint-soft"
                    >
                      <span className="font-bold text-gray-900">{c.full_name}</span>
                      <span className="font-mono text-xs font-semibold text-forest">
                        {c.mobile_number}
                      </span>
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </div>

          {/* File Dropzone */}
          <div>
            <label htmlFor="report-file" className="block text-xs font-bold text-gray-700">
              Lab Report File (PDF, PNG, JPG — max 10 MB)
            </label>
            <label
              htmlFor="report-file"
              className="mt-1.5 flex cursor-pointer items-center justify-between rounded-xl border-2 border-dashed border-mint-border bg-mint-soft/50 px-4 py-2.5 hover:border-forest"
            >
              <div className="flex items-center gap-2.5 min-w-0">
                <FileUp className="h-5 w-5 shrink-0 text-forest" />
                <span className="truncate text-sm font-semibold text-gray-700">
                  {selectedFile ? selectedFile.name : 'Click to choose PDF or image...'}
                </span>
              </div>
              <span className="shrink-0 rounded-lg bg-white px-2.5 py-1 text-xs font-bold text-forest border border-mint-border">
                Browse
              </span>
              <input
                id="report-file"
                type="file"
                accept=".pdf,image/*"
                className="sr-only"
                onChange={(e) => {
                  const f = e.target.files?.[0] || null;
                  setSelectedFile(f);
                  setPreview(null);
                  setBiomarkers([]);
                  setNeedsPassword(false);
                  setErrorMsg(null);
                }}
              />
            </label>
          </div>
        </div>

        {/* Optional PDF Password field (auto-highlights when PDF is encrypted) */}
        {(needsPassword || selectedFile?.name.toLowerCase().endsWith('.pdf')) && (
          <div className="max-w-sm">
            <label htmlFor="pdf-password" className="block text-xs font-bold text-gray-700">
              PDF Password {needsPassword ? '(Required to unlock file)' : '(Optional)'}
            </label>
            <div className="relative mt-1">
              <Lock className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                id="pdf-password"
                type="password"
                value={pdfPassword}
                onChange={(e) => setPdfPassword(e.target.value)}
                placeholder="Enter password if lab PDF is locked"
                className="w-full rounded-xl border border-gray-200 py-2 pl-9 pr-3 text-sm focus:border-forest focus:outline-none"
              />
            </div>
          </div>
        )}

        <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
          <div className="inline-flex items-center gap-1.5 text-xs font-medium text-gray-500">
            <ShieldCheck className="h-4 w-4 text-forest" />
            PII (Patient Name, NIC, Phone, UHID) is automatically stripped before AI analysis.
          </div>
          <button
            type="submit"
            disabled={extracting || !selectedFile}
            className="inline-flex items-center gap-2 rounded-xl bg-forest px-5 py-2.5 text-sm font-bold text-white shadow-sm hover:bg-forest-dark disabled:opacity-50"
          >
            {extracting ? (
              <>
                <Loader2 className="h-4 w-4 animate-spin" />
                Scanning with OCR &amp; PII Filter...
              </>
            ) : (
              <>
                <FileUp className="h-4 w-4" />
                Extract &amp; Preview Biomarkers
              </>
            )}
          </button>
        </div>
      </form>

      {/* Step 2: OCR Result & Dynamic Biomarker Cards Preview */}
      {preview && (
        <div className="rounded-2xl border border-emerald-100 bg-white p-6 shadow-xs space-y-5 animate-fade-in">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-2">
              <span className="flex h-6 w-6 items-center justify-center rounded-full bg-forest text-xs font-extrabold text-white">
                2
              </span>
              <h2 className="text-base font-extrabold text-gray-900">
                Verify Extracted Biomarker Cards &amp; Deliver
              </h2>
            </div>

            <div className="flex items-center gap-2">
              <span className="inline-flex items-center gap-1 rounded-full bg-mint px-3 py-1 text-xs font-bold text-forest">
                <ShieldCheck className="h-3.5 w-3.5" />
                PII Anonymized · {preview.ocr_engine}
              </span>
            </div>
          </div>

          {preview.quality_decision === 'retake_required' || !preview.is_medical_report ? (
            <div className="rounded-2xl border border-red-200 bg-red-50 p-5">
              <div className="flex items-start gap-3">
                <AlertTriangle className="h-5 w-5 shrink-0 text-red-600" />
                <div>
                  <p className="text-sm font-extrabold text-red-800">
                    {!preview.is_medical_report
                      ? 'Document Rejected: Not a Medical Lab Report'
                      : 'Retake Required: Quality Gate Failed'}
                  </p>
                  <p className="mt-1 text-xs text-red-700">
                    {preview.retake_reason ||
                      'Please upload a clear digital PDF or high-resolution printed lab report.'}
                  </p>
                </div>
              </div>
            </div>
          ) : (
            <>
              <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                <div>
                  <label htmlFor="report-title" className="block text-xs font-bold text-gray-700">
                    Report Title
                  </label>
                  <input
                    id="report-title"
                    type="text"
                    value={reportTitle}
                    onChange={(e) => setReportTitle(e.target.value)}
                    className="mt-1 w-full rounded-xl border border-gray-200 px-3 py-2 text-sm font-semibold focus:border-forest focus:outline-none"
                  />
                </div>
                <div>
                  <label htmlFor="test-date" className="block text-xs font-bold text-gray-700">
                    Test Date (YYYY-MM-DD)
                  </label>
                  <input
                    id="test-date"
                    type="date"
                    value={testDate}
                    onChange={(e) => setTestDate(e.target.value)}
                    className="mt-1 w-full rounded-xl border border-gray-200 px-3 py-2 text-sm font-semibold focus:border-forest focus:outline-none"
                  />
                </div>
              </div>

              {/* Dynamic BiomarkerRangeBar Cards Grid */}
              <div>
                <div className="mb-3 flex items-center justify-between">
                  <p className="text-xs font-bold uppercase tracking-wide text-gray-500">
                    Generated Biomarker Cards ({biomarkers.length}) — Edit any value if needed
                  </p>
                  <span className="inline-flex items-center gap-1 text-xs font-semibold text-emerald-700">
                    <CheckCircle2 className="h-3.5 w-3.5" />
                    Range bars update live
                  </span>
                </div>

                {biomarkers.length === 0 ? (
                  <p className="rounded-xl border border-gray-200 bg-gray-50 p-4 text-xs text-gray-600">
                    No numeric biomarkers were extracted from this document.
                  </p>
                ) : (
                  <div className="grid grid-cols-1 gap-3.5 md:grid-cols-2">
                    {biomarkers.map((bio, idx) => (
                      <BiomarkerRangeBar
                        key={`${bio.canonical_key || bio.name}_${idx}`}
                        biomarker={bio}
                        editable
                        onValueChange={(num, raw) => handleBiomarkerEdit(idx, num, raw)}
                      />
                    ))}
                  </div>
                )}
              </div>

              <div className="flex justify-end gap-3 border-t border-gray-100 pt-4">
                <button
                  type="button"
                  onClick={() => {
                    setPreview(null);
                    setBiomarkers([]);
                  }}
                  className="rounded-xl border border-gray-200 px-4 py-2.5 text-sm font-bold text-gray-600 hover:bg-gray-50"
                >
                  Cancel
                </button>
                <button
                  type="button"
                  disabled={submitting || biomarkers.length === 0}
                  onClick={() => void handleDeliver()}
                  className="inline-flex items-center gap-2 rounded-xl bg-forest px-5 py-2.5 text-sm font-extrabold text-white shadow-sm hover:bg-forest-dark disabled:opacity-50"
                >
                  {submitting ? (
                    <Loader2 className="h-4 w-4 animate-spin" />
                  ) : (
                    <Send className="h-4 w-4" />
                  )}
                  Verify &amp; Deliver to Patient
                </button>
              </div>
            </>
          )}
        </div>
      )}
    </div>
  );
};
