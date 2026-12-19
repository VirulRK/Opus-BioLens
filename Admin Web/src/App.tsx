import { useState } from 'react';
import { AdminProvider, useAdmin } from './context/AdminContext';
import { AdminShell } from './components/layout/AdminShell';
import { LoginScreen } from './components/auth/LoginScreen';
import { OverviewPage } from './pages/OverviewPage';
import { LabsPage } from './pages/LabsPage';
import { UsersPage } from './pages/UsersPage';
import { CatalogPage } from './pages/CatalogPage';
import { SupportPage } from './pages/SupportPage';
import { CompliancePage } from './pages/CompliancePage';
import { OperationsPage } from './pages/OperationsPage';
import type { AdminNavSection } from './types/admin';

function PortalInner() {
  const { session } = useAdmin();
  const [section, setSection] = useState<AdminNavSection>('overview');

  if (!session) {
    return <LoginScreen />;
  }

  return (
    <AdminShell activeSection={section} onNavigate={setSection}>
      {section === 'overview' && <OverviewPage onNavigate={setSection} />}
      {section === 'labs' && <LabsPage />}
      {section === 'users' && <UsersPage />}
      {section === 'catalog' && <CatalogPage />}
      {section === 'support' && <SupportPage />}
      {section === 'compliance' && <CompliancePage />}
      {section === 'operations' && <OperationsPage />}
    </AdminShell>
  );
}

export function App() {
  return (
    <AdminProvider>
      <PortalInner />
    </AdminProvider>
  );
}

export default App;
