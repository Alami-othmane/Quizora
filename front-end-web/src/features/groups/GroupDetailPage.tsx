import { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ArrowLeft,
  ClipboardList,
  Download,
  UserPlus,
  Users,
} from 'lucide-react';
import { useNavigate, useParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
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
  ATTEMPT_STATUS_LABELS,
  formatDateTime,
  triggerBlobDownload,
} from '../../core/utils/formatters';
import { quizApi } from '../quizzes/quizApi';
import { groupApi } from './groupApi';

export function GroupDetailPage() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const [memberEmail, setMemberEmail] = useState('');
  const [selectedQuizId, setSelectedQuizId] = useState('');
  const [busy, setBusy] = useState<string | null>(null);

  const detailQuery = useQuery({
    queryKey: ['group-detail', id],
    enabled: Boolean(id),
    queryFn: async () => {
      const [groups, results, drafts] = await Promise.all([
        groupApi.fetchGroups(),
        groupApi.fetchResults(id!),
        quizApi.fetchDrafts(),
      ]);
      const group = groups.find((g) => g.id === id) ?? null;
      const publishedQuizzes = drafts.filter((d) => d.published);
      return { group, results, publishedQuizzes };
    },
  });

  const handleAddMember = async (event: React.FormEvent) => {
    event.preventDefault();
    if (!id || !memberEmail.trim()) return;
    setBusy('member');
    try {
      await groupApi.addMember(id, memberEmail.trim());
      setMemberEmail('');
      void queryClient.invalidateQueries({ queryKey: ['group-detail', id] });
      void queryClient.invalidateQueries({ queryKey: ['groups'] });
      notify('Membre ajouté au groupe.', 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(null);
    }
  };

  const handleAssignQuiz = async (event: React.FormEvent) => {
    event.preventDefault();
    if (!id || !selectedQuizId) return;
    setBusy('assign');
    try {
      await groupApi.assignQuiz(id, selectedQuizId);
      setSelectedQuizId('');
      void queryClient.invalidateQueries({ queryKey: ['group-detail', id] });
      void queryClient.invalidateQueries({ queryKey: ['groups'] });
      notify('Quiz assigné au groupe.', 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(null);
    }
  };

  const handleExportCsv = async () => {
    if (!id) return;
    setBusy('csv');
    try {
      const blob = await groupApi.downloadResultsCsv(id);
      triggerBlobDownload(blob, 'quizora-resultats.csv');
      notify('Export CSV téléchargé.', 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(null);
    }
  };

  if (detailQuery.isLoading) return <LoadingState label="Chargement du groupe…" />;
  if (detailQuery.isError) {
    return (
      <ErrorState
        message={getErrorMessage(detailQuery.error)}
        onRetry={() => void detailQuery.refetch()}
      />
    );
  }

  const group = detailQuery.data?.group;
  if (!group) {
    return (
      <ErrorState
        message="Groupe introuvable."
        onRetry={() => navigate('/groups')}
      />
    );
  }

  const results = detailQuery.data?.results ?? [];
  const publishedQuizzes = detailQuery.data?.publishedQuizzes ?? [];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-3">
          <Button
            variant="secondary"
            size="sm"
            icon={<ArrowLeft className="h-4 w-4" />}
            onClick={() => navigate('/groups')}
          >
            Groupes
          </Button>
          <div>
            <h1 className="text-2xl font-extrabold text-navy">{group.name}</h1>
            <p className="text-xs text-slate">
              {group.members.length} membre(s) · {group.assignments.length}{' '}
              devoir(s)
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2.5">
          <RefreshButton
            onClick={() => void detailQuery.refetch()}
            isRefreshing={detailQuery.isFetching}
          />
          <Button
            variant="secondary"
            size="sm"
            loading={busy === 'csv'}
            icon={<Download className="h-4 w-4" />}
            onClick={() => void handleExportCsv()}
          >
            Exporter CSV
          </Button>
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Members */}
        <Panel className="space-y-4">
          <SectionHeader
            title={`Membres (${group.members.length})`}
            icon={<Users className="h-4 w-4" />}
          />
          <form onSubmit={handleAddMember} className="flex gap-2">
            <input
              type="email"
              required
              value={memberEmail}
              onChange={(e) => setMemberEmail(e.target.value)}
              placeholder="Adresse e-mail du participant…"
              className="h-10 flex-1 rounded-xl border border-border bg-canvas px-3 text-sm text-navy"
            />
            <Button
              type="submit"
              size="sm"
              className="h-10"
              loading={busy === 'member'}
              icon={<UserPlus className="h-4 w-4" />}
            >
              Ajouter
            </Button>
          </form>

          {group.members.length === 0 ? (
            <EmptyState title="Aucun membre dans ce groupe" />
          ) : (
            <ul className="divide-y divide-border">
              {group.members.map((m) => (
                <li
                  key={m.email}
                  className="flex items-center justify-between py-2.5 text-sm"
                >
                  <span className="font-semibold text-navy">{m.name}</span>
                  <span className="text-xs text-slate-muted">{m.email}</span>
                </li>
              ))}
            </ul>
          )}
        </Panel>

        {/* Assignments */}
        <Panel className="space-y-4">
          <SectionHeader
            title={`Devoirs (${group.assignments.length})`}
            icon={<ClipboardList className="h-4 w-4" />}
          />
          <form onSubmit={handleAssignQuiz} className="flex gap-2">
            <select
              value={selectedQuizId}
              onChange={(e) => setSelectedQuizId(e.target.value)}
              className="h-10 flex-1 rounded-xl border border-border bg-canvas px-3 text-sm text-navy"
            >
              <option value="">Choisir un quiz publié…</option>
              {publishedQuizzes.map((q) => (
                <option key={q.id} value={q.id}>
                  {q.content.title}
                </option>
              ))}
            </select>
            <Button
              type="submit"
              size="sm"
              className="h-10"
              disabled={!selectedQuizId}
              loading={busy === 'assign'}
            >
              Assigner
            </Button>
          </form>

          {group.assignments.length === 0 ? (
            <EmptyState title="Aucun quiz assigné" />
          ) : (
            <ul className="space-y-2">
              {group.assignments.map((a, idx) => (
                <li
                  key={a.id ?? idx}
                  className="rounded-xl border border-border bg-canvas/60 px-3.5 py-2.5 text-sm font-semibold text-navy"
                >
                  {a.title}
                </li>
              ))}
            </ul>
          )}
        </Panel>
      </div>

      {/* Results Table */}
      <Panel>
        <SectionHeader
          title={`Résultats du groupe (${results.length})`}
          icon={<ClipboardList className="h-4 w-4" />}
        />
        {results.length === 0 ? (
          <EmptyState
            title="Aucun résultat soumis"
            description="Les scores des participants apparaîtront dès la première soumission."
          />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead>
                <tr className="border-b border-border text-xs font-semibold text-slate-muted uppercase">
                  <th className="py-2.5 pr-4">Participant</th>
                  <th className="py-2.5 pr-4">Quiz</th>
                  <th className="py-2.5 pr-4">Statut</th>
                  <th className="py-2.5 pr-4">Score</th>
                  <th className="py-2.5">Soumission</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border">
                {results.map((row) => (
                  <tr key={row.result.id}>
                    <td className="py-3 pr-4 font-semibold text-navy">
                      {row.participant}
                    </td>
                    <td className="py-3 pr-4 text-slate">{row.result.title}</td>
                    <td className="py-3 pr-4">
                      <Badge
                        tone={
                          row.result.status === 'COMPLETED'
                            ? 'success'
                            : 'warning'
                        }
                      >
                        {ATTEMPT_STATUS_LABELS[row.result.status]}
                      </Badge>
                    </td>
                    <td className="tabular-nums py-3 pr-4 font-bold text-teal-dark">
                      {row.result.score ?? 0} / {row.result.maxScore}
                    </td>
                    <td className="py-3 text-xs text-slate-muted">
                      {formatDateTime(row.result.submittedAt)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </div>
  );
}
