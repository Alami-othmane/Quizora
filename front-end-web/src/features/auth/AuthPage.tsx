import { useState } from 'react';
import {
  ArrowLeft,
  Eye,
  EyeOff,
  GraduationCap,
  Lock,
  Mail,
  PencilRuler,
  User,
} from 'lucide-react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { useAuth } from '../../core/auth/AuthContext';
import { Button } from '../../core/ui/Button';
import { QuizoraLogo } from '../../core/ui/QuizoraLogo';
import { useToast } from '../../core/ui/Toast';

export function AuthPage() {
  const [searchParams, setSearchParams] = useSearchParams();
  const isRegister = searchParams.get('mode') === 'register';
  const nextPath = searchParams.get('next');

  const { login, register } = useAuth();
  const { notify } = useToast();
  const navigate = useNavigate();

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [role, setRole] = useState<'PARTICIPANT' | 'CREATOR'>('PARTICIPANT');
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const switchMode = (registerMode: boolean) => {
    setError(null);
    const next = new URLSearchParams(searchParams);
    if (registerMode) {
      next.set('mode', 'register');
    } else {
      next.delete('mode');
    }
    setSearchParams(next, { replace: true });
  };

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      if (isRegister) {
        await register({
          name: name.trim(),
          email: email.trim(),
          password,
          role,
        });
        notify('Compte créé avec succès.', 'success');
      } else {
        await login({
          email: email.trim(),
          password,
        });
        notify('Connexion réussie.', 'success');
      }
      const safeTarget =
        nextPath && nextPath.startsWith('/') && !nextPath.startsWith('//')
          ? nextPath
          : '/dashboard';
      navigate(safeTarget, { replace: true });
    } catch (err) {
      setError(getErrorMessage(err));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="flex min-h-screen flex-col bg-canvas text-navy">
      <header className="mx-auto flex h-16 w-full max-w-5xl items-center justify-between px-4 sm:px-6">
        <Link to="/">
          <QuizoraLogo size={32} showWordmark />
        </Link>
        <Link
          to="/library"
          className="inline-flex items-center gap-1.5 text-sm font-semibold text-slate hover:text-navy"
        >
          <ArrowLeft className="h-4 w-4" />
          Bibliothèque publique
        </Link>
      </header>

      <main className="mx-auto flex w-full max-w-md flex-1 flex-col justify-center px-4 py-8">
        <div className="rounded-3xl border border-border bg-surface p-6 shadow-sm sm:p-8">
          <div className="mb-6">
            <h1 className="text-2xl font-extrabold text-navy">
              {isRegister ? 'Créer un compte' : 'Bon retour sur Quizora'}
            </h1>
            <p className="mt-1 text-sm text-slate">
              {isRegister
                ? 'Rejoignez des compétitions ou créez vos propres quiz.'
                : 'Connectez-vous pour accéder à votre espace personnel.'}
            </p>
          </div>

          {/* Mode Toggle */}
          <div className="mb-6 grid grid-cols-2 rounded-xl bg-surface-subtle p-1">
            <button
              type="button"
              onClick={() => switchMode(false)}
              className={`rounded-lg py-2 text-xs font-bold transition-colors ${
                !isRegister
                  ? 'bg-surface text-navy shadow-xs'
                  : 'text-slate hover:text-navy'
              }`}
            >
              Se connecter
            </button>
            <button
              type="button"
              onClick={() => switchMode(true)}
              className={`rounded-lg py-2 text-xs font-bold transition-colors ${
                isRegister
                  ? 'bg-surface text-navy shadow-xs'
                  : 'text-slate hover:text-navy'
              }`}
            >
              Inscription
            </button>
          </div>

          {error && (
            <div className="mb-4 rounded-xl border border-danger/25 bg-danger-soft px-3.5 py-2.5 text-xs font-medium text-danger">
              {error}
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            {isRegister && (
              <div>
                <label
                  htmlFor="auth-name"
                  className="mb-1.5 block text-xs font-semibold text-navy"
                >
                  Nom complet
                </label>
                <div className="relative">
                  <User className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-muted" />
                  <input
                    id="auth-name"
                    type="text"
                    required
                    minLength={2}
                    maxLength={80}
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    placeholder="Ex. Salma Benali"
                    className="h-11 w-full rounded-xl border border-border bg-canvas/50 pr-3.5 pl-10 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20"
                  />
                </div>
              </div>
            )}

            <div>
              <label
                htmlFor="auth-email"
                className="mb-1.5 block text-xs font-semibold text-navy"
              >
                Adresse e-mail
              </label>
              <div className="relative">
                <Mail className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-muted" />
                <input
                  id="auth-email"
                  type="email"
                  required
                  autoComplete="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="vous@exemple.com"
                  className="h-11 w-full rounded-xl border border-border bg-canvas/50 pr-3.5 pl-10 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20"
                />
              </div>
            </div>

            <div>
              <label
                htmlFor="auth-password"
                className="mb-1.5 block text-xs font-semibold text-navy"
              >
                Mot de passe
              </label>
              <div className="relative">
                <Lock className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-muted" />
                <input
                  id="auth-password"
                  type={showPassword ? 'text' : 'password'}
                  required
                  minLength={isRegister ? 8 : 1}
                  autoComplete={
                    isRegister ? 'new-password' : 'current-password'
                  }
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder={
                    isRegister ? 'Minimum 8 caractères' : 'Votre mot de passe'
                  }
                  className="h-11 w-full rounded-xl border border-border bg-canvas/50 pr-10 pl-10 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((prev) => !prev)}
                  aria-label={
                    showPassword
                      ? 'Masquer le mot de passe'
                      : 'Afficher le mot de passe'
                  }
                  className="absolute top-1/2 right-3 -translate-y-1/2 text-slate-muted hover:text-navy"
                >
                  {showPassword ? (
                    <EyeOff className="h-4 w-4" />
                  ) : (
                    <Eye className="h-4 w-4" />
                  )}
                </button>
              </div>
            </div>

            {isRegister && (
              <div>
                <span className="mb-1.5 block text-xs font-semibold text-navy">
                  Votre profil
                </span>
                <div className="grid grid-cols-2 gap-2.5">
                  <button
                    type="button"
                    onClick={() => setRole('PARTICIPANT')}
                    className={`flex flex-col items-start gap-1 rounded-xl border p-3 text-left transition-colors ${
                      role === 'PARTICIPANT'
                        ? 'border-teal bg-teal-soft text-navy'
                        : 'border-border bg-surface text-slate hover:bg-surface-subtle'
                    }`}
                  >
                    <GraduationCap className="h-4 w-4 text-teal-dark" />
                    <span className="text-xs font-bold">Participant</span>
                    <span className="text-[11px] text-slate">
                      Passer des quiz & jouer
                    </span>
                  </button>
                  <button
                    type="button"
                    onClick={() => setRole('CREATOR')}
                    className={`flex flex-col items-start gap-1 rounded-xl border p-3 text-left transition-colors ${
                      role === 'CREATOR'
                        ? 'border-teal bg-teal-soft text-navy'
                        : 'border-border bg-surface text-slate hover:bg-surface-subtle'
                    }`}
                  >
                    <PencilRuler className="h-4 w-4 text-teal-dark" />
                    <span className="text-xs font-bold">Créateur</span>
                    <span className="text-[11px] text-slate">
                      Créer, publier & animer
                    </span>
                  </button>
                </div>
              </div>
            )}

            <Button
              type="submit"
              size="lg"
              loading={submitting}
              className="mt-2 w-full"
            >
              {isRegister ? 'Créer mon compte' : 'Se connecter'}
            </Button>
          </form>
        </div>
      </main>
    </div>
  );
}
