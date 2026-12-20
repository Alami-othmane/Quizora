import type { ReactNode } from 'react';

type Tone = 'teal' | 'navy' | 'success' | 'warning' | 'danger' | 'neutral';

const TONE_STYLES: Record<Tone, string> = {
  teal: 'bg-teal-soft text-teal-dark border-teal-border/60',
  navy: 'bg-navy text-white border-transparent',
  success: 'bg-success-soft text-success border-success/20',
  warning: 'bg-warning-soft text-warning border-warning/20',
  danger: 'bg-danger-soft text-danger border-danger/20',
  neutral: 'bg-surface-subtle text-slate border-border',
};

export function Badge({
  children,
  tone = 'teal',
  icon,
  className = '',
}: {
  children: ReactNode;
  tone?: Tone;
  icon?: ReactNode;
  className?: string;
}) {
  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1 text-xs font-semibold leading-none ${TONE_STYLES[tone]} ${className}`}
    >
      {icon}
      <span>{children}</span>
    </span>
  );
}
