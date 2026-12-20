import type {
  AiQuestionTypeMode,
  AttemptStatus,
  LiveRoomState,
  QuizDifficulty,
  QuizVisibility,
  RoomConnectionStatus,
  UserRole,
} from '../types/models';

export const ROLE_LABELS: Record<UserRole, string> = {
  PARTICIPANT: 'Participant',
  CREATOR: 'Créateur',
  TEACHER: 'Enseignant',
};

export const DIFFICULTY_LABELS: Record<QuizDifficulty, string> = {
  EASY: 'Facile',
  MEDIUM: 'Moyen',
  HARD: 'Difficile',
};

export const VISIBILITY_LABELS: Record<QuizVisibility, string> = {
  PUBLIC: 'Public',
  PRIVATE: 'Privé',
};

export const AI_QUESTION_TYPE_LABELS: Record<AiQuestionTypeMode, string> = {
  MCQ: 'QCM uniquement',
  OPEN: 'Questions ouvertes',
  MIXED: 'Mixte (QCM + Ouvertes)',
};

export const ATTEMPT_STATUS_LABELS: Record<AttemptStatus, string> = {
  ACTIVE: 'En cours',
  PENDING_REVIEW: 'En attente de correction',
  COMPLETED: 'Terminé',
};

export const LIVE_STATE_LABELS: Record<LiveRoomState, string> = {
  LOBBY: 'Salle d’attente',
  ACTIVE: 'En direct',
  REVEAL: 'Correction',
  FINISHED: 'Terminé',
  CANCELLED: 'Annulé',
};

export const CONNECTION_STATUS_LABELS: Record<RoomConnectionStatus, string> = {
  connecting: 'Connexion au salon…',
  synchronized: 'Synchronisé',
  reconnecting: 'Connexion perdue. Reconnexion…',
  denied: 'Accès au salon refusé',
};

export function formatDuration(seconds: number): string {
  const safe = Math.max(0, Math.floor(seconds));
  const mins = Math.floor(safe / 60);
  const secs = safe % 60;
  if (mins === 0) return `${secs} s`;
  if (secs === 0) return `${mins} min`;
  return `${mins} min ${secs} s`;
}

export function formatClock(seconds: number): string {
  const safe = Math.max(0, Math.floor(seconds));
  const mins = Math.floor(safe / 60);
  const secs = safe % 60;
  return `${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;
}

export function formatDateTime(iso?: string | null): string {
  if (!iso) return '—';
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return '—';
  return new Intl.DateTimeFormat('fr-FR', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(date);
}

export function getInitials(name: string): string {
  const parts = name
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (parts.length === 0) return 'Q';
  return parts
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('');
}

export function getCategoryImage(subject: string): string {
  const normalized = subject
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '');

  if (
    normalized.includes('info') ||
    normalized.includes('code') ||
    normalized.includes('prog') ||
    normalized.includes('web') ||
    normalized.includes('java') ||
    normalized.includes('python') ||
    normalized.includes('reseau') ||
    normalized.includes('devops') ||
    normalized.includes('data')
  ) {
    return '/images/categories/computing.jpg';
  }
  if (normalized.includes('math') || normalized.includes('algeb') || normalized.includes('calcul')) {
    return '/images/categories/mathematics.jpg';
  }
  if (
    normalized.includes('scien') ||
    normalized.includes('phys') ||
    normalized.includes('chim') ||
    normalized.includes('bio')
  ) {
    return '/images/categories/science.jpg';
  }
  if (normalized.includes('hist')) return '/images/categories/history.jpg';
  if (normalized.includes('geo')) return '/images/categories/geography.jpg';
  if (
    normalized.includes('lang') ||
    normalized.includes('fran') ||
    normalized.includes('angl') ||
    normalized.includes('arab') ||
    normalized.includes('esp')
  ) {
    return '/images/categories/languages.jpg';
  }
  if (normalized.includes('maroc') || normalized.includes('moroc')) {
    return '/images/categories/morocco.jpg';
  }
  if (normalized.includes('sport') || normalized.includes('foot')) {
    return '/images/categories/sport.jpg';
  }
  return '/images/categories/general.jpg';
}

export function triggerBlobDownload(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = filename;
  document.body.appendChild(anchor);
  anchor.click();
  anchor.remove();
  window.setTimeout(() => URL.revokeObjectURL(url), 1000);
}
