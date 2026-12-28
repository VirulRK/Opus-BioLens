import React from 'react';
import { useBioLens } from '../../context/BioLensContext';
import { AllBiomarkersModal, GoalSettingModal, TrajectoryModal } from './HomeModals';
import { PrintPreviewModal, UploadReportModal } from './ReportModals';
import { EditPassModal, QrPassModal, ReactivatePassModal } from './DoctorShareModals';
import { AddFamilyModal, RequestCenterModal } from './FamilyModals';
import {
  ChangePasswordModal,
  NotificationsModal,
  PrivacyModal,
  ProfileModal,
  SettingsModal,
  SupportModal,
  TermsModal,
} from './UtilityModals';

export const ModalHost: React.FC = () => {
  const { activeModal, setActiveModal } = useBioLens();
  if (!activeModal) return null;

  const close = () => setActiveModal(null);

  switch (activeModal.type) {
    case 'notifications':
      return <NotificationsModal onClose={close} />;
    case 'support':
      return <SupportModal onClose={close} />;
    case 'profile':
      return <ProfileModal editMode={activeModal.editMode} onClose={close} />;
    case 'settings':
      return <SettingsModal onClose={close} />;
    case 'privacy':
      return <PrivacyModal onClose={close} />;
    case 'terms':
      return <TermsModal onClose={close} />;
    case 'changePassword':
      return <ChangePasswordModal onClose={close} />;
    case 'allBiomarkers':
      return <AllBiomarkersModal onClose={close} />;
    case 'goalSetting':
      return <GoalSettingModal onClose={close} />;
    case 'trajectory':
      return <TrajectoryModal onClose={close} />;
    case 'uploadReport':
      return <UploadReportModal onClose={close} />;
    case 'printPreview':
      return <PrintPreviewModal report={activeModal.report} onClose={close} />;
    case 'qrPass':
      return <QrPassModal pass={activeModal.pass} onClose={close} />;
    case 'editPass':
      return <EditPassModal pass={activeModal.pass} onClose={close} />;
    case 'reactivatePass':
      return <ReactivatePassModal pass={activeModal.pass} onClose={close} />;
    case 'requestCenter':
      return <RequestCenterModal onClose={close} />;
    case 'addFamily':
      return <AddFamilyModal initialTab={activeModal.initialTab} onClose={close} />;
  }
};
