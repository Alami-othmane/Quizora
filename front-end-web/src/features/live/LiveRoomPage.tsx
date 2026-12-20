import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  ArrowLeft,
  Ban,
  BarChart3,
  CheckCircle2,
  Copy,
  Play,
  Radio,
  RefreshCw,
  Send,
  SkipForward,
  Trophy,
  Volume2,
  VolumeX,
  WifiOff,
  X,
  Zap,
} from 'lucide-react';
import { useLocation, useNavigate, useParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { useAuth } from '../../core/auth/AuthContext';
import type { LiveRoom, RoomConnectionStatus } from '../../core/types/models';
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
import {
  CONNECTION_STATUS_LABELS,
  getInitials,
  LIVE_STATE_LABELS,
} from '../../core/utils/formatters';
import { liveApi } from './liveApi';
import { LiveSocketClient } from './liveSocket';
import { LiveSoundService } from './liveSound';
import { Podium } from './Podium';

const OPTION_LETTERS = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];

interface LiveLocationState {
  initial?: LiveRoom;
}

function computeRemainingMs(snapshot?: LiveRoom | null): number {
  if (!snapshot?.deadline || !snapshot?.serverTime) return 0;
  return Math.max(
    0,
    new Date(snapshot.deadline).getTime() -
      new Date(snapshot.serverTime).getTime(),
  );
}

export function LiveRoomPage({
  soundServiceOverride,
}: {
  soundServiceOverride?: LiveSoundService;
}) {
  const { id } = useParams<{ id: string }>();
  const location = useLocation();
  const initialRoom = (location.state as LiveLocationState | null)?.initial;
  const { profile } = useAuth();
  const navigate = useNavigate();
  const { notify } = useToast();

  const [soundService] = useState<LiveSoundService>(
    () => soundServiceOverride ?? new LiveSoundService(),
  );
  const socketRef = useRef<LiveSocketClient | null>(null);
  const prevRoomRef = useRef<LiveRoom | null>(initialRoom ?? null);
  const lastTickSecondRef = useRef<number | null>(null);
  const clockReceiptMsRef = useRef<number>(0);
  const clockSyncedAtRef = useRef<number>(0);
  const answeredRef = useRef<boolean>(false);

  const [room, setRoom] = useState<LiveRoom | null>(initialRoom ?? null);
  const [loading, setLoading] = useState(!initialRoom);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [connectionStatus, setConnectionStatus] =
    useState<RoomConnectionStatus>('connecting');
  const [selectedChoices, setSelectedChoices] = useState<number[]>([]);
  const [answered, setAnswered] = useState(false);
  const [busy, setBusy] = useState(false);
  const [refreshing, setRefreshing] = useState(false);
  const [remainingSeconds, setRemainingSeconds] = useState(() =>
    Math.min(180, Math.max(0, Math.ceil(computeRemainingMs(initialRoom) / 1000))),
  );
  const [muted, setMuted] = useState(() => soundService.isMuted());

  const currentUserId = profile?.id ?? '';
  const isHost = Boolean(room && room.hostId === currentUserId);
  const isClosed =
    room?.state === 'FINISHED' || room?.state === 'CANCELLED';

  const syncClock = useCallback((snapshot: LiveRoom) => {
    clockReceiptMsRef.current = computeRemainingMs(snapshot);
    clockSyncedAtRef.current = Date.now();
    setRemainingSeconds(
      Math.min(180, Math.max(0, Math.ceil(clockReceiptMsRef.current / 1000))),
    );
  }, []);

  const applyUpdate = useCallback(
    (update: LiveRoom, resyncClock = false) => {
      const prev = prevRoomRef.current;
      if (prev && update.revision < prev.revision) return;
      const revisionAdvanced = !prev || update.revision !== prev.revision;

      if (prev && update.questionIndex !== prev.questionIndex) {
        setSelectedChoices([]);
        setAnswered(false);
        answeredRef.current = false;
        lastTickSecondRef.current = null;
      }
      if (update.state !== 'ACTIVE') {
        lastTickSecondRef.current = null;
      }

      if (revisionAdvanced || resyncClock) {
        prevRoomRef.current = update;
        setRoom(update);
        syncClock(update);
      }

      if (prev && revisionAdvanced) {
        const stateChanged = update.state !== prev.state;
        const questionChanged = update.questionIndex !== prev.questionIndex;
        const host = update.hostId === currentUserId;

        if (update.state === 'FINISHED' && stateChanged) {
          soundService.play('podiumFanfare');
        } else if (update.state === 'ACTIVE' && (stateChanged || questionChanged)) {
          soundService.play('questionStart');
        } else if (update.state === 'REVEAL' && prev.state === 'ACTIVE') {
          if (host) {
            soundService.play('questionStart');
          } else {
            const me = update.leaderboard.find(
              (row) => row.participantId === currentUserId,
            );
            soundService.play(
              (me?.lastPoints ?? 0) > 0 ? 'revealCorrect' : 'revealWrong',
            );
          }
        } else if (
          update.state === 'LOBBY' &&
          prev.state === 'LOBBY' &&
          update.leaderboard.length > prev.leaderboard.length
        ) {
          soundService.play('playerJoin');
        }
      }

      if (update.state === 'FINISHED' || update.state === 'CANCELLED') {
        socketRef.current?.dispose();
      }
    },
    [currentUserId, soundService, syncClock],
  );

  // Initial fetch when navigated directly by URL
  useEffect(() => {
    if (initialRoom) {
      prevRoomRef.current = initialRoom;
      clockReceiptMsRef.current = computeRemainingMs(initialRoom);
      clockSyncedAtRef.current = Date.now();
      return;
    }
    if (!id) return;
    let cancelled = false;
    liveApi
      .fetchRoom(id)
      .then((loaded) => {
        if (cancelled) return;
        prevRoomRef.current = loaded;
        setRoom(loaded);
        syncClock(loaded);
      })
      .catch((err) => {
        if (!cancelled) setLoadError(getErrorMessage(err));
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [id, initialRoom, syncClock]);

  const roomId = room?.id;

  // WebSocket lifecycle
  useEffect(() => {
    if (!roomId || isClosed) return;
    const client = new LiveSocketClient();
    socketRef.current = client;
    client.connect(roomId, {
      onRoomUpdate: (update, first) => applyUpdate(update, first),
      onStatusChanged: setConnectionStatus,
    });
    return () => {
      client.dispose();
      socketRef.current = null;
    };
  }, [roomId, isClosed, applyUpdate]);

  // Countdown tick timer + final 5s audio cues
  useEffect(() => {
    if (room?.state !== 'ACTIVE') return;
    const timer = window.setInterval(() => {
      const elapsed = Date.now() - clockSyncedAtRef.current;
      const secs = Math.min(
        180,
        Math.max(0, Math.ceil((clockReceiptMsRef.current - elapsed) / 1000)),
      );
      setRemainingSeconds(secs);
      if (
        secs >= 1 &&
        secs <= 5 &&
        secs !== lastTickSecondRef.current &&
        (isHost || !answeredRef.current)
      ) {
        lastTickSecondRef.current = secs;
        soundService.play('countdownTick');
      }
    }, 250);
    return () => window.clearInterval(timer);
  }, [room?.state, isHost, soundService]);

  const refreshRoom = useCallback(async () => {
    if (!roomId || refreshing) return;
    setRefreshing(true);
    try {
      const fresh = await liveApi.fetchRoom(roomId);
      applyUpdate(fresh, true);
      if (
        fresh.state !== 'FINISHED' &&
        fresh.state !== 'CANCELLED' &&
        connectionStatus !== 'synchronized'
      ) {
        socketRef.current?.reconnectNow();
      }
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setRefreshing(false);
    }
  }, [roomId, refreshing, applyUpdate, connectionStatus, notify]);

  // Auto-resync when tab becomes visible again
  useEffect(() => {
    const onVisibility = () => {
      if (document.visibilityState === 'visible' && roomId && !isClosed) {
        void refreshRoom();
      }
    };
    document.addEventListener('visibilitychange', onVisibility);
    return () => document.removeEventListener('visibilitychange', onVisibility);
  }, [roomId, isClosed, refreshRoom]);

  useEffect(() => {
    return () => {
      if (!soundServiceOverride) soundService.dispose();
    };
  }, [soundService, soundServiceOverride]);

  const toggleMute = () => {
    const next = !soundService.isMuted();
    soundService.setMuted(next);
    setMuted(next);
  };

  const toggleChoice = (idx: number) => {
    if (isHost || answered || busy || remainingSeconds === 0) return;
    setSelectedChoices((prev) =>
      prev.includes(idx) ? prev.filter((c) => c !== idx) : [...prev, idx],
    );
    soundService.play('choiceTap');
  };

  const submitAnswer = async () => {
    if (!room || room.questionIndex === null || room.questionIndex === undefined)
      return;
    if (busy || answered || selectedChoices.length === 0) return;
    setBusy(true);
    try {
      await liveApi.submitAnswer(room.id, {
        questionIndex: room.questionIndex,
        choices: selectedChoices,
      });
      setAnswered(true);
      answeredRef.current = true;
      soundService.play('answerSubmit');
      notify('Réponse enregistrée.', 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(false);
    }
  };

  const handleHostAdvance = async () => {
    if (!room || busy) return;
    setBusy(true);
    try {
      const updated = await liveApi.advanceRoom(room.id);
      applyUpdate(updated, true);
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(false);
    }
  };

  const handleHostCancel = async () => {
    if (!room || busy) return;
    setBusy(true);
    try {
      const updated = await liveApi.cancelRoom(room.id);
      applyUpdate(updated, true);
      notify('Salon annulé.', 'info');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(false);
    }
  };

  const copyCode = async () => {
    if (!room) return;
    try {
      await navigator.clipboard.writeText(room.code);
      notify('Code copié.', 'success');
    } catch {
      notify('Copie impossible.', 'error');
    }
  };

  const rows = useMemo(() => room?.leaderboard ?? [], [room?.leaderboard]);
  const me = useMemo(
    () => rows.find((r) => r.participantId === currentUserId),
    [rows, currentUserId],
  );
  const rankCounts = useMemo(() => {
    const counts = new Map<number, number>();
    for (const r of rows) {
      counts.set(r.rank, (counts.get(r.rank) ?? 0) + 1);
    }
    return counts;
  }, [rows]);
  const hasPoints = rows.some((r) => r.score > 0);
  const scoredLeaders = rows.filter((r) => r.score > 0).slice(0, 3);
  const showPodium =
    scoredLeaders.length > 0 &&
    scoredLeaders.every((r) => rankCounts.get(r.rank) === 1);

  if (loading) return <LoadingState label="Connexion au salon…" />;
  if (loadError || !room) {
    return (
      <ErrorState
        message={loadError ?? 'Salon introuvable.'}
        onRetry={() => navigate('/live')}
      />
    );
  }

  const isLastQuestion =
    Boolean(room.totalQuestions && room.totalQuestions > 0) &&
    (room.questionIndex ?? 0) + 1 >= (room.totalQuestions ?? 0);

  const advanceLabel =
    room.state === 'LOBBY'
      ? 'Démarrer'
      : isLastQuestion
        ? 'Afficher les résultats finaux'
        : 'Question suivante';

  return (
    <div className="space-y-5">
      {/* Top Action Bar */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <Button
          variant="secondary"
          size="sm"
          icon={<ArrowLeft className="h-4 w-4" />}
          onClick={() => navigate('/live')}
        >
          Salons
        </Button>

        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={toggleMute}
            aria-label={muted ? 'Activer le son' : 'Couper le son'}
            title={muted ? 'Activer le son' : 'Couper le son'}
            className={`inline-flex h-10 w-10 items-center justify-center rounded-xl border border-border transition-colors ${
              muted
                ? 'bg-surface-subtle text-slate-muted'
                : 'bg-surface text-navy hover:bg-surface-subtle'
            }`}
          >
            {muted ? (
              <VolumeX className="h-4 w-4" />
            ) : (
              <Volume2 className="h-4 w-4" />
            )}
          </button>
          <RefreshButton
            onClick={() => void refreshRoom()}
            isRefreshing={refreshing}
          />
        </div>
      </div>

      {/* Room Banner */}
      <div className="flex flex-wrap items-center justify-between gap-4 rounded-3xl bg-navy p-5 text-white">
        <div>
          <div className="flex flex-wrap items-center gap-2">
            <Badge
              tone="teal"
              className="border-teal-border/40 bg-teal/20 text-teal-border"
            >
              {LIVE_STATE_LABELS[room.state]}
            </Badge>
            <span className="text-xs text-navy-muted">
              {rows.length} participant(s)
            </span>
          </div>
          <h1 className="mt-2 text-xl font-extrabold sm:text-2xl">
            {room.title}
          </h1>
        </div>
        <button
          type="button"
          onClick={() => void copyCode()}
          className="inline-flex items-center gap-2 rounded-xl border border-white/20 bg-white/5 px-4 py-2.5 font-mono text-sm font-bold tracking-widest text-white hover:bg-white/10"
        >
          <Copy className="h-4 w-4 text-teal-border" />
          Code {room.code}
        </button>
      </div>

      {/* Connection Status Tag */}
      {!isClosed && (
        <div className="flex flex-wrap items-center gap-2.5">
          <Badge
            tone={
              connectionStatus === 'synchronized'
                ? 'success'
                : connectionStatus === 'reconnecting'
                  ? 'warning'
                  : connectionStatus === 'denied'
                    ? 'danger'
                    : 'teal'
            }
            icon={
              connectionStatus === 'synchronized' ? (
                <Radio className="h-3.5 w-3.5" />
              ) : connectionStatus === 'reconnecting' ? (
                <WifiOff className="h-3.5 w-3.5" />
              ) : connectionStatus === 'denied' ? (
                <Ban className="h-3.5 w-3.5" />
              ) : (
                <RefreshCw className="h-3.5 w-3.5 animate-spin" />
              )
            }
          >
            {CONNECTION_STATUS_LABELS[connectionStatus]}
          </Badge>
          {connectionStatus === 'reconnecting' && (
            <Button
              size="sm"
              variant="ghost"
              loading={refreshing}
              icon={<RefreshCw className="h-3.5 w-3.5" />}
              onClick={() => void refreshRoom()}
            >
              Actualiser
            </Button>
          )}
        </div>
      )}

      {/* Main Split Layout */}
      <div className="grid gap-6 lg:grid-cols-12">
        <div className="space-y-5 lg:col-span-8">
          {/* Lobby */}
          {room.state === 'LOBBY' && (
            <Panel className="border-teal-border bg-teal-soft/50">
              <SectionHeader
                title="Salon d’attente"
                icon={<Radio className="h-4 w-4" />}
              />
              <p className="text-sm text-navy">
                {isHost
                  ? 'Partagez le code puis cliquez sur Démarrer lorsque les participants sont prêts.'
                  : 'La compétition commencera dès que l’hôte la lancera.'}
              </p>
            </Panel>
          )}

          {/* Active Question */}
          {room.question && (
            <Panel className="space-y-5 p-6">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <div className="inline-flex items-center gap-1.5 text-xs font-bold text-teal-dark uppercase">
                    <Zap className="h-3.5 w-3.5" />
                    Question {(room.questionIndex ?? 0) + 1} sur{' '}
                    {room.totalQuestions ?? 0}
                  </div>
                  <h2 className="mt-2 text-lg font-extrabold text-navy sm:text-xl">
                    {room.question.prompt}
                  </h2>
                </div>
                <div
                  className={`flex h-16 w-16 shrink-0 flex-col items-center justify-center rounded-2xl border-2 tabular-nums ${
                    remainingSeconds <= 5
                      ? 'border-danger bg-danger-soft text-danger'
                      : 'border-teal bg-teal-soft text-teal-dark'
                  }`}
                >
                  <span className="text-lg font-extrabold">
                    {remainingSeconds}s
                  </span>
                </div>
              </div>

              <div className="grid gap-3 sm:grid-cols-2">
                {room.question.choices.map((choice, idx) => {
                  const selected = selectedChoices.includes(idx);
                  const disabled =
                    isHost || answered || busy || remainingSeconds === 0;
                  return (
                    <button
                      key={idx}
                      type="button"
                      disabled={disabled}
                      onClick={() => toggleChoice(idx)}
                      className={`flex items-center gap-3 rounded-2xl border p-4 text-left transition-colors disabled:cursor-default ${
                        selected
                          ? 'border-teal bg-teal-soft text-navy ring-1 ring-teal'
                          : 'border-border bg-canvas/50 text-navy hover:border-border-strong hover:bg-surface-subtle'
                      }`}
                    >
                      <span
                        className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-xs font-extrabold ${
                          selected
                            ? 'bg-teal text-white'
                            : 'border border-border bg-surface text-navy'
                        }`}
                      >
                        {OPTION_LETTERS[idx] ?? idx + 1}
                      </span>
                      <span className="flex-1 text-sm font-semibold">
                        {choice}
                      </span>
                    </button>
                  );
                })}
              </div>

              {!isHost && (
                <div className="flex justify-end border-t border-border pt-4">
                  <Button
                    disabled={
                      answered ||
                      busy ||
                      selectedChoices.length === 0 ||
                      remainingSeconds === 0
                    }
                    loading={busy}
                    icon={
                      answered ? (
                        <CheckCircle2 className="h-4 w-4" />
                      ) : (
                        <Send className="h-4 w-4" />
                      )
                    }
                    onClick={() => void submitAnswer()}
                  >
                    {answered ? 'Réponse enregistrée' : 'Envoyer ma réponse'}
                  </Button>
                </div>
              )}
            </Panel>
          )}

          {/* Reveal */}
          {room.state === 'REVEAL' && (
            <Panel>
              <SectionHeader
                title="Manche terminée"
                icon={<BarChart3 className="h-4 w-4" />}
              />
              <p className="text-sm font-medium text-navy">
                {me?.lastPoints !== undefined && me?.lastPoints !== null
                  ? `+${me.lastPoints} points sur cette question.`
                  : 'Les résultats de cette question sont disponibles dans le classement.'}
              </p>
            </Panel>
          )}

          {/* Finished */}
          {room.state === 'FINISHED' && (
            <Panel>
              <SectionHeader
                title="Podium final"
                icon={<Trophy className="h-4 w-4" />}
              />
              {showPodium ? (
                <Podium rows={scoredLeaders} />
              ) : rows.length === 0 ? (
                <EmptyState title="Aucun classement pour cette compétition." />
              ) : (
                <p className="text-sm text-slate">
                  {hasPoints
                    ? 'Le classement final indique les places partagées.'
                    : 'Aucun point marqué pendant cette compétition.'}
                </p>
              )}
            </Panel>
          )}

          {/* Cancelled */}
          {room.state === 'CANCELLED' && (
            <EmptyState title="Cette compétition a été annulée." />
          )}

          {/* Host Controls */}
          {isHost && !isClosed && (
            <Panel className="flex flex-wrap items-center justify-between gap-3">
              <Button
                disabled={
                  busy || (room.state === 'LOBBY' && rows.length === 0)
                }
                loading={busy}
                icon={
                  room.state === 'LOBBY' ? (
                    <Play className="h-4 w-4" />
                  ) : isLastQuestion ? (
                    <Trophy className="h-4 w-4" />
                  ) : (
                    <SkipForward className="h-4 w-4" />
                  )
                }
                onClick={() => void handleHostAdvance()}
              >
                {advanceLabel}
              </Button>
              <Button
                variant="secondary"
                disabled={busy}
                icon={<X className="h-4 w-4" />}
                onClick={() => void handleHostCancel()}
              >
                Annuler le salon
              </Button>
            </Panel>
          )}
        </div>

        {/* Leaderboard Sidebar */}
        <Panel className="lg:col-span-4">
          <SectionHeader
            title={
              room.state === 'LOBBY' || room.state === 'CANCELLED'
                ? 'Participants'
                : room.state === 'FINISHED'
                  ? 'Classement final'
                  : 'Classement provisoire'
            }
            icon={<BarChart3 className="h-4 w-4" />}
          />
          {rows.length === 0 ? (
            <p className="text-xs text-slate">
              Le salon attend ses participants.
            </p>
          ) : (
            <ul className="space-y-2">
              {rows.map((entry) => {
                const isMe = entry.participantId === currentUserId;
                return (
                  <li
                    key={entry.participantId}
                    className={`flex items-center justify-between gap-2.5 rounded-xl px-3 py-2.5 ${
                      isMe ? 'bg-teal-soft' : 'bg-canvas/60'
                    }`}
                  >
                    <div className="flex min-w-0 items-center gap-2.5">
                      <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-navy text-xs font-bold text-white">
                        {getInitials(entry.name)}
                      </span>
                      <div className="min-w-0">
                        <div className="truncate text-sm font-semibold text-navy">
                          {isMe ? `${entry.name} (vous)` : entry.name}
                        </div>
                        {room.state !== 'LOBBY' && hasPoints && (
                          <div className="text-[11px] text-slate-muted">
                            Rang {entry.rank}
                            {(rankCounts.get(entry.rank) ?? 0) > 1
                              ? ' ex æquo'
                              : ''}
                            {(entry.lastPoints ?? 0) > 0
                              ? ` · +${entry.lastPoints} pts`
                              : ''}
                          </div>
                        )}
                      </div>
                    </div>
                    {room.state !== 'LOBBY' && (
                      <span className="tabular-nums shrink-0 text-sm font-bold text-teal-dark">
                        {entry.score} pts
                      </span>
                    )}
                  </li>
                );
              })}
            </ul>
          )}
        </Panel>
      </div>
    </div>
  );
}
