import type { ReactNode } from 'react';

export function Panel({
  children,
  className = '',
}: {
  children: ReactNode;
  className?: string;
}) {
  return (
    <div
      className={`rounded-2xl border border-border bg-surface p-5 ${className}`}
    >
      {children}
    </div>
  );
}

export function MetricCard({
  label,
  value,
  icon,
  tone = 'teal',
  onClick,
}: {
  label: string;
  value: string | number;
  icon: ReactNode;
  tone?: 'teal' | 'navy' | 'warning' | 'success';
  onClick?: () => void;
}) {
  const toneClasses = {
    teal: 'bg-teal-soft text-teal-dark',
    navy: 'bg-surface-subtle text-navy',
    warning: 'bg-warning-soft text-warning',
    success: 'bg-success-soft text-success',
  }[tone];

  const Tag = onClick ? 'button' : 'div';
  return (
    <Tag
      type={onClick ? 'button' : undefined}
      onClick={onClick}
      className={`flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors ${
        onClick ? 'hover:border-teal-border hover:bg-teal-soft/30' : ''
      }`}
    >
      <div
        className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-xl ${toneClasses}`}
      >
        {icon}
      </div>
      <div className="min-w-0">
        <div className="truncate text-xs font-medium text-slate-muted">
          {label}
        </div>
        <div className="tabular-nums text-xl font-bold text-navy">{value}</div>
      </div>
    </Tag>
  );
}

export function SectionHeader({
  title,
  icon,
  action,
}: {
  title: string;
  icon?: ReactNode;
  action?: ReactNode;
}) {
  return (
    <div className="mb-3.5 flex items-center justify-between gap-3">
      <h2 className="flex items-center gap-2 text-base font-bold text-navy">
        {icon && <span className="text-teal-dark">{icon}</span>}
        <span>{title}</span>
      </h2>
      {action}
    </div>
  );
}
