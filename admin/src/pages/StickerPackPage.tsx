import { ActionIcon, Alert, Anchor, Button, Card, Center, FileButton, Group, Image, Modal, SimpleGrid, Text } from '@mantine/core';
import { modals } from '@mantine/modals';
import { IconArrowLeft, IconPhotoPlus, IconTrash } from '@tabler/icons-react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link, useParams } from 'react-router';
import { addStickers, removeSticker, usePack } from '../api/resources';
import { AccessBadge, Loading, PageHeader, StatusBadge } from '../components/common';
import { PublicationActions } from '../components/PublicationActions';
import { errorMessage, showDone } from '../lib/errors';
import { fr } from '../lib/format';
import { signedUrls } from '../lib/supabase';
import { PackForm } from './StickersPage';

export function StickerPackPage() {
  const { id = '' } = useParams();
  const pack = usePack(id);
  const queries = useQueryClient();
  const [editing, setEditing] = useState(false);
  const [rejected, setRejected] = useState<string[]>([]);
  const paths = pack.data?.stickers.map((s) => s.file_path) ?? [];
  // Stickers are private files: shown through short-lived addresses.
  const urls = useQuery({ queryKey: ['sticker-urls', paths], enabled: paths.length > 0, queryFn: () => signedUrls(paths) });

  const refresh = () => {
    void queries.invalidateQueries({ queryKey: ['pack', id] });
    void queries.invalidateQueries({ queryKey: ['packs'] });
  };
  const add = useMutation({
    mutationFn: (files: File[]) => addStickers(pack.data!, files),
    onSuccess: ({ added, rejected: refused }) => {
      setRejected(refused);
      if (added) showDone(`${added} sticker(s) ajouté(s).`);
      refresh();
    },
  });
  const remove = useMutation({
    mutationFn: (stickerId: string) => removeSticker(pack.data!, stickerId),
    onSuccess: () => {
      showDone('Sticker supprimé.');
      refresh();
    },
  });

  if (pack.isPending) return <Loading />;
  if (!pack.data) return <Alert color="red">{errorMessage(pack.error)}</Alert>;
  const p = pack.data;

  return (
    <>
      <Anchor component={Link} to="/stickers" size="sm" mb="xs" display="inline-flex" style={{ alignItems: 'center', gap: 4 }}>
        <IconArrowLeft size={14} /> Stickers
      </Anchor>
      <PageHeader
        title={
          <Group gap="sm">
            {fr(p.name)}
            <StatusBadge status={p.status} />
            <AccessBadge access={p.access_type} />
          </Group>
        }
        description={`Identifiant ${p.slug} · ${p.stickers.length} sticker(s). La couverture est le premier sticker.`}
        actions={
          <>
            <Button variant="default" onClick={() => setEditing(true)}>
              Modifier
            </Button>
            <PublicationActions
              table="sticker_packs"
              id={p.id}
              status={p.status}
              label={`le pack « ${fr(p.name)} »`}
              blocked={p.stickers.length ? null : 'Ajoutez au moins un sticker.'}
            />
          </>
        }
      />
      <Card withBorder radius="lg" p="md">
        <Group justify="space-between" mb="md">
          <Text size="sm" c="dimmed">
            PNG, JPEG ou WebP, 5 Mo au plus, 96 px de côté au moins. Plusieurs fichiers à la fois.
          </Text>
          <FileButton onChange={(files) => files.length && add.mutate(files)} accept="image/png,image/jpeg,image/webp" multiple>
            {(props) => (
              <Button leftSection={<IconPhotoPlus size={16} />} loading={add.isPending} {...props}>
                Ajouter des stickers
              </Button>
            )}
          </FileButton>
        </Group>
        {rejected.length > 0 && (
          <Alert color="coral" mb="md" withCloseButton onClose={() => setRejected([])} title="Fichiers refusés">
            {rejected.map((r) => (
              <Text key={r} size="sm">
                {r}
              </Text>
            ))}
          </Alert>
        )}
        {p.stickers.length === 0 ? (
          <Text c="dimmed" ta="center" py="xl">
            Aucun sticker pour l’instant.
          </Text>
        ) : (
          <SimpleGrid cols={{ base: 3, sm: 5, lg: 8 }}>
            {p.stickers.map((s, i) => (
              <Card key={s.id} withBorder p="xs" radius="md" pos="relative">
                <Center h={96}>
                  {urls.data?.[s.file_path] ? (
                    <Image src={urls.data[s.file_path]} alt={s.slug} h={88} w={88} fit="contain" />
                  ) : (
                    <Loading />
                  )}
                </Center>
                <Text size="xs" ta="center" truncate>
                  {i === 0 ? `★ ${s.slug}` : s.slug}
                </Text>
                <ActionIcon
                  pos="absolute"
                  top={4}
                  right={4}
                  size="sm"
                  variant="subtle"
                  color="red"
                  aria-label={`Supprimer ${s.slug}`}
                  onClick={() =>
                    modals.openConfirmModal({
                      title: 'Supprimer ce sticker ?',
                      children: <Text size="sm">{`Le sticker « ${s.slug} » sera retiré du pack et son fichier supprimé.`}</Text>,
                      confirmProps: { color: 'red' },
                      onConfirm: () => remove.mutate(s.id),
                    })
                  }
                >
                  <IconTrash size={14} />
                </ActionIcon>
              </Card>
            ))}
          </SimpleGrid>
        )}
      </Card>
      <Modal opened={editing} onClose={() => setEditing(false)} title="Modifier le pack" size="lg">
        {editing && <PackForm pack={p} onDone={() => setEditing(false)} />}
      </Modal>
    </>
  );
}
