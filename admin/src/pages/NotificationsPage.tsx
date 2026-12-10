import { Badge, Button, Card, Group, Modal, Select, Stack, Table, Text, TextInput } from '@mantine/core';
import { DateTimePicker } from '@mantine/dates';
import { useForm } from '@mantine/form';
import { IconPlus } from '@tabler/icons-react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import dayjs from 'dayjs';
import { useState } from 'react';
import { saveNotification, useNotifications } from '../api/operations';
import { cleanI18n, I18nFields, Loading, PageHeader, requiredEnglish, StatusBadge } from '../components/common';
import { PublicationActions } from '../components/PublicationActions';
import { showDone } from '../lib/errors';
import { formatDateTime, fr, SLUG_PATTERN, slugify } from '../lib/format';
import type { AppNotification, Audience } from '../lib/types';
import { texts } from './theme-editor/form';

const AUDIENCES: { value: Audience; label: string }[] = [
  { value: 'all', label: 'Tout le monde' },
  { value: 'free', label: 'Sans Keyzavia Plus' },
  { value: 'plus', label: 'Abonnés Keyzavia Plus' },
];
const audienceLabel = (audience: Audience) => AUDIENCES.find((a) => a.value === audience)!.label;
/** Same rule as the database: a route of the app, never an external address. */
const LINK_PATTERN = /^\/[a-z0-9/_?=&.-]*$/;

/** News of the app's inbox, also announced by a local notification to those who asked (ADR-056). */
export function NotificationsPage() {
  const notifications = useNotifications();
  const [editing, setEditing] = useState<AppNotification | 'new' | null>(null);

  return (
    <>
      <PageHeader
        title="Notifications"
        description="Nouveautés et promotions de la boîte de réception de l’application. Les utilisateurs qui l’ont demandé reçoivent aussi une notification sur leur téléphone, au plus tard à la vérification suivante (toutes les 12 heures par défaut, voir Configuration)."
        actions={
          <Button leftSection={<IconPlus size={16} />} onClick={() => setEditing('new')}>
            Nouvelle notification
          </Button>
        }
      />
      <Card withBorder radius="lg" p="md">
        {notifications.isPending ? (
          <Loading />
        ) : notifications.data?.length ? (
          <Table.ScrollContainer minWidth={880}>
            <Table highlightOnHover verticalSpacing="sm">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>Titre</Table.Th>
                  <Table.Th>Pour</Table.Th>
                  <Table.Th>Statut</Table.Th>
                  <Table.Th>Publication</Table.Th>
                  <Table.Th>Fin</Table.Th>
                  <Table.Th />
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {notifications.data.map((n) => (
                  <Table.Tr key={n.id}>
                    <Table.Td>
                      <Text fw={600}>{fr(n.title)}</Text>
                      <Text size="xs" c="dimmed">
                        {n.link ?? 'Sans lien'}
                      </Text>
                    </Table.Td>
                    <Table.Td>
                      <Badge variant="light" color={n.audience === 'plus' ? 'sunshine' : 'gray'} c={n.audience === 'plus' ? 'dark' : undefined}>
                        {audienceLabel(n.audience)}
                      </Badge>
                    </Table.Td>
                    <Table.Td>
                      <StatusBadge status={n.status} publishedAt={n.published_at} />
                    </Table.Td>
                    <Table.Td>{formatDateTime(n.published_at)}</Table.Td>
                    <Table.Td>{formatDateTime(n.ends_at)}</Table.Td>
                    <Table.Td>
                      <Group gap="xs" justify="flex-end" wrap="nowrap">
                        <Button variant="subtle" size="xs" onClick={() => setEditing(n)}>
                          Modifier
                        </Button>
                        <PublicationActions table="notifications" id={n.id} status={n.status} label={`la notification « ${fr(n.title)} »`} />
                      </Group>
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        ) : (
          <Text c="dimmed" size="sm">
            Aucune notification pour l’instant.
          </Text>
        )}
      </Card>
      <Modal
        opened={editing !== null}
        onClose={() => setEditing(null)}
        title={editing === 'new' ? 'Nouvelle notification' : 'Modifier la notification'}
        size="xl"
      >
        {editing !== null && <NotificationForm notification={editing === 'new' ? null : editing} onDone={() => setEditing(null)} />}
      </Modal>
    </>
  );
}

function NotificationForm({ notification, onDone }: { notification: AppNotification | null; onDone: () => void }) {
  const queries = useQueryClient();
  const form = useForm({
    initialValues: {
      slug: notification?.slug ?? '',
      title: texts(notification?.title),
      body: texts(notification?.body),
      link: notification?.link ?? '',
      audience: notification?.audience ?? ('all' as Audience),
      ends_at: notification?.ends_at ?? (null as string | null),
    },
    validate: {
      slug: (v) => (SLUG_PATTERN.test(v) ? null : 'Minuscules, chiffres et tirets.'),
      title: { en: requiredEnglish },
      body: { en: requiredEnglish },
      link: (v) => (!v || LINK_PATTERN.test(v) ? null : 'Un écran de l’app, par exemple /premium ou /theme/aurore.'),
      ends_at: (v) => (!v || dayjs(v).isAfter(dayjs()) ? null : 'La fin doit être dans le futur.'),
    },
    onValuesChange: (values, previous) => {
      if (!notification && values.title.en !== previous.title.en && previous.slug === slugify(previous.title.en)) {
        form.setFieldValue('slug', slugify(values.title.en));
      }
    },
  });
  const save = useMutation({
    mutationFn: (values: typeof form.values) =>
      saveNotification(notification?.id ?? null, {
        slug: values.slug,
        title: cleanI18n(values.title),
        body: cleanI18n(values.body),
        link: values.link || null,
        audience: values.audience,
        ends_at: values.ends_at ? dayjs(values.ends_at).toISOString() : null,
      }),
    onSuccess: () => {
      showDone('Notification enregistrée. Publiez-la depuis la liste.');
      void queries.invalidateQueries({ queryKey: ['notifications'] });
      onDone();
    },
  });
  return (
    <form onSubmit={form.onSubmit((values) => save.mutate(values))}>
      <Stack>
        <I18nFields form={form} path="title" label="Titre" required maxLength={80} />
        <I18nFields form={form} path="body" label="Texte" required multiline maxLength={300} />
        <Group grow align="flex-start">
          <TextInput label="Lien dans l’app (facultatif)" placeholder="/premium" {...form.getInputProps('link')} />
          <Select label="Pour" data={AUDIENCES} allowDeselect={false} {...form.getInputProps('audience')} />
        </Group>
        <Group grow align="flex-start">
          <TextInput label="Identifiant" {...form.getInputProps('slug')} />
          <DateTimePicker
            label="Fin (facultative)"
            description="La notification disparaît de la boîte de réception à cette date."
            clearable
            valueFormat="DD/MM/YYYY HH:mm"
            minDate={dayjs().format('YYYY-MM-DD HH:mm:ss')}
            {...form.getInputProps('ends_at')}
          />
        </Group>
        <Group justify="flex-end">
          <Button type="submit" loading={save.isPending}>
            Enregistrer
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
