import { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowRight, ClipboardList, Plus, Users } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { Modal } from '../../core/ui/Modal';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  RefreshButton,
} from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import { groupApi } from './groupApi';

export function GroupsPage() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const [createOpen, setCreateOpen] = useState(false);
  const [groupName, setGroupName] = useState('');
  const [creating, setCreating] = useState(false);

  const groupsQuery = useQuery({
    queryKey: ['groups'],
    queryFn: () => groupApi.fetchGroups(),
  });

  const handleCreate = async (event: React.FormEvent) => {
    event.preventDefault();
    const trimmed = groupName.trim();
    if (trimmed.length < 2) {
      notify('Saisissez un nom de groupe valide.', 'error');
      return;
    }
    setCreating(true);
    try {
      const created = await groupApi.createGroup(trimmed);
      setGroupName('');
      setCreateOpen(false);
      void queryClient.invalidateQueries({ queryKey: ['groups'] });
      notify('Groupe créé.', 'success');
      navigate(`/groups/${created.id}`, { state: { group: created } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setCreating(false);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-navy sm:text-3xl">
            Groupes de classe
          </h1>
          <p className="mt-1 text-sm text-slate">
            Gérez vos classes, assignez des quiz et exportez les résultats en
            CSV.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <RefreshButton
            onClick={() => void groupsQuery.refetch()}
            isRefreshing={groupsQuery.isFetching}
          />
          <Button
            icon={<Plus className="h-4 w-4" />}
            onClick={() => setCreateOpen(true)}
          >
            Nouveau groupe
          </Button>
        </div>
      </div>

      {groupsQuery.isLoading ? (
        <LoadingState label="Chargement de vos groupes…" />
      ) : groupsQuery.isError ? (
        <ErrorState
          message={getErrorMessage(groupsQuery.error)}
          onRetry={() => void groupsQuery.refetch()}
        />
      ) : !groupsQuery.data || groupsQuery.data.length === 0 ? (
        <EmptyState
          title="Aucun groupe créé"
          description="Créez votre première classe pour inviter des participants et assigner des quiz."
          icon={<Users className="h-5 w-5" />}
          action={
            <Button
              icon={<Plus className="h-4 w-4" />}
              onClick={() => setCreateOpen(true)}
            >
              Créer un groupe
            </Button>
          }
        />
      ) : (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {groupsQuery.data.map((group) => (
            <button
              key={group.id}
              type="button"
              onClick={() =>
                navigate(`/groups/${group.id}`, { state: { group } })
              }
              className="flex flex-col justify-between rounded-2xl border border-border bg-surface p-5 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/20"
            >
              <div>
                <div className="flex items-center justify-between gap-2">
                  <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-teal-soft text-teal-dark">
                    <Users className="h-5 w-5" />
                  </span>
                  <ArrowRight className="h-4 w-4 text-slate-muted" />
                </div>
                <h2 className="mt-3.5 text-base font-bold text-navy">
                  {group.name}
                </h2>
              </div>
              <div className="mt-4 flex flex-wrap gap-2">
                <Badge tone="neutral">
                  {group.members.length} membre(s)
                </Badge>
                <Badge tone="teal" icon={<ClipboardList className="h-3 w-3" />}>
                  {group.assignments.length} devoir(s)
                </Badge>
              </div>
            </button>
          ))}
        </div>
      )}

      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Créer un groupe"
        maxWidth="max-w-md"
        footer={
          <>
            <Button variant="secondary" onClick={() => setCreateOpen(false)}>
              Annuler
            </Button>
            <Button
              type="submit"
              form="create-group-form"
              loading={creating}
            >
              Créer
            </Button>
          </>
        }
      >
        <form id="create-group-form" onSubmit={handleCreate}>
          <label
            htmlFor="group-name"
            className="mb-1.5 block text-xs font-semibold text-navy"
          >
            Nom du groupe
          </label>
          <input
            id="group-name"
            type="text"
            required
            minLength={2}
            maxLength={100}
            value={groupName}
            onChange={(e) => setGroupName(e.target.value)}
            placeholder="Ex. 4IIR — Groupe 2"
            className="h-11 w-full rounded-xl border border-border bg-surface px-3.5 text-sm text-navy outline-none focus:border-teal focus:ring-2 focus:ring-teal/20"
          />
        </form>
      </Modal>
    </div>
  );
}
