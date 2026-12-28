export type AccessRole = 'self' | 'viewOnly' | 'privileged' | 'dependent';

export type BioLensTab = 'home' | 'reports' | 'chat' | 'doctorShare' | 'family';

export type AppScreen =
  | 'onboarding'
  | 'login'
  | 'app'
  | 'reportDetail'
  | 'doctorPortal';

export type FamilyInviteType = 'inviteToMyProfile' | 'requestTheirProfile';

export type NotificationIconType =
  | 'labReport'
  | 'aiAnalysis'
  | 'familyRequest'
  | 'doctorQr'
  | 'inviteSent'
  | 'caregiverRequest';

export interface BiomarkerData {
  name: string;
  value: number;
  unit: string;
  refMin: number;
  refMax: number;
  refIntervalText: string;
  isHigh?: boolean;
  isLow?: boolean;
}

export interface LabReportModel {
  id: string;
  title: string;
  labName: string;
  date: string;
  source: string;
  abnormalCount: number;
  totalBiomarkers: number;
  biomarkers: BiomarkerData[];
  aiSummaryBullets: string[];
  isProcessing?: boolean;
  isAiAnalyzed?: boolean;
  hasAiAnalysisFailed?: boolean;
}

export interface HealthGoalModel {
  biomarkerName: string;
  startValue: number;
  currentValue: number;
  targetValue: number;
  targetDate: string;
  unit: string;
}

export interface UserProfileModel {
  fullName: string;
  username: string;
  password: string;
  email: string;
  age: string;
  gender: string;
  weight: string;
  profileImage?: string | null;
}

export interface FamilyProfileModel {
  id: string;
  name: string;
  relationship: string;
  myRelationshipToThem?: string;
  role: AccessRole;
  dob?: string;
  gender?: string;
  username?: string;
  bloodType?: string;
  notes?: string;
  iHaveAccess: boolean;
  hasAccessToMe: boolean;
}

export interface FamilyInviteModel {
  id: string;
  username: string;
  fullName: string;
  inviteType: FamilyInviteType;
  theirRelationshipToMe: string;
  myRelationshipToThem: string;
  role: AccessRole;
  sentTime: string;
  isPending?: boolean;
}

export interface DoctorSharePassModel {
  id: string;
  token: string;
  reportsCount: number;
  expiryText: string;
  timeRemaining: string;
  isRevoked: boolean;
  shortUrl: string;
  otp: string;
  reportTitles: string[];
}

export interface ChatMessageModel {
  isUser: boolean;
  text: string;
  contextReport?: string;
  comparisonBullets?: string[];
  mealTip?: string;
  hasDisclaimer?: boolean;
}

export interface NotificationItemModel {
  id: string;
  iconType: NotificationIconType;
  title: string;
  subtitle: string;
  time: string;
  isRead: boolean;
}

export interface SupportTicketModel {
  id: string;
  subject: string;
  query: string;
  isResolved: boolean;
  adminReply?: string;
  userRating?: number | null;
}

export interface TrajectorySeries {
  title: string;
  values: number[];
  labels: string[];
  refMin: number;
  refMax: number;
  refText: string;
  unit: string;
  direction: string;
  netChange: string;
}

export interface AvatarPreset {
  key: string;
  label: string;
  icon: 'spa' | 'run' | 'heart' | 'zen' | 'smile';
  color: string;
}

export type ToastVariant = 'forest' | 'warning' | 'danger' | 'info';

export interface ToastItem {
  id: string;
  title: string;
  message?: string;
  variant: ToastVariant;
}
