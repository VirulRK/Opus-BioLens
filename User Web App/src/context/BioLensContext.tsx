import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import {
  INITIAL_CHAT_MESSAGES,
  INITIAL_DOCTOR_PASSES,
  INITIAL_FAMILY_PROFILES,
  INITIAL_GOALS,
  INITIAL_NOTIFICATIONS,
  INITIAL_PINNED_BIOMARKERS,
  INITIAL_REPORTS,
  INITIAL_SUPPORT_TICKETS,
  INITIAL_TRAJECTORY_BIOMARKERS,
  SEED_ACCOUNTS,
} from '../data/mockData';
import type {
  AccessRole,
  AppScreen,
  BioLensTab,
  ChatMessageModel,
  DoctorSharePassModel,
  FamilyInviteModel,
  FamilyInviteType,
  FamilyProfileModel,
  HealthGoalModel,
  LabReportModel,
  NotificationItemModel,
  SupportTicketModel,
  ToastItem,
  ToastVariant,
  UserProfileModel,
} from '../types/biolens';

const STORAGE_KEY = 'biolens_react_state_v1';

export interface BioLensPersistentState {
  screen: AppScreen;
  currentTab: BioLensTab;
  selectedReportId: string | null;
  doctorPortalPassId: string | null;
  accounts: UserProfileModel[];
  currentUserUsername: string;
  switchedProfileId: string | null;
  reports: LabReportModel[];
  goals: HealthGoalModel[];
  homePinnedBiomarkers: string[];
  trajectoryBiomarkers: string[];
  selectedPinnedBiomarker: string;
  trajectoryReportsMap: Record<string, string[]>;
  chatMessages: ChatMessageModel[];
  chatContextReport: string | null;
  doctorPasses: DoctorSharePassModel[];
  selectedShareReportIds: string[];
  familyProfiles: FamilyProfileModel[];
  sentInvites: FamilyInviteModel[];
  pendingRequest: string | null;
  pendingRequestRead: boolean;
  readReportIds: string[];
  notifications: NotificationItemModel[];
  supportTickets: SupportTicketModel[];
}

function clone<T>(v: T): T {
  return JSON.parse(JSON.stringify(v)) as T;
}

function createDefaultState(): BioLensPersistentState {
  return {
    screen: 'onboarding',
    currentTab: 'home',
    selectedReportId: null,
    doctorPortalPassId: null,
    accounts: clone(SEED_ACCOUNTS),
    currentUserUsername: SEED_ACCOUNTS[0].username,
    switchedProfileId: null,
    reports: clone(INITIAL_REPORTS),
    goals: clone(INITIAL_GOALS),
    homePinnedBiomarkers: clone(INITIAL_PINNED_BIOMARKERS),
    trajectoryBiomarkers: clone(INITIAL_TRAJECTORY_BIOMARKERS),
    selectedPinnedBiomarker: 'Fasting Blood Glucose',
    trajectoryReportsMap: {},
    chatMessages: clone(INITIAL_CHAT_MESSAGES),
    chatContextReport: 'Metabolic & Lipid Panel (14 Oct 2026)',
    doctorPasses: clone(INITIAL_DOCTOR_PASSES),
    selectedShareReportIds: ['REP-01', 'REP-02'],
    familyProfiles: clone(INITIAL_FAMILY_PROFILES),
    sentInvites: [],
    pendingRequest: 'Nimal Perera',
    pendingRequestRead: false,
    readReportIds: [],
    notifications: clone(INITIAL_NOTIFICATIONS),
    supportTickets: clone(INITIAL_SUPPORT_TICKETS),
  };
}

function loadInitialState(): BioLensPersistentState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      return { ...createDefaultState(), ...JSON.parse(raw) };
    }
  } catch {
    // Fallback to clean state
  }
  return createDefaultState();
}

export function getInitials(name: string): string {
  const clean = (name || '').replace(/\(.*?\)/g, '').trim();
  const parts = clean.split(/\s+/).filter(Boolean);
  if (!parts.length) return 'BL';
  if (parts.length === 1) return parts[0][0].toUpperCase();
  return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
}

export type ActiveModalType =
  | null
  | { type: 'notifications' }
  | { type: 'support' }
  | { type: 'profile'; editMode: boolean }
  | { type: 'settings' }
  | { type: 'privacy' }
  | { type: 'terms' }
  | { type: 'changePassword' }
  | { type: 'allBiomarkers' }
  | { type: 'goalSetting' }
  | { type: 'trajectory' }
  | { type: 'uploadReport' }
  | { type: 'printPreview'; report: LabReportModel }
  | { type: 'qrPass'; pass: DoctorSharePassModel }
  | { type: 'editPass'; pass: DoctorSharePassModel }
  | { type: 'reactivatePass'; pass: DoctorSharePassModel }
  | { type: 'requestCenter' }
  | { type: 'addFamily'; initialTab: number };

interface BioLensContextValue {
  state: BioLensPersistentState;
  currentUser: UserProfileModel;
  switchedProfile: FamilyProfileModel | null;
  isSwitchedMode: boolean;
  isViewOnlyMode: boolean;
  toasts: ToastItem[];
  activeModal: ActiveModalType;
  setActiveModal: (m: ActiveModalType) => void;
  showToast: (title: string, message?: string, variant?: ToastVariant) => void;
  dismissToast: (id: string) => void;
  resetDemo: () => void;
  setScreen: (screen: AppScreen, extra?: { selectedReportId?: string | null; doctorPortalPassId?: string | null }) => void;
  setTab: (tab: BioLensTab, opts?: { chatContext?: string; preselectReportId?: string }) => void;
  loginUser: (username: string, password: string) => string | null;
  registerUser: (input: {
    fullName: string;
    username: string;
    password: string;
    age?: string;
    gender?: string;
    weight?: string;
    profileImage?: string | null;
  }) => string | null;
  logout: () => void;
  updateProfileData: (data: { fullName: string; email: string; age: string; gender: string; weight: string }) => void;
  updateProfileImage: (image: string | null) => void;
  updatePassword: (newPassword: string) => void;
  toggleHomeBiomarkerPinned: (name: string) => void;
  addOrUpdateGoal: (goal: HealthGoalModel) => void;
  removeGoal: (biomarkerName: string) => void;
  setPinnedTrajectoryBiomarker: (name: string) => void;
  addTrajectoryBiomarker: (name: string) => void;
  removeTrajectoryBiomarker: (name: string) => void;
  getTrajectoryReportsFor: (biomarker: string) => string[];
  setTrajectoryReportsFor: (biomarker: string, ids: string[]) => void;
  addReport: (report: LabReportModel) => void;
  updateReportProcessing: (id: string, patch: Partial<LabReportModel>) => void;
  removeReport: (id: string) => void;
  sendChatMessage: (text: string, attachedReportNames?: string[]) => void;
  setSelectedShareReportIds: (ids: string[]) => void;
  toggleSelectedShareReportId: (id: string) => void;
  generateDoctorPass: (reportsCount: number, duration: string, reportTitles: string[]) => DoctorSharePassModel;
  updateDoctorPass: (id: string, patch: { reportsCount: number; duration: string; reportTitles: string[] }) => void;
  revokeDoctorPass: (id: string) => void;
  reactivateDoctorPass: (id: string, duration: string) => void;
  searchUsersByUsername: (query: string) => UserProfileModel[];
  getComplementaryRelationship: (theirRole: string) => string;
  addChildProfile: (input: { name: string; relationship: string; dob: string; gender: string; bloodType: string }) => void;
  sendFamilyInvite: (input: {
    username: string;
    fullName: string;
    inviteType: FamilyInviteType;
    theirRelationshipToMe: string;
    myRelationshipToThem: string;
    role: AccessRole;
  }) => void;
  cancelSentInvite: (id: string) => void;
  approvePendingRequest: () => void;
  denyPendingRequest: () => void;
  removeFamilyProfile: (id: string) => void;
  switchProfile: (profileId: string) => void;
  switchBackToSelf: () => void;
  updateDependentProfile: (id: string, newName: string, newDob: string, newRel: string) => void;
  markAllNotificationsAsRead: () => void;
  markNotificationAsRead: (id: string) => void;
  removeNotification: (id: string) => void;
  submitSupportTicket: (subject: string, query: string) => void;
  rateSupportTicket: (id: string, rating: number) => void;
}

const BioLensContext = createContext<BioLensContextValue | null>(null);

export const BioLensProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [state, setState] = useState<BioLensPersistentState>(loadInitialState);
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const [activeModal, setActiveModal] = useState<ActiveModalType>(null);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // Ignore storage quota errors
    }
  }, [state]);

  const currentUser =
    state.accounts.find((a) => a.username.toLowerCase() === state.currentUserUsername.toLowerCase()) ||
    state.accounts[0];

  const switchedProfile = state.switchedProfileId
    ? state.familyProfiles.find((p) => p.id === state.switchedProfileId) || null
    : null;

  const isSwitchedMode = Boolean(switchedProfile);
  const isViewOnlyMode = switchedProfile?.role === 'viewOnly';

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const showToast = useCallback((title: string, message = '', variant: ToastVariant = 'forest') => {
    const id = `toast-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
    setToasts((prev) => [...prev, { id, title, message, variant }]);
    setTimeout(() => {
      setToasts((prev) => prev.filter((t) => t.id !== id));
    }, 3800);
  }, []);

  const resetDemo = useCallback(() => {
    setState(createDefaultState());
    setActiveModal(null);
  }, []);

  const setScreen = useCallback(
    (screen: AppScreen, extra?: { selectedReportId?: string | null; doctorPortalPassId?: string | null }) => {
      setState((prev) => ({
        ...prev,
        screen,
        selectedReportId: extra?.selectedReportId !== undefined ? extra.selectedReportId : prev.selectedReportId,
        doctorPortalPassId:
          extra?.doctorPortalPassId !== undefined ? extra.doctorPortalPassId : prev.doctorPortalPassId,
        readReportIds:
          screen === 'reportDetail' &&
          extra?.selectedReportId &&
          !prev.readReportIds.includes(extra.selectedReportId)
            ? [...prev.readReportIds, extra.selectedReportId]
            : prev.readReportIds,
      }));
      window.scrollTo({ top: 0, behavior: 'instant' as ScrollBehavior });
    },
    []
  );

  const setTab = useCallback((tab: BioLensTab, opts?: { chatContext?: string; preselectReportId?: string }) => {
    setState((prev) => ({
      ...prev,
      screen: 'app',
      currentTab: tab,
      readReportIds:
        tab === 'reports'
          ? Array.from(new Set([...prev.readReportIds, ...prev.reports.map((r) => r.id)]))
          : prev.readReportIds,
      pendingRequestRead: tab === 'family' ? true : prev.pendingRequestRead,
      chatContextReport: opts?.chatContext ?? prev.chatContextReport,
      selectedShareReportIds:
        opts?.preselectReportId && !prev.selectedShareReportIds.includes(opts.preselectReportId)
          ? [...prev.selectedShareReportIds, opts.preselectReportId]
          : prev.selectedShareReportIds,
    }));
    window.scrollTo({ top: 0, behavior: 'instant' as ScrollBehavior });
  }, []);

  const loginUser = useCallback(
    (username: string, password: string): string | null => {
      const u = username.trim().toLowerCase();
      const p = password.trim();
      if (!u) return 'Please enter your username.';
      if (!p) return 'Please enter your password.';
      const acc = state.accounts.find(
        (a) => a.username.toLowerCase() === u || a.fullName.toLowerCase() === u
      );
      if (!acc) return 'Account does not exist. Please check your username or sign up.';
      if (acc.password !== p) return 'Incorrect password. Please try again.';
      setState((prev) => ({
        ...prev,
        currentUserUsername: acc.username,
        switchedProfileId: null,
        screen: 'app',
        currentTab: 'home',
      }));
      return null;
    },
    [state.accounts]
  );

  const registerUser = useCallback(
    (input: {
      fullName: string;
      username: string;
      password: string;
      age?: string;
      gender?: string;
      weight?: string;
      profileImage?: string | null;
    }): string | null => {
      const cleanName = input.fullName.trim();
      const cleanUser = input.username.trim().toLowerCase();
      const cleanPass = input.password.trim();
      if (!cleanName) return 'Please enter your full name.';
      if (!cleanUser) return 'Please enter a username.';
      if (!cleanPass) return 'Please enter a password.';
      if (cleanPass.length < 4) return 'Password must be at least 4 characters long.';
      if (state.accounts.some((a) => a.username.toLowerCase() === cleanUser)) {
        return `Username '${input.username}' is already registered. Please log in or choose another.`;
      }
      const newAcc: UserProfileModel = {
        fullName: cleanName,
        username: input.username.trim(),
        password: cleanPass,
        email: `${cleanUser.replace(/\s+/g, '')}@example.com`,
        age: input.age?.trim() || '25',
        gender: input.gender?.trim() || 'Not Specified',
        weight: input.weight?.trim() || '65',
        profileImage: input.profileImage || null,
      };
      setState((prev) => ({
        ...prev,
        accounts: [...prev.accounts, newAcc],
        currentUserUsername: newAcc.username,
        switchedProfileId: null,
        screen: 'app',
        currentTab: 'home',
      }));
      return null;
    },
    [state.accounts]
  );

  const logout = useCallback(() => {
    setActiveModal(null);
    setState((prev) => ({
      ...prev,
      switchedProfileId: null,
      screen: 'login',
      currentTab: 'home',
    }));
  }, []);

  const updateProfileData = useCallback(
    (data: { fullName: string; email: string; age: string; gender: string; weight: string }) => {
      setState((prev) => ({
        ...prev,
        accounts: prev.accounts.map((a) =>
          a.username.toLowerCase() === prev.currentUserUsername.toLowerCase()
            ? {
                ...a,
                fullName: data.fullName.trim(),
                email: data.email.trim(),
                age: data.age.trim(),
                gender: data.gender.trim(),
                weight: data.weight.trim(),
              }
            : a
        ),
      }));
    },
    []
  );

  const updateProfileImage = useCallback((image: string | null) => {
    setState((prev) => ({
      ...prev,
      accounts: prev.accounts.map((a) =>
        a.username.toLowerCase() === prev.currentUserUsername.toLowerCase() ? { ...a, profileImage: image } : a
      ),
    }));
  }, []);

  const updatePassword = useCallback((newPassword: string) => {
    setState((prev) => ({
      ...prev,
      accounts: prev.accounts.map((a) =>
        a.username.toLowerCase() === prev.currentUserUsername.toLowerCase()
          ? { ...a, password: newPassword }
          : a
      ),
    }));
  }, []);

  const toggleHomeBiomarkerPinned = useCallback((name: string) => {
    setState((prev) => {
      const exists = prev.homePinnedBiomarkers.includes(name);
      if (exists && prev.homePinnedBiomarkers.length <= 1) return prev;
      return {
        ...prev,
        homePinnedBiomarkers: exists
          ? prev.homePinnedBiomarkers.filter((n) => n !== name)
          : [...prev.homePinnedBiomarkers, name],
      };
    });
  }, []);

  const addOrUpdateGoal = useCallback((goal: HealthGoalModel) => {
    setState((prev) => {
      const idx = prev.goals.findIndex(
        (g) => g.biomarkerName.toLowerCase() === goal.biomarkerName.toLowerCase()
      );
      const next = [...prev.goals];
      if (idx !== -1) next[idx] = goal;
      else next.push(goal);
      return { ...prev, goals: next };
    });
  }, []);

  const removeGoal = useCallback((biomarkerName: string) => {
    setState((prev) => ({
      ...prev,
      goals: prev.goals.filter((g) => g.biomarkerName.toLowerCase() !== biomarkerName.toLowerCase()),
    }));
  }, []);

  const setPinnedTrajectoryBiomarker = useCallback((name: string) => {
    setState((prev) => ({ ...prev, selectedPinnedBiomarker: name }));
  }, []);

  const addTrajectoryBiomarker = useCallback((name: string) => {
    setState((prev) => ({
      ...prev,
      trajectoryBiomarkers: prev.trajectoryBiomarkers.includes(name)
        ? prev.trajectoryBiomarkers
        : [...prev.trajectoryBiomarkers, name],
      selectedPinnedBiomarker: name,
    }));
  }, []);

  const removeTrajectoryBiomarker = useCallback((name: string) => {
    setState((prev) => {
      if (prev.trajectoryBiomarkers.length <= 1) return prev;
      const filtered = prev.trajectoryBiomarkers.filter((n) => n !== name);
      return {
        ...prev,
        trajectoryBiomarkers: filtered,
        selectedPinnedBiomarker:
          prev.selectedPinnedBiomarker === name ? filtered[0] : prev.selectedPinnedBiomarker,
      };
    });
  }, []);

  const getTrajectoryReportsFor = useCallback(
    (biomarker: string) => state.trajectoryReportsMap[biomarker] || state.reports.map((r) => r.id),
    [state.reports, state.trajectoryReportsMap]
  );

  const setTrajectoryReportsFor = useCallback((biomarker: string, ids: string[]) => {
    setState((prev) => ({
      ...prev,
      trajectoryReportsMap: { ...prev.trajectoryReportsMap, [biomarker]: ids },
    }));
  }, []);

  const addReport = useCallback((report: LabReportModel) => {
    setState((prev) => ({
      ...prev,
      reports: [report, ...prev.reports],
      readReportIds:
        prev.screen === 'app' && prev.currentTab === 'reports'
          ? Array.from(new Set([...prev.readReportIds, report.id]))
          : prev.readReportIds,
    }));
  }, []);

  const updateReportProcessing = useCallback((id: string, patch: Partial<LabReportModel>) => {
    setState((prev) => ({
      ...prev,
      reports: prev.reports.map((r) => (r.id === id ? { ...r, ...patch } : r)),
    }));
  }, []);

  const removeReport = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      reports: prev.reports.filter((r) => r.id !== id),
      selectedShareReportIds: prev.selectedShareReportIds.filter((rid) => rid !== id),
    }));
  }, []);

  const sendChatMessage = useCallback((text: string, attachedReportNames: string[] = []) => {
    setState((prev) => {
      const userMsg: ChatMessageModel = {
        isUser: true,
        text,
        contextReport: prev.chatContextReport ?? undefined,
      };
      const q = text.toLowerCase();
      let reply: ChatMessageModel = {
        isUser: false,
        text: 'Based on your BioLens health records:',
        comparisonBullets: [
          'Your latest Fasting Blood Glucose (115 mg/dL) remains above the 70–99 mg/dL target.',
          'LDL Cholesterol (142 mg/dL) improved from earlier baselines (168 → 142 mg/dL), though still slightly above < 130 mg/dL.',
        ],
        mealTip:
          'Incorporate local cinnamon water, moringa leaves, and fresh vegetable curries cooked with tempered spices rather than thick coconut cream.',
        hasDisclaimer: true,
      };

      if (q.includes('sri lankan') || q.includes('diet') || q.includes('meal') || q.includes('food')) {
        reply = {
          isUser: false,
          text: 'Tailored Sri Lankan dietary guidance for your Glucose (115 mg/dL) and LDL (142 mg/dL):',
          comparisonBullets: [
            'Swap polished white rice for red nadu, kurakkan roti, or traditional heirloom rice (Suwandel / Kalu Heenati) in moderate portions.',
            'Pair meals with high-fiber greens like gotukola, mukunuwenna, or karavila (bitter gourd) to blunt post-meal glucose spikes.',
            'Limit deep-fried short eats, pastries, and second-extract thick coconut milk gravies to lower LDL cholesterol.',
          ],
          mealTip:
            'Try a balanced plate: ½ leafy mallum & steamed vegetables, ¼ red dhal or grilled fish, and ¼ red nadu rice.',
          hasDisclaimer: true,
        };
      } else if (q.includes('doctor') || q.includes('question') || q.includes('hba1c')) {
        reply = {
          isUser: false,
          text: 'Key questions to bring to your upcoming physician consultation:',
          comparisonBullets: [
            'My Fasting Glucose rose from 108 to 115 mg/dL across October labs—should we check an HbA1c 3-month average?',
            'My LDL Cholesterol is 142 mg/dL while HDL is healthy at 52 mg/dL—do I need lifestyle targets alone or lipid therapy?',
            'When should I repeat my Comprehensive Metabolic & Lipid Panel to track progress toward my 99 mg/dL glucose goal?',
          ],
          mealTip: 'Use BioLens Doctor Share to generate an unbiased QR pass before your appointment.',
          hasDisclaimer: true,
        };
      } else if (q.includes('vitamin') || q.includes('hemoglobin') || q.includes('thyroid') || q.includes('tsh')) {
        reply = {
          isUser: false,
          text: 'Summary of your Vitality, Thyroid & Blood Count markers:',
          comparisonBullets: [
            'Hemoglobin (14.8 g/dL) is optimal and trending upward stably (13.8 → 14.8 g/dL).',
            '25-OH Vitamin D (34 ng/mL) crossed into the sufficient reference range (30–100 ng/mL).',
            'TSH (2.1 uIU/mL) and ALT (28 U/L) indicate balanced thyroid and liver function.',
          ],
          mealTip: 'Continue 15–20 minutes of morning sunlight and iron-rich greens like nivithi and sarana.',
          hasDisclaimer: true,
        };
      } else if (attachedReportNames.length > 0) {
        reply = {
          isUser: false,
          text: `Analyzed attached context (${attachedReportNames.join(', ')}):`,
          comparisonBullets: [
            'PII fields (Name, NIC, Contact) were automatically stripped prior to clinical summarization.',
            'Primary attention markers: Fasting Glucose (115 mg/dL, High) and LDL Cholesterol (142 mg/dL, High).',
            'Inflammation (hs-CRP 1.1 mg/L) and liver enzymes (ALT 28 U/L) remain well inside healthy intervals.',
          ],
          mealTip: 'Consistent aerobic activity (30 min brisk walk) enhances insulin receptor sensitivity.',
          hasDisclaimer: true,
        };
      }

      return { ...prev, chatMessages: [...prev.chatMessages, userMsg, reply] };
    });
  }, []);

  const setSelectedShareReportIds = useCallback((ids: string[]) => {
    setState((prev) => ({ ...prev, selectedShareReportIds: Array.from(new Set(ids)) }));
  }, []);

  const toggleSelectedShareReportId = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      selectedShareReportIds: prev.selectedShareReportIds.includes(id)
        ? prev.selectedShareReportIds.filter((x) => x !== id)
        : [...prev.selectedShareReportIds, id],
    }));
  }, []);

  const generateDoctorPass = useCallback(
    (reportsCount: number, duration: string, reportTitles: string[]): DoctorSharePassModel => {
      const tokenNumber = 100 + state.doctorPasses.length * 15;
      const passIndex = state.doctorPasses.length + 1;
      const otpCode = `BL${(tokenNumber % 89) + 10}-K${passIndex}X${(passIndex * 7) % 9}`;
      const newPass: DoctorSharePassModel = {
        id: `PASS-0${passIndex}`,
        token: `TOKEN #BL-${tokenNumber}-771`,
        reportsCount,
        expiryText: `Expires in ${duration}`,
        timeRemaining: `Active — ${duration} remaining`,
        isRevoked: false,
        shortUrl: `biolens.lk/dr/BL-${tokenNumber}`,
        otp: otpCode.length === 8 ? otpCode : 'BL84-K9X2',
        reportTitles: reportTitles.length ? reportTitles : ['Comprehensive Metabolic & Lipid Panel'],
      };
      setState((prev) => ({ ...prev, doctorPasses: [newPass, ...prev.doctorPasses] }));
      return newPass;
    },
    [state.doctorPasses.length]
  );

  const updateDoctorPass = useCallback(
    (id: string, patch: { reportsCount: number; duration: string; reportTitles: string[] }) => {
      setState((prev) => ({
        ...prev,
        doctorPasses: prev.doctorPasses.map((p) =>
          p.id === id
            ? {
                ...p,
                reportsCount: patch.reportsCount,
                expiryText: `Expires in ${patch.duration}`,
                timeRemaining: `Active — ${patch.duration} remaining`,
                reportTitles: patch.reportTitles,
                isRevoked: false,
              }
            : p
        ),
      }));
    },
    []
  );

  const revokeDoctorPass = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      doctorPasses: prev.doctorPasses.map((p) => (p.id === id ? { ...p, isRevoked: true } : p)),
    }));
  }, []);

  const reactivateDoctorPass = useCallback((id: string, duration: string) => {
    setState((prev) => ({
      ...prev,
      doctorPasses: prev.doctorPasses.map((p) =>
        p.id === id
          ? {
              ...p,
              isRevoked: false,
              expiryText: `Expires in ${duration}`,
              timeRemaining: `Active — ${duration} remaining`,
            }
          : p
      ),
    }));
  }, []);

  const searchUsersByUsername = useCallback(
    (query: string) => {
      const me = currentUser.username.toLowerCase();
      const clean = query.trim().toLowerCase().replace(/^@/, '');
      return state.accounts.filter((acc) => {
        if (acc.username.toLowerCase() === me) return false;
        if (!clean) return true;
        return acc.username.toLowerCase().includes(clean) || acc.fullName.toLowerCase().includes(clean);
      });
    },
    [currentUser.username, state.accounts]
  );

  const getComplementaryRelationship = useCallback(
    (theirRole: string) => {
      const clean = theirRole.trim().toLowerCase();
      const gender = (currentUser.gender || '').toLowerCase();
      const isMale = gender === 'male';
      const isFemale = gender === 'female';
      if (['mother', 'father', 'parent'].includes(clean)) return isMale ? 'Son' : isFemale ? 'Daughter' : 'Child';
      if (['son', 'daughter', 'child'].includes(clean)) return isMale ? 'Father' : isFemale ? 'Mother' : 'Parent';
      if (['brother', 'sister', 'sibling'].includes(clean)) return isMale ? 'Brother' : isFemale ? 'Sister' : 'Sibling';
      if (['spouse', 'partner', 'husband', 'wife'].includes(clean)) return isMale ? 'Husband' : isFemale ? 'Wife' : 'Spouse';
      if (['grandmother', 'grandfather', 'grandparent'].includes(clean))
        return isMale ? 'Grandson' : isFemale ? 'Granddaughter' : 'Grandchild';
      if (['grandson', 'granddaughter', 'grandchild'].includes(clean))
        return isMale ? 'Grandfather' : isFemale ? 'Grandmother' : 'Grandparent';
      if (clean === 'guardian') return 'Ward / Dependent';
      if (clean === 'ward' || clean === 'dependent') return 'Guardian / Caregiver';
      if (clean === 'caregiver') return 'Patient';
      return isMale ? 'Son' : isFemale ? 'Daughter' : 'Family Member';
    },
    [currentUser.gender]
  );

  const addChildProfile = useCallback(
    (input: { name: string; relationship: string; dob: string; gender: string; bloodType: string }) => {
      const cleanName = input.name.trim();
      const newChild: FamilyProfileModel = {
        id: `FAM-${Date.now() % 100000}`,
        name: cleanName,
        relationship: input.relationship.trim() || 'Child',
        myRelationshipToThem: (currentUser.gender || '').toLowerCase() === 'female' ? 'Mother' : 'Father',
        role: 'dependent',
        dob: input.dob,
        gender: input.gender || 'Not Specified',
        username: `${cleanName.toLowerCase().replace(/[^a-z0-9]/g, '_')}_jr`,
        bloodType: input.bloodType,
        iHaveAccess: true,
        hasAccessToMe: false,
      };
      setState((prev) => ({ ...prev, familyProfiles: [...prev.familyProfiles, newChild] }));
    },
    [currentUser.gender]
  );

  const sendFamilyInvite = useCallback(
    (input: {
      username: string;
      fullName: string;
      inviteType: FamilyInviteType;
      theirRelationshipToMe: string;
      myRelationshipToThem: string;
      role: AccessRole;
    }) => {
      const cleanUser = input.username.replace(/^@/, '').trim();
      const invite: FamilyInviteModel = {
        id: `INV-${Date.now()}`,
        username: cleanUser,
        fullName: input.fullName || cleanUser,
        inviteType: input.inviteType,
        theirRelationshipToMe: input.theirRelationshipToMe,
        myRelationshipToThem: input.myRelationshipToThem,
        role: input.role,
        sentTime: 'Just now',
        isPending: true,
      };
      const isInvite = input.inviteType === 'inviteToMyProfile';
      const notif: NotificationItemModel = {
        id: `NOTIF-${Date.now()}`,
        iconType: isInvite ? 'inviteSent' : 'caregiverRequest',
        title: isInvite ? 'Family Access Invite Sent' : 'Caregiver Access Request Sent',
        subtitle: isInvite
          ? `Invited @${cleanUser} (${input.theirRelationshipToMe}) to access your health data.`
          : `Requested access to @${cleanUser}'s (${input.theirRelationshipToMe}) data as their ${input.myRelationshipToThem}.`,
        time: 'Just now',
        isRead: false,
      };
      setState((prev) => ({
        ...prev,
        sentInvites: [invite, ...prev.sentInvites],
        notifications: [notif, ...prev.notifications],
      }));
    },
    []
  );

  const cancelSentInvite = useCallback((id: string) => {
    setState((prev) => ({ ...prev, sentInvites: prev.sentInvites.filter((i) => i.id !== id) }));
  }, []);

  const approvePendingRequest = useCallback(() => {
    setState((prev) => ({
      ...prev,
      familyProfiles: [
        ...prev.familyProfiles,
        {
          id: 'FAM-04',
          name: 'Nimal Perera',
          relationship: 'Brother',
          role: 'privileged',
          username: 'nimal_p',
          iHaveAccess: false,
          hasAccessToMe: true,
        },
      ],
      pendingRequest: null,
    }));
  }, []);

  const denyPendingRequest = useCallback(() => {
    setState((prev) => ({ ...prev, pendingRequest: null }));
  }, []);

  const removeFamilyProfile = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      familyProfiles: prev.familyProfiles.filter((f) => f.id !== id),
      switchedProfileId: prev.switchedProfileId === id ? null : prev.switchedProfileId,
    }));
  }, []);

  const switchProfile = useCallback((profileId: string) => {
    setState((prev) => ({ ...prev, switchedProfileId: profileId }));
  }, []);

  const switchBackToSelf = useCallback(() => {
    setState((prev) => ({ ...prev, switchedProfileId: null }));
  }, []);

  const updateDependentProfile = useCallback((id: string, newName: string, newDob: string, newRel: string) => {
    setState((prev) => ({
      ...prev,
      familyProfiles: prev.familyProfiles.map((p) =>
        p.id === id
          ? {
              ...p,
              name: newName.trim() || p.name,
              dob: newDob.trim() || p.dob,
              relationship: newRel.trim() || p.relationship,
            }
          : p
      ),
    }));
  }, []);

  const markAllNotificationsAsRead = useCallback(() => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) => ({ ...n, isRead: true })),
    }));
  }, []);

  const markNotificationAsRead = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) => (n.id === id ? { ...n, isRead: true } : n)),
    }));
  }, []);

  const removeNotification = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.filter((n) => n.id !== id),
    }));
  }, []);

  const submitSupportTicket = useCallback((subject: string, query: string) => {
    setState((prev) => ({
      ...prev,
      supportTickets: [
        {
          id: `TKT-${2100 + prev.supportTickets.length}`,
          subject: subject.trim(),
          query: query.trim(),
          isResolved: false,
          adminReply:
            'Thank you for reaching out. A BioLens medical support admin will review your query shortly.',
          userRating: null,
        },
        ...prev.supportTickets,
      ],
    }));
  }, []);

  const rateSupportTicket = useCallback((id: string, rating: number) => {
    setState((prev) => ({
      ...prev,
      supportTickets: prev.supportTickets.map((t) => (t.id === id ? { ...t, userRating: rating } : t)),
    }));
  }, []);

  return (
    <BioLensContext.Provider
      value={{
        state,
        currentUser,
        switchedProfile,
        isSwitchedMode,
        isViewOnlyMode,
        toasts,
        activeModal,
        setActiveModal,
        showToast,
        dismissToast,
        resetDemo,
        setScreen,
        setTab,
        loginUser,
        registerUser,
        logout,
        updateProfileData,
        updateProfileImage,
        updatePassword,
        toggleHomeBiomarkerPinned,
        addOrUpdateGoal,
        removeGoal,
        setPinnedTrajectoryBiomarker,
        addTrajectoryBiomarker,
        removeTrajectoryBiomarker,
        getTrajectoryReportsFor,
        setTrajectoryReportsFor,
        addReport,
        updateReportProcessing,
        removeReport,
        sendChatMessage,
        setSelectedShareReportIds,
        toggleSelectedShareReportId,
        generateDoctorPass,
        updateDoctorPass,
        revokeDoctorPass,
        reactivateDoctorPass,
        searchUsersByUsername,
        getComplementaryRelationship,
        addChildProfile,
        sendFamilyInvite,
        cancelSentInvite,
        approvePendingRequest,
        denyPendingRequest,
        removeFamilyProfile,
        switchProfile,
        switchBackToSelf,
        updateDependentProfile,
        markAllNotificationsAsRead,
        markNotificationAsRead,
        removeNotification,
        submitSupportTicket,
        rateSupportTicket,
      }}
    >
      {children}
    </BioLensContext.Provider>
  );
};

export function useBioLens(): BioLensContextValue {
  const ctx = useContext(BioLensContext);
  if (!ctx) throw new Error('useBioLens must be used inside BioLensProvider');
  return ctx;
}
