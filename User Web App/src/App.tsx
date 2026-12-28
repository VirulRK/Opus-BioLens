import React from 'react';
import { BioLensProvider, useBioLens } from './context/BioLensContext';
import { TopNavbar } from './components/layout/TopNavbar';
import { CaregiverBanner } from './components/layout/CaregiverBanner';
import { MobileBottomNav } from './components/layout/MobileBottomNav';
import { ToastContainer } from './components/common/ToastContainer';
import { ModalHost } from './components/modals/ModalHost';
import { OnboardingPage } from './pages/OnboardingPage';
import { LoginPage } from './pages/LoginPage';
import { HomePage } from './pages/HomePage';
import { ReportsPage } from './pages/ReportsPage';
import { ReportDetailPage } from './pages/ReportDetailPage';
import { AiChatPage } from './pages/AiChatPage';
import { DoctorSharePage } from './pages/DoctorSharePage';
import { DoctorPortalPage } from './pages/DoctorPortalPage';
import { FamilyPage } from './pages/FamilyPage';

const BioLensRouter: React.FC = () => {
  const { state } = useBioLens();

  const renderMainContent = () => {
    if (state.screen === 'reportDetail') {
      return <ReportDetailPage />;
    }

    switch (state.currentTab) {
      case 'home':
        return <HomePage />;
      case 'reports':
        return <ReportsPage />;
      case 'chat':
        return <AiChatPage />;
      case 'doctorShare':
        return <DoctorSharePage />;
      case 'family':
        return <FamilyPage />;
    }
  };

  if (state.screen === 'onboarding') {
    return <OnboardingPage />;
  }

  if (state.screen === 'login') {
    return <LoginPage />;
  }

  if (state.screen === 'doctorPortal') {
    return <DoctorPortalPage />;
  }

  return (
    <div className="app-shell">
      <TopNavbar />
      <CaregiverBanner />
      <main className="main-area">
        <div className="content-viewport">{renderMainContent()}</div>
      </main>
      <MobileBottomNav />
    </div>
  );
};

export const App: React.FC = () => {
  return (
    <BioLensProvider>
      <BioLensRouter />
      <ModalHost />
      <ToastContainer />
    </BioLensProvider>
  );
};

export default App;
