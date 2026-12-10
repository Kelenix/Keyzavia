import { Badge, Button, Card, Group, Modal, SegmentedControl, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { IconPlus } from '@tabler/icons-react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { savePack, usePacks } from '../api/resources';
import { AccessBadge, cleanI18n, I18nFields, Loading, PageHeader, StatusBadge, Thumb } from '../components/common';
import { showDone } from '../lib/errors';
import { fr, SLUG_PATTERN, slugify } from '../lib/format';
import { publicUrl } from '../lib/supabase';
import type { Access, StickerPack } from '../lib/types';
import { texts } from './theme-editor/form';

export function StickersPage() {
  const packs = usePacks();
  const [creating, setCreating] = useState(false);
  return (
    <>
      <PageHeader
        title="Stickers"
        description="Packs de stickers du clavier. Chaque image est vérifiée, redimensionnée (512 px) et ré-encodée en PNG."
        actions={
          <Button leftSection={<IconPlus size={16} />} onClick={() => setCreating(true)}>
            Nouveau pack
          </Button>
        }
      />
      {packs.isPending ? (
        <Loading />
      ) : (
        <SimpleGrid cols={{ base: 1, sm: 2, lg: 4 }}>
          {packs.data?.map((pack) => (
            <Card key={pack.id} withBorder radius="lg" p="md" component={Link} to={`/stickers/${pack.id}`}>
              <Group justify="center" mb="sm">
                <Thumb src={pack.cover_path && publicUrl(pack.cover_path)} height={96} width={96} />
              </Group>
              <Text fw={600}>{fr(pack.name)}</Text>
              <Text size="xs" c="dimmed" mb="xs">
                {pack.slug}
              </Text>
              <Group gap={6}>
                <StatusBadge status={pack.status} />
                <AccessBadge access={pack.access_type} />
                <Badge variant="light" color="gray">
                  {pack.stickers.length} sticker(s)
                </Badge>
              </Group>
            </Card>
          ))}
        </SimpleGrid>
      )}
      <Modal opened={creating} onClose={() => setCreating(false)} title="Nouveau pack" size="lg">
        {creating && <PackForm pack={null} onDone={() => setCreating(false)} />}
      </Modal>
    </>
  );
}

/** A pack is free or comes with Keyzavia Plus; a pack sold alone keeps its existing product. */
export function PackForm({ pack, onDone }: { pack: StickerPack | null; onDone: () => void }) {
  const queries = useQueryClient();
  const navigate = useNavigate();
  const form = useForm({
    initialValues: {
      slug: pack?.slug ?? '',
      name: texts(pack?.name),
      description: texts(pack?.description),
      access_type: pack?.access_type ?? ('free' as Access),
    },
    validate: {
      slug: (v) => (SLUG_PATTERN.test(v) ? null : 'Minuscules, chiffres et tirets.'),
      name: { en: (v) => (v.trim() ? null : 'Obligatoire en anglais.') },
      description: {
        en: (v, values) =>
          !v.trim() && (values.description.fr.trim() || values.description.it.trim())
            ? 'Obligatoire en anglais dès qu’une traduction est remplie.'
            : null,
      },
    },
    onValuesChange: (values, previous) => {
      if (!pack && values.name.en !== previous.name.en && previous.slug === slugify(previous.name.en)) {
        form.setFieldValue('slug', slugify(values.name.en));
      }
    },
  });
  const save = useMutation({
    mutationFn: (values: typeof form.values) => {
      const description = cleanI18n(values.description);
      return savePack(pack?.id ?? null, {
        slug: values.slug,
        name: cleanI18n(values.name),
        description: description.en ? description : null,
        access_type: values.access_type,
      });
    },
    onSuccess: (id) => {
      showDone('Pack enregistré.');
      void queries.invalidateQueries({ queryKey: ['packs'] });
      void queries.invalidateQueries({ queryKey: ['pack', id] });
      onDone();
      if (!pack) navigate(`/stickers/${id}`);
    },
  });
  return (
    <form onSubmit={form.onSubmit((values) => save.mutate(values))}>
      <Stack>
        <I18nFields form={form} path="name" label="Nom" required maxLength={60} />
        <I18nFields form={form} path="description" label="Description (facultative)" multiline maxLength={500} />
        <TextInput
          label="Identifiant"
          description="Utilisé dans les adresses des fichiers ; figé après la première publication."
          disabled={Boolean(pack?.published_at) || Boolean(pack?.stickers.length)}
          {...form.getInputProps('slug')}
        />
        <SegmentedControl
          data={[
            { value: 'free', label: 'Gratuit' },
            { value: 'premium', label: 'Premium (Keyzavia Plus)' },
            { value: 'purchase', label: 'Achat seul', disabled: pack?.access_type !== 'purchase' },
          ]}
          {...form.getInputProps('access_type')}
        />
        <Group justify="flex-end">
          <Button type="submit" loading={save.isPending}>
            Enregistrer
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
