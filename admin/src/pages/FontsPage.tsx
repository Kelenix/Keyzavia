import { Alert, Badge, Button, Card, FileInput, Group, Modal, SegmentedControl, Stack, Table, Text, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { IconUpload } from '@tabler/icons-react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { useFonts } from '../api/catalog';
import { importFont, inspectFont, updateFont } from '../api/resources';
import { AccessBadge, Loading, PageHeader, StatusBadge, Thumb } from '../components/common';
import { PublicationActions } from '../components/PublicationActions';
import { errorMessage, showDone } from '../lib/errors';
import { formatBytes, SLUG_PATTERN, slugify } from '../lib/format';
import { publicUrl } from '../lib/supabase';
import type { Access, Font } from '../lib/types';

/** A font is free or comes with Keyzavia Plus: open licenses forbid selling the font alone. */
const ACCESS = [
  { value: 'free', label: 'Gratuite' },
  { value: 'premium', label: 'Premium (Keyzavia Plus)' },
];

export function FontsPage() {
  const fonts = useFonts();
  const [importing, setImporting] = useState(false);
  const [editing, setEditing] = useState<Font | null>(null);
  return (
    <>
      <PageHeader
        title="Polices"
        description="Polices proposées aux thèmes et au Studio. Le fichier est vérifié (vrai type, licence compatible) et son aperçu est créé automatiquement."
        actions={
          <Button leftSection={<IconUpload size={16} />} onClick={() => setImporting(true)}>
            Importer une police
          </Button>
        }
      />
      <Card withBorder radius="lg" p="md">
        {fonts.isPending ? (
          <Loading />
        ) : (
          <Table.ScrollContainer minWidth={820}>
            <Table verticalSpacing="sm">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th w={200}>Aperçu</Table.Th>
                  <Table.Th>Famille</Table.Th>
                  <Table.Th>Accès</Table.Th>
                  <Table.Th>Licence</Table.Th>
                  <Table.Th ta="right">Taille</Table.Th>
                  <Table.Th>Statut</Table.Th>
                  <Table.Th />
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {fonts.data?.map((font) => (
                  <Table.Tr key={font.id}>
                    <Table.Td>
                      <Thumb src={font.preview_path && publicUrl(font.preview_path)} height={52} />
                    </Table.Td>
                    <Table.Td>
                      <Text fw={600} size="sm">
                        {font.family}
                      </Text>
                      <Text size="xs" c="dimmed">
                        {font.slug}
                      </Text>
                    </Table.Td>
                    <Table.Td>
                      <AccessBadge access={font.access_type} />
                    </Table.Td>
                    <Table.Td maw={220}>
                      <Text size="xs" lineClamp={2}>
                        {font.license}
                      </Text>
                    </Table.Td>
                    <Table.Td ta="right">{formatBytes(font.size_bytes)}</Table.Td>
                    <Table.Td>
                      <StatusBadge status={font.status} />
                    </Table.Td>
                    <Table.Td>
                      {font.is_bundled ? (
                        <Badge variant="outline" color="gray">
                          Intégrée à l’application
                        </Badge>
                      ) : (
                        <Group gap="xs" justify="flex-end" wrap="nowrap">
                          <Button variant="subtle" size="xs" onClick={() => setEditing(font)}>
                            Modifier
                          </Button>
                          <PublicationActions table="fonts" id={font.id} status={font.status} label={`la police ${font.family}`} />
                        </Group>
                      )}
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        )}
      </Card>
      <Modal opened={importing} onClose={() => setImporting(false)} title="Importer une police" size="lg">
        {importing && <ImportFontForm taken={(fonts.data ?? []).map((f) => f.slug)} onDone={() => setImporting(false)} />}
      </Modal>
      <Modal opened={editing !== null} onClose={() => setEditing(null)} title={`Modifier ${editing?.family ?? ''}`}>
        {editing && <EditFontForm font={editing} onDone={() => setEditing(null)} />}
      </Modal>
    </>
  );
}

function ImportFontForm({ taken, onDone }: { taken: string[]; onDone: () => void }) {
  const queries = useQueryClient();
  const [fileError, setFileError] = useState<string | null>(null);
  const form = useForm({
    initialValues: { file: null as File | null, slug: '', family: '', license: '', access_type: 'free' as Access },
    validate: {
      file: (v) => (v ? null : 'Choisissez un fichier .ttf ou .otf.'),
      slug: (v) => (!SLUG_PATTERN.test(v) ? 'Minuscules, chiffres et tirets.' : taken.includes(v) ? 'Identifiant déjà utilisé.' : null),
      family: (v) => (v.trim() ? null : 'Nom requis.'),
      license: (v) => (v.trim() ? null : 'Licence requise.'),
    },
  });
  const choose = async (file: File | null) => {
    setFileError(null);
    form.setFieldValue('file', file);
    if (!file) return;
    try {
      const info = await inspectFont(file);
      form.setValues({ slug: slugify(info.family), family: info.family, license: info.license });
    } catch (e) {
      form.setFieldValue('file', null);
      setFileError(errorMessage(e));
    }
  };
  const save = useMutation({
    mutationFn: (values: typeof form.values) =>
      importFont({ file: values.file!, slug: values.slug, family: values.family.trim(), license: values.license.trim(), access_type: values.access_type }),
    onSuccess: () => {
      showDone('Police importée en brouillon : publiez-la pour la proposer dans l’application.');
      void queries.invalidateQueries({ queryKey: ['fonts'] });
      onDone();
    },
  });
  return (
    <form onSubmit={form.onSubmit((values) => save.mutate(values))}>
      <Stack>
        <FileInput
          label="Fichier de police"
          description="TrueType (.ttf) ou OpenType (.otf), 5 Mo au plus. Les polices dont la licence interdit l’intégration sont refusées."
          accept=".ttf,.otf,font/ttf,font/otf"
          clearable
          value={form.values.file}
          onChange={choose}
          error={form.errors.file}
        />
        {fileError && <Alert color="red">{fileError}</Alert>}
        <Group grow align="flex-start">
          <TextInput label="Nom affiché" maxLength={80} {...form.getInputProps('family')} />
          <TextInput label="Identifiant" {...form.getInputProps('slug')} />
        </Group>
        <TextInput label="Licence" description="Lue dans le fichier ; vérifiez-la." maxLength={200} {...form.getInputProps('license')} />
        <SegmentedControl data={ACCESS} {...form.getInputProps('access_type')} />
        <Group justify="flex-end">
          <Button type="submit" loading={save.isPending}>
            Importer
          </Button>
        </Group>
      </Stack>
    </form>
  );
}

function EditFontForm({ font, onDone }: { font: Font; onDone: () => void }) {
  const queries = useQueryClient();
  const form = useForm({
    initialValues: { license: font.license, access_type: font.access_type },
    validate: { license: (v) => (v.trim() ? null : 'Licence requise.') },
  });
  const save = useMutation({
    mutationFn: (values: typeof form.values) => updateFont(font.id, { ...values, license: values.license.trim() }),
    onSuccess: () => {
      showDone('Police enregistrée.');
      void queries.invalidateQueries({ queryKey: ['fonts'] });
      onDone();
    },
  });
  return (
    <form onSubmit={form.onSubmit((values) => save.mutate(values))}>
      <Stack>
        <TextInput label="Licence" maxLength={200} {...form.getInputProps('license')} />
        <SegmentedControl data={ACCESS} {...form.getInputProps('access_type')} />
        <Group justify="flex-end">
          <Button type="submit" loading={save.isPending}>
            Enregistrer
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
