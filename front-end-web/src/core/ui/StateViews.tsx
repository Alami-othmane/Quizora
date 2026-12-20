import type { ReactNode } from 'react';
import { AlertCircle, Inbox, Loader2, RefreshCw } from 'lucide-react';
import { Button } from './Button';

export function LoadingState({
  label = 'Chargement…',
}: {
  label?: string;
}) {
  return (
    <div className="flex flex-col items-center justify-center gap-3 rounded-2xl border border-border bg-surface py-14 text-slate">
      <Loader2 className="h-7 w-7 animate-spin text-teal" />
      <p className="text-sm font-medium">{label}</p>
    </div>
  );
}

export function ErrorState({
  message,
  onRetry,
}: {
  message: string;
  onRetry?: () => void;
}) {
  return (
    <div className="flex flex-col items-center justify-center gap-3 rounded-2xl border border-danger/20 bg-danger-soft/60 px-6 py-10 text-center">
      <AlertCircle className="h-7 w-7 text-danger" />
      <p className="max-w-md text-sm font-medium text-navy">{message}</p>
      {onRetry && (
        <Button
          variant="secondary"
          size="sm"
          icon={<RefreshCw className="h-3.5 w-3.5" />}
          onClick={onRetry}
        >
          Réessayer
        </Button>
      )}
    </div>
  );
}

export function EmptyState({
  title,
  description,
  icon,
  action,
}: {
  title: string;
  description?: string;
  icon?: ReactNode;
  action?: ReactNode;
}) {
  return (
    <div className="flex flex-col items-center justify-center gap-2.5 rounded-2xl border border-dashed border-border-strong bg-surface/70 px-6 py-12 text-center">
      <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-surface-subtle text-slate">
        {icon ?? <Inbox className="h-5 w-5" />}
      </div>
      <p className="text-sm font-semibold text-navy">{title}</p>
      {description && (
        <p className="max-w-md text-xs text-slate">{description}</p>
      )}
      {action && <div className="mt-2">{action}</div>}
    </div>
  );
}

export function RefreshButton({
  onClick,
  isRefreshing = false,
  label = 'Actualiser',
}: {
  onClick: () => void;
  isRefreshing?: boolean;
  label?: string;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={isRefreshing}
      title={label}
      aria-label={label}
      className="inline-flex h-10 items-center justify-center gap-2 rounded-xl border border-border bg-surface px-3 text-xs font-semibold text-navy transition-colors hover:bg-surface-subtle disabled:opacity-60"
    >
      <RefreshCw
        className={`h-4 w-4 text-teal-dark ${isRefreshing ? 'animate-spin' : ''}`}
      />
      <span className="hidden sm:inline">{label}</span>
    </button>
  );
}
