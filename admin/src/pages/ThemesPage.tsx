import { Button, Card, Group, Pagination, Select, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { IconPlus, IconSearch } from '@tabler/icons-react';
import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { useCategories } from '../api/catalog';
import { PAGE_SIZE, useThemeList } from '../api/themes';
import { AccessBadge, Loading, PageHeader, StatusBadge, Thumb } from '../components/common';
import { formatDateTime, formatNumber, fr, STATUS_LABELS } from '../lib/format';
import { publicUrl } from '../lib/supabase';
import { thumbnailOf, type Status } from '../lib/types';

export function ThemesPage() {
  const navigate = useNavigate();
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState<Status | null>(null);
  const [categoryId, setCategoryId] = useState<string | null>(null);
  const [page, setPage] = useState(1);
  const [debounced] = useDebouncedValue(search, 300);
  const categories = useCategories();
  const list = useThemeList({ search: debounced, status, categoryId, page });

  const filter = <T,>(set: (value: T) => void) => (value: T) => {
    set(value);
    setPage(1);
  };

  return (
    <>
      <PageHeader
        title="Thèmes"
        description="Catalogue des thèmes du clavier : création, apparence, publication et statistiques."
        actions={
          <Button component={Link} to="/themes/new" leftSection={<IconPlus size={16} />}>
            Nouveau thème
          </Button>
        }
      />
      <Card withBorder radius="lg" p="md">
        <Group mb="md" grow preventGrowOverflow={false} wrap="wrap">
          <TextInput
            placeholder="Rechercher (nom, mot-clé, identifiant)"
            leftSection={<IconSearch size={16} />}
            value={search}
            onChange={(e) => filter(setSearch)(e.currentTarget.value)}
            miw={240}
          />
          <Select
            placeholder="Tous les statuts"
            clearable
            data={Object.entries(STATUS_LABELS).map(([value, label]) => ({ value, label }))}
            value={status}
            onChange={(v) => filter(setStatus)(v as Status | null)}
          />
          <Select
            placeholder="Toutes les catégories"
            clearable
            searchable
            data={(categories.data ?? []).map((c) => ({ value: c.id, label: fr(c.name) }))}
            value={categoryId}
            onChange={filter(setCategoryId)}
          />
        </Group>
        {list.isPending ? (
          <Loading />
        ) : (
          <Table.ScrollContainer minWidth={760}>
            <Table highlightOnHover verticalSpacing="xs">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th w={110}>Aperçu</Table.Th>
                  <Table.Th>Nom</Table.Th>
                  <Table.Th>Catégorie</Table.Th>
                  <Table.Th>Accès</Table.Th>
                  <Table.Th>Statut</Table.Th>
                  <Table.Th ta="right">Téléchargements</Table.Th>
                  <Table.Th>Modifié</Table.Th>
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {list.data?.rows.map((theme) => {
                  const thumbnail = thumbnailOf(theme);
                  return (
                    <Table.Tr key={theme.id} style={{ cursor: 'pointer' }} onClick={() => navigate(`/themes/${theme.id}`)}>
                      <Table.Td>
                        <Thumb src={thumbnail && publicUrl(thumbnail)} height={44} />
                      </Table.Td>
                      <Table.Td>
                        <Text fw={600} size="sm">
                          {fr(theme.name)}
                        </Text>
                        <Text size="xs" c="dimmed">
                          {theme.slug}
                        </Text>
                      </Table.Td>
                      <Table.Td>{fr(theme.category?.name)}</Table.Td>
                      <Table.Td>
                        <AccessBadge access={theme.access_type} />
                      </Table.Td>
                      <Table.Td>
                        <StatusBadge status={theme.status} publishedAt={theme.published_at} />
                      </Table.Td>
                      <Table.Td ta="right">{formatNumber(theme.download_count)}</Table.Td>
                      <Table.Td>
                        <Text size="xs">{formatDateTime(theme.updated_at)}</Text>
                      </Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
            {list.data?.rows.length === 0 && (
              <Text c="dimmed" ta="center" py="lg">
                Aucun thème ne correspond.
              </Text>
            )}
          </Table.ScrollContainer>
        )}
        <Group justify="space-between" mt="md">
          <Text size="sm" c="dimmed">
            {formatNumber(list.data?.total ?? 0)} thème(s)
          </Text>
          <Pagination total={Math.ceil((list.data?.total ?? 0) / PAGE_SIZE)} value={page} onChange={setPage} />
        </Group>
      </Card>
    </>
  );
}
