import { Check, Copy, Share2 } from 'lucide-react';
import { useState } from 'react';
import { apiClient } from '../../core/api/client';
import { Button } from '../../core/ui/Button';
import { Modal } from '../../core/ui/Modal';
import { useToast } from '../../core/ui/Toast';

export function ShareQuizModal({
  open,
  onClose,
  title,
  shareCode,
}: {
  open: boolean;
  onClose: () => void;
  title: string;
  shareCode: string;
}) {
  const { notify } = useToast();
  const [copied, setCopied] = useState(false);
  const link = apiClient.shareLink(shareCode);

  const copyLink = async () => {
    try {
      await navigator.clipboard.writeText(link);
      setCopied(true);
      notify('Lien copié dans le presse-papiers.', 'success');
      window.setTimeout(() => setCopied(false), 2000);
    } catch {
      notify('Copie impossible. Sélectionnez le lien manuellement.', 'error');
    }
  };

  const nativeShare = async () => {
    if (!navigator.share) {
      await copyLink();
      return;
    }
    try {
      await navigator.share({
        title: `Quizora — ${title}`,
        text: `Participez au quiz « ${title} » sur Quizora`,
        url: link,
      });
    } catch {
      // User dismissed share sheet.
    }
  };

  return (
    <Modal
      open={open}
      onClose={onClose}
      title="Partager le quiz"
      subtitle={title}
      maxWidth="max-w-md"
      footer={
        <>
          <Button variant="secondary" onClick={onClose}>
            Fermer
          </Button>
          {typeof navigator !== 'undefined' && 'share' in navigator && (
            <Button
              variant="secondary"
              icon={<Share2 className="h-4 w-4" />}
              onClick={() => void nativeShare()}
            >
              Partager
            </Button>
          )}
          <Button
            icon={
              copied ? (
                <Check className="h-4 w-4" />
              ) : (
                <Copy className="h-4 w-4" />
              )
            }
            onClick={() => void copyLink()}
          >
            {copied ? 'Copié' : 'Copier le lien'}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <div className="rounded-xl border border-border bg-surface-subtle p-3.5">
          <div className="text-xs font-semibold text-slate-muted">
            Code de partage
          </div>
          <div className="mt-1 font-mono text-base font-bold tracking-wider text-navy select-all">
            {shareCode}
          </div>
        </div>

        <div className="rounded-xl border border-border bg-canvas p-3.5">
          <div className="text-xs font-semibold text-slate-muted">
            Lien direct
          </div>
          <div className="mt-1 break-all font-mono text-xs text-teal-dark select-all">
            {link}
          </div>
        </div>
      </div>
    </Modal>
  );
}
