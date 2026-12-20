import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { ArrowRight, ArrowUpRight, Clock } from 'lucide-react';
import { Link, useNavigate } from 'react-router-dom';
import { Button } from '../../core/ui/Button';
import { QuizoraLogo } from '../../core/ui/QuizoraLogo';
import {
  DIFFICULTY_LABELS,
  formatDuration,
  getCategoryImage,
} from '../../core/utils/formatters';
import { quizApi } from '../quizzes/quizApi';

const ROLES_OVERVIEW = [
  {
    title: 'Réviser à son rythme',
    body: 'Des quiz chronométrés en QCM ou questions ouvertes, avec historique complet de vos tentatives et corrections détaillées.',
  },
  {
    title: 'Animer en direct',
    body: 'Ouvrez un salon avec un code à 8 caractères : chaque participant répond en temps réel sur un chrono synchronisé.',
  },
  {
    title: 'Suivre une classe',
    body: 'Rédigez vos sujets, importez depuis Excel ou PDF, assignez des devoirs par groupe et exportez les résultats en CSV.',
  },
];

export function WelcomePage() {
  const navigate = useNavigate();
  const [shareCode, setShareCode] = useState('');

  const popularQuery = useQuery({
    queryKey: ['welcome-popular'],
    queryFn: () => quizApi.fetchPopular(),
    retry: false,
  });

  const handleOpenCode = (event: React.FormEvent) => {
    event.preventDefault();
    const cleaned = shareCode.trim();
    if (!cleaned) return;
    navigate(`/quiz/${encodeURIComponent(cleaned)}`);
  };

  const quizzes = popularQuery.data?.slice(0, 4) ?? [];

  return (
    <div className="flex min-h-screen flex-col bg-canvas text-navy">
      {/* Header */}
      <header className="border-b border-border bg-surface">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-4 sm:px-6">
          <Link to="/" className="focus-visible:outline-none">
            <QuizoraLogo size={32} showWordmark />
          </Link>

          <nav
            aria-label="Navigation principale"
            className="flex items-center gap-1 sm:gap-2"
          >
            <Link
              to="/library"
              className="rounded-lg px-3 py-2 text-sm font-medium text-slate transition-colors hover:text-navy"
            >
              Bibliothèque
            </Link>
            <Link
              to="/auth"
              className="rounded-lg px-3 py-2 text-sm font-semibold text-navy transition-colors hover:bg-surface-subtle"
            >
              Se connecter
            </Link>
            <Button
              size="sm"
              onClick={() => navigate('/auth?mode=register')}
              className="ml-1 hidden sm:inline-flex"
            >
              Créer un compte
            </Button>
          </nav>
        </div>
      </header>

      {/* Main Content */}
      <main className="mx-auto w-full max-w-6xl flex-1 px-4 sm:px-6">
        {/* Hero */}
        <section className="grid items-start gap-12 py-12 lg:grid-cols-12 lg:py-20">
          <div className="lg:col-span-7 lg:pr-6">
            <h1 className="text-[2.1rem] font-extrabold leading-[1.1] tracking-[-0.03em] text-navy sm:text-[3.1rem]">
              Des quiz clairs pour apprendre, évaluer et animer vos cours.
            </h1>

            <p className="mt-5 max-w-[54ch] text-base leading-relaxed text-slate sm:text-[1.0625rem]">
              Parcourez la bibliothèque publique, participez à une session en
              direct ou créez vos propres évaluations avec suivi par groupe —
              sur web comme sur mobile.
            </p>

            <div className="mt-8 flex flex-wrap items-center gap-3">
              <Button
                size="lg"
                icon={<ArrowRight className="h-4 w-4" />}
                onClick={() => navigate('/auth?mode=register')}
              >
                Créer un compte
              </Button>
              <Button
                variant="secondary"
                size="lg"
                onClick={() => navigate('/library')}
              >
                Parcourir les quiz
              </Button>
            </div>

            {/* Direct share-code opener */}
            <form
              onSubmit={handleOpenCode}
              className="mt-10 max-w-md border-t border-border pt-6"
            >
              <label
                htmlFor="welcome-share-code"
                className="block text-xs font-semibold text-navy"
              >
                Vous avez reçu un code de quiz privé ?
              </label>
              <div className="mt-2 flex gap-2">
                <input
                  id="welcome-share-code"
                  type="text"
                  value={shareCode}
                  onChange={(e) => setShareCode(e.target.value)}
                  placeholder="Entrez le code de partage"
                  className="h-10 flex-1 rounded-xl border border-border bg-surface px-3.5 text-sm text-navy placeholder:text-slate-muted outline-none focus:border-teal focus:ring-2 focus:ring-teal/20"
                />
                <Button
                  type="submit"
                  variant="navy"
                  size="sm"
                  className="h-10 px-4"
                  disabled={!shareCode.trim()}
                >
                  Ouvrir
                </Button>
              </div>
            </form>
          </div>

          {/* Right: Real Public Quiz Catalog Ledger */}
          <div className="lg:col-span-5">
            <div className="overflow-hidden rounded-2xl border border-border bg-surface">
              <div className="flex items-center justify-between border-b border-border px-5 py-3.5">
                <h2 className="text-sm font-bold text-navy">
                  Dans la bibliothèque publique
                </h2>
                <Link
                  to="/library"
                  className="inline-flex items-center gap-1 text-xs font-semibold text-teal-dark hover:underline"
                >
                  Tout voir
                  <ArrowUpRight className="h-3.5 w-3.5" />
                </Link>
              </div>

              {popularQuery.isLoading ? (
                <div className="divide-y divide-border">
                  {[0, 1, 2, 3].map((idx) => (
                    <div
                      key={idx}
                      className="flex items-center gap-3.5 px-5 py-4"
                    >
                      <div className="h-11 w-11 shrink-0 animate-pulse rounded-lg bg-surface-subtle" />
                      <div className="flex-1 space-y-2">
                        <div className="h-3.5 w-3/4 animate-pulse rounded bg-surface-subtle" />
                        <div className="h-3 w-1/2 animate-pulse rounded bg-surface-subtle" />
                      </div>
                    </div>
                  ))}
                </div>
              ) : quizzes.length > 0 ? (
                <ul className="divide-y divide-border">
                  {quizzes.map((quiz) => (
                    <li key={quiz.id}>
                      <Link
                        to="/library"
                        className="group flex items-center gap-3.5 px-5 py-3.5 transition-colors hover:bg-canvas"
                      >
                        <img
                          src={getCategoryImage(quiz.subject)}
                          alt={quiz.subject}
                          className="h-11 w-11 shrink-0 rounded-lg object-cover"
                        />
                        <div className="min-w-0 flex-1">
                          <div className="truncate text-sm font-semibold text-navy group-hover:text-teal-dark">
                            {quiz.title}
                          </div>
                          <div className="mt-0.5 flex flex-wrap items-center gap-x-2.5 gap-y-0.5 text-xs text-slate-muted">
                            <span>{quiz.subject}</span>
                            <span>·</span>
                            <span>{quiz.questionCount} questions</span>
                            <span>·</span>
                            <span className="inline-flex items-center gap-1 tabular-nums">
                              <Clock className="h-3 w-3" />
                              {formatDuration(quiz.durationSeconds)}
                            </span>
                          </div>
                        </div>
                        <span className="shrink-0 text-xs font-semibold text-slate">
                          {DIFFICULTY_LABELS[quiz.difficulty]}
                        </span>
                      </Link>
                    </li>
                  ))}
                </ul>
              ) : (
                <div className="px-5 py-10 text-center">
                  <p className="text-sm font-medium text-navy">
                    Consultez les quiz publiés par les enseignants et créateurs.
                  </p>
                  <p className="mt-1 text-xs text-slate">
                    Accès libre en lecture sans compte requis.
                  </p>
                  <Button
                    variant="secondary"
                    size="sm"
                    className="mt-4"
                    onClick={() => navigate('/library')}
                  >
                    Ouvrir la bibliothèque
                  </Button>
                </div>
              )}
            </div>
          </div>
        </section>

        {/* Three-Column Editorial Overview (No card boxes, no decorative icons) */}
        <section
          aria-label="Usages de Quizora"
          className="border-t border-border py-12 lg:py-16"
        >
          <div className="grid gap-10 md:grid-cols-3 md:gap-12">
            {ROLES_OVERVIEW.map((item) => (
              <div key={item.title}>
                <h2 className="text-base font-bold tracking-[-0.015em] text-navy">
                  {item.title}
                </h2>
                <p className="mt-2.5 text-sm leading-relaxed text-slate">
                  {item.body}
                </p>
              </div>
            ))}
          </div>
        </section>
      </main>

      {/* Minimal Footer */}
      <footer className="border-t border-border bg-surface">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-4 py-5 text-xs text-slate-muted sm:px-6">
          <span className="font-semibold text-navy">Quizora</span>
          <div className="flex items-center gap-5">
            <Link to="/library" className="hover:text-navy">
              Bibliothèque
            </Link>
            <Link to="/auth" className="hover:text-navy">
              Connexion
            </Link>
            <Link to="/auth?mode=register" className="hover:text-navy">
              Créer un compte
            </Link>
          </div>
        </div>
      </footer>
    </div>
  );
}
