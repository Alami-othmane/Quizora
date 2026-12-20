import { Trophy } from 'lucide-react';
import type { LiveLeaderboardEntry } from '../../core/types/models';
import { getInitials } from '../../core/utils/formatters';

export function Podium({ rows }: { rows: LiveLeaderboardEntry[] }) {
  if (rows.length === 0) return null;

  const top3 = rows.slice(0, 3);
  // Display order: 2nd - 1st - 3rd when 3 leaders exist.
  const ordered =
    top3.length === 3 ? [top3[1], top3[0], top3[2]] : top3;

  return (
    <div className="grid grid-cols-3 items-end gap-3 pt-4">
      {ordered.map((entry) => {
        const isFirst = entry.rank === 1;
        const isSecond = entry.rank === 2;
        const heightClass = isFirst
          ? 'h-32 bg-amber-50 border-amber-300'
          : isSecond
            ? 'h-24 bg-slate-100 border-slate-300'
            : 'h-20 bg-orange-50 border-orange-200';
        const badgeColor = isFirst
          ? 'bg-gold text-white'
          : isSecond
            ? 'bg-silver text-white'
            : 'bg-bronze text-white';

        return (
          <div
            key={entry.participantId}
            className="flex flex-col items-center text-center"
          >
            <div
              className={`flex h-11 w-11 items-center justify-center rounded-2xl text-xs font-extrabold shadow-xs ${badgeColor}`}
            >
              {isFirst ? (
                <Trophy className="h-5 w-5" />
              ) : (
                getInitials(entry.name)
              )}
            </div>
            <div className="mt-2 max-w-full truncate text-xs font-bold text-navy">
              {entry.name}
            </div>
            <div className="tabular-nums text-xs font-extrabold text-teal-dark">
              {entry.score} pts
            </div>
            <div
              className={`mt-2 flex w-full items-center justify-center rounded-t-2xl border ${heightClass}`}
            >
              <span className="text-lg font-extrabold text-navy">
                #{entry.rank}
              </span>
            </div>
          </div>
        );
      })}
    </div>
  );
}
