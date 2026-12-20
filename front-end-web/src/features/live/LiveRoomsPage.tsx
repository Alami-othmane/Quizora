import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { ArrowRight, KeyRound, Radio } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { useAuth } from '../../core/auth/AuthContext';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { Panel, SectionHeader } from '../../core/ui/Card';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  RefreshButton,
} from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import { LIVE_STATE_LABELS } from '../../core/utils/formatters';
import { liveApi } from './liveApi';

export function LiveRoomsPage() {
  const { canAuthor } = useAuth();
  const navigate = useNavigate();
  const { notify } = useToast();

  const [code, setCode] = useState('');
  const [joining, setJoining] = useState(false);
  const [openingId, setOpeningId] = useState<string | null>(null);

  const roomsQuery = useQuery({
    queryKey: ['liveRooms'],
    queryFn: () => liveApi.fetchRooms(),
  });

  const handleJoin = async (event: React.FormEvent) => {
    event.preventDefault();
    const cleaned = code.trim();
    if (!cleaned || joining) return;
    setJoining(true);
    try {
      const room = await liveApi.joinRoom(cleaned);
      setCode('');
      navigate(`/live/${room.id}`, { state: { initial: room } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setJoining(false);
    }
  };

  const handleOpenRoom = async (roomId: string) => {
    if (openingId) return;
    setOpeningId(roomId);
    try {
      const room = await liveApi.fetchRoom(roomId);
      navigate(`/live/${room.id}`, { state: { initial: room } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setOpeningId(null);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-navy sm:text-3xl">
            Compétitions en direct
          </h1>
          <p className="mt-1 text-sm text-slate">
            Rejoignez un salon avec un code de 8 caractères ou reprenez vos
            salons récents.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <RefreshButton
            onClick={() => void roomsQuery.refetch()}
            isRefreshing={roomsQuery.isFetching}
          />
          {canAuthor && (
            <Button
              variant="secondary"
              onClick={() => navigate('/studio')}
              icon={<Radio className="h-4 w-4" />}
            >
              Animer depuis le Studio
            </Button>
          )}
        </div>
      </div>

      {/* Join by Code Card */}
      <Panel className="bg-navy text-white">
        <div className="max-w-xl">
          <div className="inline-flex items-center gap-2 text-xs font-semibold text-teal-border">
            <KeyRound className="h-4 w-4" />
            Rejoindre un salon
          </div>
          <h2 className="mt-1.5 text-lg font-extrabold">
            Entrez le code communiqué par l’hôte
          </h2>
          <form
            onSubmit={handleJoin}
            className="mt-4 flex flex-col gap-2.5 sm:flex-row"
          >
            <input
              type="text"
              value={code}
              onChange={(e) => setCode(e.target.value)}
              placeholder="Code à 8 caractères (ex. a1b2c3d4)"
              maxLength={8}
              required
              disabled={joining}
              className="h-11 flex-1 rounded-xl border border-white/15 bg-navy-soft px-4 font-mono text-sm tracking-widest text-white placeholder:font-sans placeholder:tracking-normal placeholder:text-navy-muted outline-none focus:border-teal"
            />
            <Button
              type="submit"
              loading={joining}
              icon={<ArrowRight className="h-4 w-4" />}
            >
              Rejoindre
            </Button>
          </form>
        </div>
      </Panel>

      {/* Rooms History */}
      <Panel>
        <SectionHeader
          title="Mes salons"
          icon={<Radio className="h-4 w-4" />}
        />
        {roomsQuery.isLoading ? (
          <LoadingState label="Chargement de vos salons…" />
        ) : roomsQuery.isError ? (
          <ErrorState
            message={getErrorMessage(roomsQuery.error)}
            onRetry={() => void roomsQuery.refetch()}
          />
        ) : !roomsQuery.data || roomsQuery.data.length === 0 ? (
          <EmptyState
            title="Aucun salon rejoint ou animé"
            description="Saisissez un code ci-dessus pour participer à votre première compétition en direct."
            icon={<Radio className="h-5 w-5" />}
          />
        ) : (
          <div className="grid gap-3 sm:grid-cols-2">
            {roomsQuery.data.map((room) => {
              const tone =
                room.state === 'ACTIVE'
                  ? 'teal'
                  : room.state === 'FINISHED'
                    ? 'success'
                    : room.state === 'CANCELLED'
                      ? 'danger'
                      : 'warning';
              return (
                <button
                  key={room.id}
                  type="button"
                  disabled={openingId !== null}
                  onClick={() => void handleOpenRoom(room.id)}
                  className="flex items-center justify-between gap-3 rounded-xl border border-border bg-canvas/50 p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/25 disabled:opacity-60"
                >
                  <div className="min-w-0">
                    <div className="truncate text-sm font-bold text-navy">
                      {room.title}
                    </div>
                    <div className="mt-1 font-mono text-xs text-slate-muted">
                      Code {room.code}
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <Badge tone={tone}>{LIVE_STATE_LABELS[room.state]}</Badge>
                    {openingId === room.id && (
                      <span className="text-xs font-semibold text-teal-dark">
                        Ouverture…
                      </span>
                    )}
                  </div>
                </button>
              );
            })}
          </div>
        )}
      </Panel>
    </div>
  );
}
