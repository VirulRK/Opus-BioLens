import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { LabShell } from './components/LabShell';
import { LabProvider, useLab } from './context/LabContext';
import { BranchPage } from './pages/BranchPage';
import { DashboardPage } from './pages/DashboardPage';
import { DeliveriesPage } from './pages/DeliveriesPage';
import { LoginPage } from './pages/LoginPage';
import { UploadReportPage } from './pages/UploadReportPage';

const ProtectedRoutes: React.FC = () => {
  const { session } = useLab();
  if (!session) {
    return <Navigate to="/login" replace />;
  }
  return <LabShell />;
};

const LoginGuard: React.FC = () => {
  const { session } = useLab();
  if (session) {
    return <Navigate to="/dashboard" replace />;
  }
  return <LoginPage />;
};

export const App: React.FC = () => (
  <LabProvider>
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={<LoginGuard />} />
        <Route element={<ProtectedRoutes />}>
          <Route path="/dashboard" element={<DashboardPage />} />
          <Route path="/upload" element={<UploadReportPage />} />
          <Route path="/deliveries" element={<DeliveriesPage />} />
          <Route path="/branch" element={<BranchPage />} />
        </Route>
        <Route path="*" element={<Navigate to="/dashboard" replace />} />
      </Routes>
    </BrowserRouter>
  </LabProvider>
);

export default App;
