import {
  Alert,
  Badge,
  Button,
  Card,
  Group,
  Modal,
  MultiSelect,
  NumberInput,
  Select,
  SimpleGrid,
  Stack,
  Switch,
  Table,
  Text,
  TextInput,
  Title,
} from '@mantine/core';
import { DateTimePicker } from '@mantine/dates';
import { useForm, type FormValidateInput, type UseFormReturnType } from '@mantine/form';
import { modals } from '@mantine/modals';
import { IconPlus } from '@tabler/icons-react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import dayjs from 'dayjs';
import { useEffect, useState, type ReactNode } from 'react';
import { saveCollection, saveSetting, useCollections, useSettings, useThemeChoices, type Collection } from '../api/operations';
import { cleanI18n, I18nFields, Loading, PageHeader } from '../components/common';
import { showDone } from '../lib/errors';
import { formatDate, fr, SLUG_PATTERN, slugify, STATUS_LABELS } from '../lib/format';
import { KEY_SHAPES } from '../lib/themeConfig';
import type { Status } from '../lib/types';
import { texts } from './theme-editor/form';

type Values = Record<string, unknown>;

interface SettingProps<T extends Values> {
  settingKey: string;
  title: string;
  description: string;
  defaults: T;
  validate?: FormValidateInput<T>;
  /** A confirmation to ask before saving, or null. */
  confirm?: (values: T, current: T) => string | null;
  children: (form: UseFormReturnType<T>) => ReactNode;
}

/**
 * One public setting (§15.6). The app reads the settings with the catalog: a change reaches the
 * phones at their next catalog refresh, without a new version of the app.
 */
function SettingCard<T extends Values>({ settingKey, title, description, defaults, validate, confirm, children }: SettingProps<T>) {
  const settings = useSettings();
  const queries = useQueryClient();
  const current = settings.data?.[settingKey];
  const values = { ...defaults, ...current } as T;
  const form = useForm<T>({ initialValues: values, validate });
  const signature = JSON.stringify(current);
  useEffect(() => {
    form.setValues(values);
    form.resetDirty(values);
  }, [signature]);
  const save = useMutation({
    mutationFn: (edited: T) => saveSetting(settingKey, current, edited),
    onSuccess: () => {
      showDone('Configuration enregistrée : les téléphones l’appliquent à leur prochaine mise à jour du catalogue.');
      void queries.invalidateQueries({ queryKey: ['settings'] });
    },
  });
  const submit = form.onSubmit((edited) => {
    const message = confirm?.(edited, values);
    if (!message) return save.mutate(edited);
    modals.openConfirmModal({ title: 'Confirmer', children: <Text size="sm">{message}</Text>, onConfirm: () => save.mutate(edited) });
  });
  return (
    <Card withBorder radius="lg" p="md" component="form" onSubmit={submit}>
      <Group justify="space-between" mb={4}>
        <Title order={3} size="h5">
          {title}
        </Title>
        <Button type="submit" size="xs" disabled={!form.isDirty()} loading={save.isPending}>
          Enregistrer
        </Button>
      </Group>
      <Text size="xs" c="dimmed" mb="md">
        {description}
      </Text>
      <Stack gap="sm">{children(form)}</Stack>
    </Card>
  );
}

const switchProps = <T extends Values>(form: UseFormReturnType<T>, path: string) => form.getInputProps(path, { type: 'checkbox' });

export function SettingsPage() {
  const settings = useSettings();
  const themes = useThemeChoices();
  if (!settings.data) return <Loading />;
  const freeThemes = (themes.data ?? []).filter((t) => t.status === 'published' && t.access_type === 'free');

  return (
    <>
      <PageHeader
        title="Configuration"
        description="Réglages lus par l’application avec le catalogue : ils changent son comportement sans nouvelle version."
      />
      <SimpleGrid cols={{ base: 1, lg: 2 }} spacing="lg">
        <SettingCard
          settingKey="maintenance"
          title="Mode maintenance"
          description="Affiche un message dans l’application. Le clavier reste toujours utilisable : la saisie n’est jamais bloquée."
          defaults={{ enabled: false, message: texts() }}
          validate={{ message: { en: (v, values) => (values.enabled && !String(v).trim() ? 'Message anglais requis.' : null) } }}
          confirm={(v, before) =>
            v.enabled && !before.enabled ? 'Activer la maintenance : le message s’affichera chez tous les utilisateurs.' : null
          }
        >
          {(form) => (
            <>
              <Switch label="Maintenance activée" {...switchProps(form, 'enabled')} />
              <I18nFields form={form} path="message" label="Message" multiline maxLength={300} />
            </>
          )}
        </SettingCard>

        <SettingCard
          settingKey="min_app_version"
          title="Version minimale"
          description="En dessous, l’application demande une mise à jour. Le clavier continue de fonctionner."
          defaults={{ android: '1.0.0' }}
          validate={{ android: (v) => (/^\d+\.\d+\.\d+$/.test(String(v)) ? null : 'Format 1.2.3') }}
          confirm={(v, before) =>
            v.android !== before.android ? `Exiger la version ${String(v.android)} : les versions plus anciennes devront être mises à jour.` : null
          }
        >
          {(form) => <TextInput label="Android" placeholder="1.0.0" {...form.getInputProps('android')} />}
        </SettingCard>

        <SettingCard
          settingKey="ads"
          title="Publicités"
          description="Formats affichés aux utilisateurs sans Keyzavia Plus. Jamais dans le clavier pendant la saisie."
          defaults={{ banner: true, native: true, rewarded: true, interstitial: true, interstitialMinIntervalSeconds: 240 }}
        >
          {(form) => (
            <>
              <SimpleGrid cols={2}>
                <Switch label="Bannières" {...switchProps(form, 'banner')} />
                <Switch label="Natives (catalogue)" {...switchProps(form, 'native')} />
                <Switch label="Récompensées" {...switchProps(form, 'rewarded')} />
                <Switch label="Interstitielles" {...switchProps(form, 'interstitial')} />
              </SimpleGrid>
              <NumberInput
                label="Délai minimal entre deux interstitielles (secondes)"
                min={30}
                max={3600}
                {...form.getInputProps('interstitialMinIntervalSeconds')}
              />
            </>
          )}
        </SettingCard>

        <SettingCard
          settingKey="rewards"
          title="Récompenses"
          description="Déblocage temporaire d’un thème premium après une publicité récompensée."
          defaults={{ durationHours: 24, dailyLimit: 3 }}
        >
          {(form) => (
            <SimpleGrid cols={2}>
              <NumberInput label="Durée du déblocage (heures)" min={1} max={168} {...form.getInputProps('durationHours')} />
              <NumberInput label="Récompenses par jour" min={0} max={20} {...form.getInputProps('dailyLimit')} />
            </SimpleGrid>
          )}
        </SettingCard>

        <SettingCard
          settingKey="free_limits"
          title="Limites de la version gratuite"
          description="Ce que le Studio permet sans Keyzavia Plus."
          defaults={{ customThemes: 3, gradientColors: 2, keyShapes: ['rounded', 'square', 'pill'], radialGradients: false, advancedEffects: false, freeSounds: 3 }}
          validate={{ keyShapes: (v) => (Array.isArray(v) && v.length ? null : 'Au moins une forme.') }}
        >
          {(form) => (
            <>
              <SimpleGrid cols={3}>
                <NumberInput label="Thèmes personnels" min={0} max={50} {...form.getInputProps('customThemes')} />
                <NumberInput label="Couleurs de dégradé" min={2} max={4} {...form.getInputProps('gradientColors')} />
                <NumberInput label="Sons gratuits" min={0} max={50} {...form.getInputProps('freeSounds')} />
              </SimpleGrid>
              <MultiSelect label="Formes de touches gratuites" data={KEY_SHAPES} {...form.getInputProps('keyShapes')} />
              <Group>
                <Switch label="Dégradés radiaux" {...switchProps(form, 'radialGradients')} />
                <Switch label="Effets avancés (halo, onde)" {...switchProps(form, 'advancedEffects')} />
              </Group>
            </>
          )}
        </SettingCard>

        <SettingCard
          settingKey="notifications"
          title="Notifications"
          description="Rappels de nouveaux contenus, vérifiés par l’application à intervalle régulier."
          defaults={{ newContent: true, checkIntervalHours: 12 }}
        >
          {(form) => (
            <>
              <Switch label="Signaler les nouveaux thèmes" {...switchProps(form, 'newContent')} />
              <NumberInput label="Intervalle de vérification (heures)" min={1} max={168} {...form.getInputProps('checkIntervalHours')} />
            </>
          )}
        </SettingCard>

        <SettingCard
          settingKey="default_theme"
          title="Thème par défaut"
          description="Appliqué au premier lancement du clavier. Seuls les thèmes gratuits publiés sont proposés."
          defaults={{ slug: 'pure-white' }}
        >
          {(form) => (
            <Select
              label="Thème"
              searchable
              allowDeselect={false}
              data={freeThemes.map((t) => ({ value: t.slug, label: `${fr(t.name)} (${t.slug})` }))}
              {...form.getInputProps('slug')}
            />
          )}
        </SettingCard>
      </SimpleGrid>
      <Collections />
    </>
  );
}

const KINDS = [
  { value: 'featured', label: 'À la une' },
  { value: 'seasonal', label: 'Saisonnière' },
  { value: 'editorial', label: 'Sélection' },
];

/** The collections shown on the catalog home (« À la une », seasonal selections). */
function Collections() {
  const collections = useCollections();
  const [editing, setEditing] = useState<Collection | 'new' | null>(null);
  return (
    <Card withBorder radius="lg" p="md" mt="lg">
      <Group justify="space-between" mb="md">
        <div>
          <Title order={3} size="h5">
            Collections mises en avant
          </Title>
          <Text size="xs" c="dimmed">
            Sélections de thèmes affichées en tête du catalogue, éventuellement sur une période.
          </Text>
        </div>
        <Button size="xs" leftSection={<IconPlus size={14} />} onClick={() => setEditing('new')}>
          Nouvelle collection
        </Button>
      </Group>
      {collections.isPending ? (
        <Loading />
      ) : (
        <Table.ScrollContainer minWidth={640}>
          <Table verticalSpacing="xs">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>Nom</Table.Th>
                <Table.Th>Type</Table.Th>
                <Table.Th>Période</Table.Th>
                <Table.Th ta="right">Thèmes</Table.Th>
                <Table.Th>Active</Table.Th>
                <Table.Th />
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {collections.data?.map((c) => (
                <Table.Tr key={c.id}>
                  <Table.Td fw={600}>{fr(c.name)}</Table.Td>
                  <Table.Td>{KINDS.find((k) => k.value === c.kind)?.label}</Table.Td>
                  <Table.Td>
                    <Text size="xs">
                      {c.starts_at || c.ends_at ? `${formatDate(c.starts_at)} → ${formatDate(c.ends_at)}` : 'Toujours'}
                    </Text>
                  </Table.Td>
                  <Table.Td ta="right">{c.collection_items.filter((i) => i.theme_id).length}</Table.Td>
                  <Table.Td>
                    <Badge color={c.is_active ? 'mint' : 'gray'} variant="light">
                      {c.is_active ? 'Oui' : 'Non'}
                    </Badge>
                  </Table.Td>
                  <Table.Td ta="right">
                    <Button variant="subtle" size="xs" onClick={() => setEditing(c)}>
                      Modifier
                    </Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
      <Modal
        opened={editing !== null}
        onClose={() => setEditing(null)}
        title={editing === 'new' ? 'Nouvelle collection' : 'Modifier la collection'}
        size="lg"
      >
        {editing !== null && <CollectionForm collection={editing === 'new' ? null : editing} onDone={() => setEditing(null)} />}
      </Modal>
    </Card>
  );
}

const toPicker = (value: string | null) => (value ? dayjs(value).format('YYYY-MM-DD HH:mm:ss') : null);
const fromPicker = (value: string | null) => (value ? dayjs(value).toISOString() : null);

function CollectionForm({ collection, onDone }: { collection: Collection | null; onDone: () => void }) {
  const queries = useQueryClient();
  const themes = useThemeChoices();
  const form = useForm({
    initialValues: {
      slug: collection?.slug ?? '',
      kind: collection?.kind ?? ('featured' as Collection['kind']),
      name: texts(collection?.name),
      starts_at: toPicker(collection?.starts_at ?? null),
      ends_at: toPicker(collection?.ends_at ?? null),
      is_active: collection?.is_active ?? true,
      themeIds: (collection?.collection_items ?? [])
        .filter((i) => i.theme_id)
        .sort((a, b) => a.position - b.position)
        .map((i) => i.theme_id!),
    },
    validate: {
      slug: (v) => (SLUG_PATTERN.test(v) ? null : 'Minuscules, chiffres et tirets.'),
      name: { en: (v) => (v.trim() ? null : 'Obligatoire en anglais.') },
      ends_at: (v, values) => (v && values.starts_at && !dayjs(v).isAfter(values.starts_at) ? 'La fin doit suivre le début.' : null),
    },
    onValuesChange: (values, previous) => {
      if (!collection && values.name.en !== previous.name.en && previous.slug === slugify(previous.name.en)) {
        form.setFieldValue('slug', slugify(values.name.en));
      }
    },
  });
  const save = useMutation({
    mutationFn: (v: typeof form.values) =>
      saveCollection(collection, {
        slug: v.slug,
        kind: v.kind,
        name: cleanI18n(v.name),
        starts_at: fromPicker(v.starts_at),
        ends_at: fromPicker(v.ends_at),
        is_active: v.is_active,
        themeIds: v.themeIds,
      }),
    onSuccess: () => {
      showDone('Collection enregistrée.');
      void queries.invalidateQueries({ queryKey: ['collections'] });
      onDone();
    },
  });
  return (
    <form onSubmit={form.onSubmit((v) => save.mutate(v))}>
      <Stack>
        <I18nFields form={form} path="name" label="Nom" required maxLength={60} />
        <Group grow align="flex-start">
          <TextInput label="Identifiant" {...form.getInputProps('slug')} />
          <Select label="Type" data={KINDS} allowDeselect={false} {...form.getInputProps('kind')} />
        </Group>
        <Group grow align="flex-start">
          <DateTimePicker label="Début (facultatif)" clearable valueFormat="DD/MM/YYYY HH:mm" {...form.getInputProps('starts_at')} />
          <DateTimePicker label="Fin (facultative)" clearable valueFormat="DD/MM/YYYY HH:mm" {...form.getInputProps('ends_at')} />
        </Group>
        <MultiSelect
          label="Thèmes, dans l’ordre d’affichage"
          description="Seuls les thèmes publiés apparaissent dans l’application."
          searchable
          data={(themes.data ?? []).map((t) => ({
            value: t.id,
            label: `${fr(t.name)}${t.status === 'published' ? '' : ` (${STATUS_LABELS[t.status as Status].toLowerCase()})`}`,
          }))}
          {...form.getInputProps('themeIds')}
        />
        <Switch label="Active" {...form.getInputProps('is_active', { type: 'checkbox' })} />
        {form.values.themeIds.length === 0 && <Alert color="sunshine" c="dark">Une collection vide n’est pas affichée.</Alert>}
        <Group justify="flex-end">
          <Button type="submit" loading={save.isPending}>
            Enregistrer
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
