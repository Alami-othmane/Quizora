import type { ReactNode } from 'react';
import {
  Navigate,
  Route,
  Routes,
  useLocation,
  useSearchParams,
} from 'react-router-dom';
import { AssistancePage } from '../../features/assistance/AssistancePage';
import { ActivityPage } from '../../features/attempts/ActivityPage';
import { AttemptPage } from '../../features/attempts/AttemptPage';
import { AuthPage } from '../../features/auth/AuthPage';
import { DashboardPage } from '../../features/dashboard/DashboardPage';
import { GroupDetailPage } from '../../features/groups/GroupDetailPage';
import { GroupsPage } from '../../features/groups/GroupsPage';
import { LiveRoomPage } from '../../features/live/LiveRoomPage';
import { LiveRoomsPage } from '../../features/live/LiveRoomsPage';
import { AiQuizGeneratorPage } from '../../features/quizzes/AiQuizGeneratorPage';
import { LibraryPage } from '../../features/quizzes/LibraryPage';
import { QuizEditorPage } from '../../features/quizzes/QuizEditorPage';
import { StudioPage } from '../../features/quizzes/StudioPage';
import { WelcomePage } from '../../features/welcome/WelcomePage';
import { useAuth } from '../auth/AuthContext';
import { QuizoraLogo } from '../ui/QuizoraLogo';
import { AppShell } from './AppShell';

function SplashScreen() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center gap-4 bg-navy text-white">
      <QuizoraLogo size={56} light />
      <div className="text-lg font-extrabold tracking-tight">Quizora</div>
      <div className="h-1 w-32 overflow-hidden rounded-full bg-white/15">
        <div className="h-full w-1/2 animate-pulse rounded-full bg-teal" />
      </div>
    </div>
  );
}

function LandingRoute() {
  const { isAuthenticated } = useAuth();
  const [searchParams] = useSearchParams();
  const quizCode = searchParams.get('quiz');
  if (quizCode) {
    return (
      <Navigate to={`/library?quiz=${encodeURIComponent(quizCode)}`} replace />
    );
  }
  if (isAuthenticated) {
    return <Navigate to="/dashboard" replace />;
  }
  return <WelcomePage />;
}

function GuestAuthRoute() {
  const { isAuthenticated } = useAuth();
  const [searchParams] = useSearchParams();
  if (isAuthenticated) {
    const next = searchParams.get('next');
    const target =
      next && next.startsWith('/') && !next.startsWith('//')
        ? next
        : '/dashboard';
    return <Navigate to={target} replace />;
  }
  return <AuthPage />;
}

function RequireAuth({ children }: { children: ReactNode }) {
  const { isAuthenticated } = useAuth();
  const location = useLocation();
  if (!isAuthenticated) {
    const next = `${location.pathname}${location.search}`;
    return (
      <Navigate to={`/auth?next=${encodeURIComponent(next)}`} replace />
    );
  }
  return <>{children}</>;
}

function RequireAuthor({ children }: { children: ReactNode }) {
  const { canAuthor } = useAuth();
  if (!canAuthor) {
    return <Navigate to="/dashboard" replace />;
  }
  return <>{children}</>;
}

function RequireTeacher({ children }: { children: ReactNode }) {
  const { isTeacher } = useAuth();
  if (!isTeacher) {
    return <Navigate to="/dashboard" replace />;
  }
  return <>{children}</>;
}

export function AppRoutes() {
  const { isRestoring } = useAuth();
  if (isRestoring) {
    return <SplashScreen />;
  }

  return (
    <Routes>
      <Route path="/" element={<LandingRoute />} />
      <Route path="/auth" element={<GuestAuthRoute />} />

      <Route element={<AppShell />}>
        {/* Public guest-accessible library & shared quiz links */}
        <Route path="/library" element={<LibraryPage />} />
        <Route path="/quiz/:code" element={<LibraryPage />} />

        {/* Authenticated routes */}
        <Route
          path="/dashboard"
          element={
            <RequireAuth>
              <DashboardPage />
            </RequireAuth>
          }
        />
        <Route
          path="/activity"
          element={
            <RequireAuth>
              <ActivityPage />
            </RequireAuth>
          }
        />
        <Route
          path="/attempts/:id"
          element={
            <RequireAuth>
              <AttemptPage />
            </RequireAuth>
          }
        />
        <Route
          path="/live"
          element={
            <RequireAuth>
              <LiveRoomsPage />
            </RequireAuth>
          }
        />
        <Route
          path="/live/:id"
          element={
            <RequireAuth>
              <LiveRoomPage />
            </RequireAuth>
          }
        />

        {/* Creator & Teacher routes */}
        <Route
          path="/studio"
          element={
            <RequireAuth>
              <RequireAuthor>
                <StudioPage />
              </RequireAuthor>
            </RequireAuth>
          }
        />
        <Route
          path="/editor"
          element={
            <RequireAuth>
              <RequireAuthor>
                <QuizEditorPage />
              </RequireAuthor>
            </RequireAuth>
          }
        />
        <Route
          path="/editor/:id"
          element={
            <RequireAuth>
              <RequireAuthor>
                <QuizEditorPage />
              </RequireAuthor>
            </RequireAuth>
          }
        />
        <Route
          path="/ai-quiz"
          element={
            <RequireAuth>
              <RequireAuthor>
                <AiQuizGeneratorPage />
              </RequireAuthor>
            </RequireAuth>
          }
        />
        <Route
          path="/assistance/:quizId"
          element={
            <RequireAuth>
              <RequireAuthor>
                <AssistancePage />
              </RequireAuthor>
            </RequireAuth>
          }
        />
        <Route
          path="/reviews/:id"
          element={
            <RequireAuth>
              <RequireAuthor>
                <AttemptPage reviewMode />
              </RequireAuthor>
            </RequireAuth>
          }
        />

        {/* Teacher-only routes */}
        <Route
          path="/groups"
          element={
            <RequireAuth>
              <RequireTeacher>
                <GroupsPage />
              </RequireTeacher>
            </RequireAuth>
          }
        />
        <Route
          path="/groups/:id"
          element={
            <RequireAuth>
              <RequireTeacher>
                <GroupDetailPage />
              </RequireTeacher>
            </RequireAuth>
          }
        />
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}
