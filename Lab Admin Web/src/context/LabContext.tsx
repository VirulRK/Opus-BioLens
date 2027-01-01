import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import {
  createLabDelivery,
  extractReportPreview,
  fetchDeliveries,
  fetchLabBranch,
  LabApiError,
  lookupPatients,
  updateLabBranch,
} from '../api/labApi';
import { DEMO_BRANCH_PROFILE, DEMO_DELIVERIES, DEMO_PATIENTS } from '../data/demoSeed';
import type {
  DeliveryStatus,
  LabBiomarker,
  LabBranchProfile,
  LabDashboardStats,
  LabDeliveryRecord,
  LabExtractPreview,
  LabPatientCandidate,
  LabStaffSession,
  LabToast,
} from '../types/lab';
import { computeDashboardStats, mobileMatchesQuery } from '../utils/labMetrics';

interface LabContextValue {
  session: LabStaffSession | null;
  apiMode: 'live' | 'demo';
  branch: LabBranchProfile;
  deliveries: LabDeliveryRecord[];
  stats: LabDashboardStats;
  loading: boolean;
  toasts: LabToast[];
  login: (email: string, staffName: string) => void;
  logout: () => void;
  refreshData: () => Promise<void>;
  searchPatients: (query: string) => Promise<LabPatientCandidate[]>;
  runOcrPreview: (file: File, pdfPassword?: string) => Promise<LabExtractPreview>;
  pushDelivery: (payload: {
    target_user_id: string;
    target_profile_id: string;
    patient_mobile: string;
    patient_name?: string | null;
    report_title: string;
    test_date: string;
    filename: string;
    report_hash: string;
    status: DeliveryStatus;
    biomarkers: LabBiomarker[];
    notes?: string | null;
  }) => Promise<LabDeliveryRecord>;
  saveBranch: (
    updates: Partial<Pick<LabBranchProfile, 'branch_name' | 'address' | 'phone' | 'email'>>
  ) => Promise<void>;
  pushToast: (kind: LabToast['kind'], message: string) => void;
  dismissToast: (id: string) => void;
}

const SESSION_KEY = 'biolens_lab_admin_session';

const LabContext = createContext<LabContextValue | null>(null);

export const LabProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [session, setSession] = useState<LabStaffSession | null>(() => {
    try {
      const raw = sessionStorage.getItem(SESSION_KEY);
      return raw ? (JSON.parse(raw) as LabStaffSession) : null;
    } catch {
      return null;
    }
  });
  const [apiMode, setApiMode] = useState<'live' | 'demo'>('demo');
  const [branch, setBranch] = useState<LabBranchProfile>(DEMO_BRANCH_PROFILE);
  const [deliveries, setDeliveries] = useState<LabDeliveryRecord[]>(DEMO_DELIVERIES);
  const [stats, setStats] = useState<LabDashboardStats>(() =>
    computeDashboardStats(DEMO_DELIVERIES)
  );
  const [loading, setLoading] = useState(false);
  const [toasts, setToasts] = useState<LabToast[]>([]);

  const pushToast = useCallback((kind: LabToast['kind'], message: string) => {
    const id = `${Date.now()}_${Math.random().toString(36).slice(2, 7)}`;
    setToasts((prev) => [...prev, { id, kind, message }]);
    window.setTimeout(() => {
      setToasts((prev) => prev.filter((t) => t.id !== id));
    }, 4500);
  }, []);

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const refreshData = useCallback(async () => {
    const labId = session?.labId || DEMO_BRANCH_PROFILE.lab_id;
    setLoading(true);
    try {
      const [branchRes, delivRes] = await Promise.all([
        fetchLabBranch(labId),
        fetchDeliveries(labId),
      ]);
      setBranch(branchRes);
      setDeliveries(delivRes.deliveries);
      setStats(delivRes.stats);
      setApiMode('live');
    } catch {
      // Keep explicit Demo Mode when local backend is not running
      setApiMode('demo');
    } finally {
      setLoading(false);
    }
  }, [session?.labId]);

  useEffect(() => {
    if (session) {
      void refreshData();
    }
  }, [session, refreshData]);

  const login = useCallback((email: string, staffName: string) => {
    const next: LabStaffSession = {
      email: email.trim().toLowerCase(),
      staffName: staffName.trim() || 'Lab Technician',
      role: 'lab_admin',
      labId: DEMO_BRANCH_PROFILE.lab_id,
    };
    setSession(next);
    sessionStorage.setItem(SESSION_KEY, JSON.stringify(next));
  }, []);

  const logout = useCallback(() => {
    setSession(null);
    sessionStorage.removeItem(SESSION_KEY);
  }, []);

  const searchPatients = useCallback(
    async (query: string): Promise<LabPatientCandidate[]> => {
      const digits = query.replace(/\D+/g, '');
      if (!digits) return [];
      if (apiMode === 'live') {
        try {
          return await lookupPatients(query);
        } catch {
          // Fallback to demo patient list if unreachable
        }
      }
      return DEMO_PATIENTS.filter((p) => mobileMatchesQuery(p.mobile_number, query));
    },
    [apiMode]
  );

  const runOcrPreview = useCallback(
    async (file: File, pdfPassword?: string): Promise<LabExtractPreview> => {
      try {
        return await extractReportPreview(file, pdfPassword);
      } catch (err) {
        if (err instanceof LabApiError) {
          throw err;
        }
        // Offline demo extraction fallback so UI preview still works without local server
        pushToast(
          'info',
          'OCR backend unreachable — showing simulated biomarker preview (Demo Mode).'
        );
        return {
          filename: file.name,
          report_hash: `demo_${Date.now()}`,
          title: file.name.replace(/\.[^.]+$/, '').replace(/[_-]+/g, ' ') || 'Lab Report',
          test_date: new Date().toISOString().slice(0, 10),
          is_medical_report: true,
          quality_decision: 'accepted',
          ocr_engine: 'demo-preview',
          biomarkers: [
            {
              canonical_key: 'fasting_glucose',
              loinc_code: '1558-6',
              name: 'Fasting Blood Glucose',
              value_raw: '108',
              value_numeric: 108,
              unit: 'mg/dL',
              ref_min: 70,
              ref_max: 99,
              reference_range: '70 - 99',
              status: 'high',
              is_high: true,
            },
            {
              canonical_key: 'hemoglobin',
              loinc_code: '718-7',
              name: 'Hemoglobin (Hb)',
              value_raw: '14.5',
              value_numeric: 14.5,
              unit: 'g/dL',
              ref_min: 12,
              ref_max: 17.5,
              reference_range: '12.0 - 17.5',
              status: 'normal',
            },
            {
              canonical_key: 'ldl_cholesterol',
              loinc_code: '13457-7',
              name: 'LDL Cholesterol',
              value_raw: '124',
              value_numeric: 124,
              unit: 'mg/dL',
              ref_min: 0,
              ref_max: 129,
              reference_range: '0 - 129',
              status: 'normal',
            },
          ],
          warnings: [],
        };
      }
    },
    [pushToast]
  );

  const pushDelivery = useCallback(
    async (payload: {
      target_user_id: string;
      target_profile_id: string;
      patient_mobile: string;
      patient_name?: string | null;
      report_title: string;
      test_date: string;
      filename: string;
      report_hash: string;
      status: DeliveryStatus;
      biomarkers: LabBiomarker[];
      notes?: string | null;
    }): Promise<LabDeliveryRecord> => {
      const labId = session?.labId || branch.lab_id;
      if (apiMode === 'live') {
        const created = await createLabDelivery(labId, payload);
        await refreshData();
        return created;
      }

      const abnormalCount = payload.biomarkers.filter(
        (b) => b.status === 'high' || b.status === 'low' || b.is_high || b.is_low
      ).length;
      const localRecord: LabDeliveryRecord = {
        id: `del_${Date.now()}`,
        lab_id: labId,
        lab_name: branch.lab_name,
        report_id: payload.status === 'delivered' ? `rep_${Date.now()}` : null,
        target_user_id: payload.target_user_id,
        target_profile_id: payload.target_profile_id,
        patient_mobile: payload.patient_mobile,
        patient_name: payload.patient_name ?? null,
        report_title: payload.report_title,
        test_date: payload.test_date,
        filename: payload.filename,
        report_hash: payload.report_hash || `hash_${Date.now()}`,
        status: payload.status,
        biomarker_count: payload.biomarkers.length,
        abnormal_count: abnormalCount,
        biomarkers: payload.biomarkers,
        notes: payload.notes ?? null,
        delivered_at: new Date().toISOString(),
      };
      setDeliveries((prev) => {
        const next = [localRecord, ...prev];
        setStats(computeDashboardStats(next));
        return next;
      });
      return localRecord;
    },
    [apiMode, branch.lab_id, branch.lab_name, refreshData, session?.labId]
  );

  const saveBranch = useCallback(
    async (
      updates: Partial<Pick<LabBranchProfile, 'branch_name' | 'address' | 'phone' | 'email'>>
    ) => {
      const labId = session?.labId || branch.lab_id;
      if (apiMode === 'live') {
        const updated = await updateLabBranch(labId, updates);
        setBranch(updated);
      } else {
        setBranch((prev) => ({ ...prev, ...updates }));
      }
      pushToast('success', 'Lab branch details updated.');
    },
    [apiMode, branch.lab_id, pushToast, session?.labId]
  );

  return (
    <LabContext.Provider
      value={{
        session,
        apiMode,
        branch,
        deliveries,
        stats,
        loading,
        toasts,
        login,
        logout,
        refreshData,
        searchPatients,
        runOcrPreview,
        pushDelivery,
        saveBranch,
        pushToast,
        dismissToast,
      }}
    >
      {children}
    </LabContext.Provider>
  );
};

export function useLab(): LabContextValue {
  const ctx = useContext(LabContext);
  if (!ctx) {
    throw new Error('useLab must be used inside LabProvider.');
  }
  return ctx;
}
