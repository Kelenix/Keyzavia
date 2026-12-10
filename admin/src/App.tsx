import { Route, Routes } from 'react-router';
import { LoginPage } from './auth/LoginPage';
import { ForgotPasswordPage, ResetPasswordPage } from './auth/PasswordPages';
import { RequireAdmin } from './auth/RequireAdmin';
import { Shell } from './layout/Shell';
import { AuditPage } from './pages/AuditPage';
import { CategoriesPage } from './pages/CategoriesPage';
import { DashboardPage } from './pages/DashboardPage';
import { FontsPage } from './pages/FontsPage';
import { NotificationsPage } from './pages/NotificationsPage';
import { PurchasesPage } from './pages/PurchasesPage';
import { SettingsPage } from './pages/SettingsPage';
import { StickerPackPage } from './pages/StickerPackPage';
import { StickersPage } from './pages/StickersPage';
import { ThemeEditorPage } from './pages/ThemeEditorPage';
import { ThemesPage } from './pages/ThemesPage';

/** INTAKE §15: sign-in, dashboard, themes and categories, fonts and stickers, notifications, sales, configuration. */
export function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/forgot-password" element={<ForgotPasswordPage />} />
      <Route element={<RequireAdmin />}>
        <Route path="/reset-password" element={<ResetPasswordPage />} />
        <Route element={<Shell />}>
          <Route index element={<DashboardPage />} />
          <Route path="themes" element={<ThemesPage />} />
          <Route path="themes/:id" element={<ThemeEditorPage />} />
          <Route path="categories" element={<CategoriesPage />} />
          <Route path="fonts" element={<FontsPage />} />
          <Route path="stickers" element={<StickersPage />} />
          <Route path="stickers/:id" element={<StickerPackPage />} />
          <Route path="notifications" element={<NotificationsPage />} />
          <Route path="purchases" element={<PurchasesPage />} />
          <Route path="settings" element={<SettingsPage />} />
          <Route path="audit" element={<AuditPage />} />
        </Route>
      </Route>
    </Routes>
  );
}
