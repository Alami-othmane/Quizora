import { useState, type ReactNode } from 'react';
import {
  BookOpen,
  History,
  LayoutDashboard,
  LogIn,
  LogOut,
  PencilRuler,
  Radio,
  User,
  Users,
} from 'lucide-react';
import { Link, NavLink, Outlet, useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../api/error';
import { useAuth } from '../auth/AuthContext';
import { Badge } from '../ui/Badge';
import { Button } from '../ui/Button';
import { Modal } from '../ui/Modal';
import { QuizoraLogo } from '../ui/QuizoraLogo';
import { useToast } from '../ui/Toast';
import { getInitials, ROLE_LABELS } from '../utils/formatters';

interface NavItem {
  to: string;
  label: string;
  icon: ReactNode;
}

export function AppShell() {
  const {
    profile,
    isAuthenticated,
    canAuthor,
    isTeacher,
    logout,
    updateProfileName,
  } = useAuth();
  const { notify } = useToast();
  const navigate = useNavigate();

  const [profileOpen, setProfileOpen] = useState(false);
  const [nameInput, setNameInput] = useState('');
  const [savingName, setSavingName] = useState(false);

  const navItems: NavItem[] = isAuthenticated
    ? [
        {
          to: '/dashboard',
          label: 'Accueil',
          icon: <LayoutDashboard className="h-4 w-4" />,
        },
        {
          to: '/library',
          label: 'Bibliothèque',
          icon: <BookOpen className="h-4 w-4" />,
        },
        {
          to: '/live',
          label: 'En direct',
          icon: <Radio className="h-4 w-4" />,
        },
        {
          to: '/activity',
          label: 'Activité',
          icon: <History className="h-4 w-4" />,
        },
        ...(canAuthor
          ? [
              {
                to: '/studio',
                label: 'Studio',
                icon: <PencilRuler className="h-4 w-4" />,
              },
            ]
          : []),
        ...(isTeacher
          ? [
              {
                to: '/groups',
                label: 'Groupes',
                icon: <Users className="h-4 w-4" />,
              },
            ]
          : []),
      ]
    : [
        {
          to: '/library',
          label: 'Bibliothèque',
          icon: <BookOpen className="h-4 w-4" />,
        },
      ];

  const openProfile = () => {
    setNameInput(profile?.name ?? '');
    setProfileOpen(true);
  };

  const handleSaveName = async (event: React.FormEvent) => {
    event.preventDefault();
    const trimmed = nameInput.trim();
    if (trimmed.length < 2) {
      notify('Le nom doit contenir au moins 2 caractères.', 'error');
      return;
    }
    setSavingName(true);
    try {
      await updateProfileName(trimmed);
      notify('Profil mis à jour.', 'success');
      setProfileOpen(false);
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setSavingName(false);
    }
  };

  const handleLogout = () => {
    setProfileOpen(false);
    logout();
    navigate('/', { replace: true });
    notify('Vous avez été déconnecté.', 'info');
  };

  return (
    <div className="flex min-h-screen bg-canvas text-navy">
      {/* Desktop Sidebar */}
      <aside className="sticky top-0 hidden h-screen w-64 shrink-0 flex-col border-r border-border bg-surface lg:flex">
        <div className="flex h-16 items-center border-b border-border px-5">
          <Link
            to={isAuthenticated ? '/dashboard' : '/'}
            className="focus-visible:outline-none"
          >
            <QuizoraLogo size={34} showWordmark />
          </Link>
        </div>

        <nav className="flex-1 space-y-1 overflow-y-auto px-3 py-4">
          {navItems.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              className={({ isActive }) =>
                `flex items-center gap-3 rounded-xl px-3.5 py-2.5 text-sm font-semibold transition-colors ${
                  isActive
                    ? 'bg-teal-soft text-teal-dark'
                    : 'text-slate hover:bg-surface-subtle hover:text-navy'
                }`
              }
            >
              {item.icon}
              <span>{item.label}</span>
            </NavLink>
          ))}
        </nav>

        <div className="border-t border-border p-3">
          {isAuthenticated && profile ? (
            <button
              type="button"
              onClick={openProfile}
              className="flex w-full items-center gap-3 rounded-xl p-2.5 text-left transition-colors hover:bg-surface-subtle"
            >
              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-navy text-xs font-bold text-white">
                {getInitials(profile.name)}
              </span>
              <span className="min-w-0 flex-1">
                <span className="block truncate text-sm font-semibold text-navy">
                  {profile.name}
                </span>
                <span className="block truncate text-xs text-slate-muted">
                  {ROLE_LABELS[profile.role]}
                </span>
              </span>
            </button>
          ) : (
            <div className="space-y-2">
              <Button
                className="w-full"
                icon={<LogIn className="h-4 w-4" />}
                onClick={() => navigate('/auth')}
              >
                Se connecter
              </Button>
              <Button
                variant="secondary"
                className="w-full"
                onClick={() => navigate('/auth?mode=register')}
              >
                Créer un compte
              </Button>
            </div>
          )}
        </div>
      </aside>

      {/* Main Column */}
      <div className="flex min-w-0 flex-1 flex-col">
        {/* Mobile Header */}
        <header className="sticky top-0 z-30 flex h-14 items-center justify-between border-b border-border bg-surface/95 px-4 backdrop-blur lg:hidden">
          <Link to={isAuthenticated ? '/dashboard' : '/'}>
            <QuizoraLogo size={30} showWordmark />
          </Link>
          {isAuthenticated && profile ? (
            <button
              type="button"
              onClick={openProfile}
              aria-label="Ouvrir le profil"
              className="flex h-9 w-9 items-center justify-center rounded-xl bg-navy text-xs font-bold text-white"
            >
              {getInitials(profile.name)}
            </button>
          ) : (
            <Button
              size="sm"
              icon={<LogIn className="h-3.5 w-3.5" />}
              onClick={() => navigate('/auth')}
            >
              Connexion
            </Button>
          )}
        </header>

        <main className="mx-auto w-full max-w-6xl flex-1 px-4 py-6 pb-24 sm:px-6 lg:px-8 lg:py-8 lg:pb-10">
          <Outlet />
        </main>
      </div>

      {/* Mobile Bottom Navigation */}
      {isAuthenticated && (
        <nav className="fixed inset-x-0 bottom-0 z-30 border-t border-border bg-surface/95 px-2 py-1.5 backdrop-blur lg:hidden">
          <div className="mx-auto flex max-w-lg items-center justify-around">
            {navItems.slice(0, 5).map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                className={({ isActive }) =>
                  `flex flex-col items-center gap-1 rounded-xl px-2.5 py-1.5 text-[11px] font-semibold transition-colors ${
                    isActive ? 'text-teal-dark' : 'text-slate-muted'
                  }`
                }
              >
                {item.icon}
                <span className="truncate">{item.label}</span>
              </NavLink>
            ))}
          </div>
        </nav>
      )}

      {/* Profile Modal */}
      <Modal
        open={profileOpen}
        onClose={() => setProfileOpen(false)}
        title="Mon profil"
        subtitle={profile?.email ?? undefined}
        maxWidth="max-w-md"
        footer={
          <div className="flex w-full items-center justify-between gap-2">
            <Button
              variant="ghost"
              className="text-danger hover:bg-danger-soft hover:text-danger"
              icon={<LogOut className="h-4 w-4" />}
              onClick={handleLogout}
            >
              Se déconnecter
            </Button>
            <Button
              type="submit"
              form="profile-name-form"
              loading={savingName}
            >
              Enregistrer
            </Button>
          </div>
        }
      >
        {profile && (
          <form
            id="profile-name-form"
            onSubmit={handleSaveName}
            className="space-y-4"
          >
            <div className="flex items-center gap-3 rounded-xl bg-surface-subtle p-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-navy text-sm font-bold text-white">
                {getInitials(profile.name)}
              </div>
              <div className="min-w-0 flex-1">
                <div className="truncate text-sm font-bold text-navy">
                  {profile.name}
                </div>
                <div className="mt-1">
                  <Badge tone="teal" icon={<User className="h-3 w-3" />}>
                    {ROLE_LABELS[profile.role]}
                  </Badge>
                </div>
              </div>
            </div>

            <div>
              <label
                htmlFor="profile-name"
                className="mb-1.5 block text-xs font-semibold text-navy"
              >
                Nom affiché
              </label>
              <input
                id="profile-name"
                type="text"
                value={nameInput}
                onChange={(e) => setNameInput(e.target.value)}
                minLength={2}
                maxLength={80}
                required
                className="h-11 w-full rounded-xl border border-border bg-surface px-3.5 text-sm text-navy outline-none focus:border-teal focus:ring-2 focus:ring-teal/20"
              />
            </div>
          </form>
        )}
      </Modal>
    </div>
  );
}
