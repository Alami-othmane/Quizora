import { ArrowRight, PencilRuler, Sparkles } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { Modal } from '../../core/ui/Modal';

export function CreateQuizModal({
  open,
  onClose,
}: {
  open: boolean;
  onClose: () => void;
}) {
  const navigate = useNavigate();

  const choose = (path: string) => {
    onClose();
    navigate(path);
  };

  return (
    <Modal
      open={open}
      onClose={onClose}
      title="Créer un nouveau quiz"
      subtitle="Choisissez comment démarrer votre quiz."
      maxWidth="max-w-lg"
    >
      <div className="space-y-3">
        <button
          type="button"
          onClick={() => choose('/ai-quiz')}
          className="flex w-full items-center gap-4 rounded-2xl border border-teal-border bg-teal-soft/45 p-4 text-left transition-colors hover:bg-teal-soft"
        >
          <span className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl bg-teal text-white">
            <Sparkles className="h-5 w-5" />
          </span>
          <span className="min-w-0 flex-1">
            <span className="block text-sm font-bold text-navy">
              Générer avec l’IA
            </span>
            <span className="mt-0.5 block text-xs text-slate">
              Décrivez le sujet, le nombre de questions et le format (QCM,
              ouvertes ou mixte).
            </span>
          </span>
          <ArrowRight className="h-4 w-4 shrink-0 text-teal-dark" />
        </button>

        <button
          type="button"
          onClick={() => choose('/editor')}
          className="flex w-full items-center gap-4 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:bg-surface-subtle"
        >
          <span className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl bg-navy text-white">
            <PencilRuler className="h-5 w-5" />
          </span>
          <span className="min-w-0 flex-1">
            <span className="block text-sm font-bold text-navy">
              Créer manuellement
            </span>
            <span className="mt-0.5 block text-xs text-slate">
              Composez vos questions, choix de réponses, barème et durée dans
              l’éditeur complet.
            </span>
          </span>
          <ArrowRight className="h-4 w-4 shrink-0 text-slate" />
        </button>
      </div>
    </Modal>
  );
}
