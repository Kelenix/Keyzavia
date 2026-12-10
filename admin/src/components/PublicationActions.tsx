import { Button, Group, Modal, Stack, Text } from '@mantine/core';
import { DateTimePicker } from '@mantine/dates';
import { useDisclosure } from '@mantine/hooks';
import { modals } from '@mantine/modals';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import dayjs from 'dayjs';
import { useState, type ReactNode } from 'react';
import { changeStatus, type Publishable, type StatusAction } from '../api/catalog';
import { showDone } from '../lib/errors';
import type { Status } from '../lib/types';

const DONE: Record<StatusAction, string> = {
  publish: 'Publié : visible dans l’application à sa prochaine mise à jour du catalogue.',
  schedule: 'Publication programmée.',
  cancel: 'Programmation annulée : retour au brouillon.',
  archive: 'Archivé : retiré du catalogue.',
  restore: 'Remis en ligne.',
};

interface Props {
  table: Publishable;
  id: string;
  status: Status;
  /** Shown in the confirmations, e.g. « le thème Aurore ». */
  label: string;
  /** Unsaved changes: publication waits for them. */
  blocked?: string | null;
}

/** The status buttons of a theme, font or sticker pack, each confirmed first (§15.7). */
export function PublicationActions({ table, id, status, label, blocked }: Props) {
  const queries = useQueryClient();
  const [scheduling, { open, close }] = useDisclosure();
  const [date, setDate] = useState<string | null>(null);
  const mutation = useMutation({
    mutationFn: ({ action, at }: { action: StatusAction; at?: Date }) => changeStatus(table, id, action, at),
    onSuccess: (_, { action }) => {
      showDone(DONE[action]);
      void queries.invalidateQueries();
    },
  });

  const confirm = (action: StatusAction, title: string, message: string, danger = false) =>
    modals.openConfirmModal({
      title,
      children: <Text size="sm">{message}</Text>,
      confirmProps: { color: danger ? 'red' : undefined },
      onConfirm: () => mutation.mutate({ action }),
    });

  const publish = () =>
    confirm('publish', 'Publier maintenant ?', `Publier ${label} : il sera proposé à tous les utilisateurs de l’application.`);
  const buttons: Record<Status, ReactNode> = {
    draft: (
      <>
        {(table === 'themes' || table === 'notifications') && (
          <Button variant="default" onClick={open} disabled={Boolean(blocked)}>
            Programmer
          </Button>
        )}
        <Button color="mint" onClick={publish} disabled={Boolean(blocked)}>
          Publier
        </Button>
      </>
    ),
    scheduled: (
      <>
        <Button variant="default" onClick={() => confirm('cancel', 'Annuler la programmation ?', `${label} redevient un brouillon.`)}>
          Annuler la programmation
        </Button>
        <Button color="mint" onClick={publish} disabled={Boolean(blocked)}>
          Publier maintenant
        </Button>
      </>
    ),
    published: (
      <Button
        color="red"
        variant="light"
        onClick={() =>
          confirm('archive', 'Archiver ?', `Retirer ${label} du catalogue. Les personnes qui l’ont déjà installé le gardent.`, true)
        }
      >
        Archiver
      </Button>
    ),
    archived: (
      <Button variant="light" onClick={() => confirm('restore', 'Remettre en ligne ?', `${label} revient dans le catalogue.`)}>
        Remettre en ligne
      </Button>
    ),
  };

  return (
    <>
      <Group gap="sm" title={blocked ?? undefined}>
        {buttons[status]}
      </Group>
      <Modal opened={scheduling} onClose={close} title="Programmer la publication">
        <Stack>
          <DateTimePicker
            label="Date et heure de publication"
            placeholder="Choisir"
            minDate={dayjs().add(5, 'minute').format('YYYY-MM-DD HH:mm:ss')}
            value={date}
            onChange={(value) => setDate(value as string | null)}
            valueFormat="DD/MM/YYYY HH:mm"
          />
          <Text size="xs" c="dimmed">
            Publication automatique à cette heure (vérification chaque minute).
          </Text>
          <Group justify="flex-end">
            <Button variant="default" onClick={close}>
              Annuler
            </Button>
            <Button
              disabled={!date || !dayjs(date).isAfter(dayjs())}
              loading={mutation.isPending}
              onClick={() => mutation.mutate({ action: 'schedule', at: dayjs(date).toDate() }, { onSuccess: close })}
            >
              Programmer
            </Button>
          </Group>
        </Stack>
      </Modal>
    </>
  );
}
