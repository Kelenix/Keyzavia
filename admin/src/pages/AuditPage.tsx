import { Badge, Card, Code, Drawer, Group, Pagination, Select, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { AUDIT_PAGE_SIZE, changedFields, useAdministrators, useAudit, type AuditEntry } from '../api/operations';
import { Loading, PageHeader } from '../components/common';
import { formatDateTime, formatNumber } from '../lib/format';

const ENTITIES: Record<string, string> = {
  themes: 'Thèmes',
  theme_assets: 'Images de thèmes',
  categories: 'Catégories',
  collections: 'Collections',
  collection_items: 'Thèmes des collections',
  fonts: 'Polices',
  sounds: 'Sons',
  sticker_packs: 'Packs de stickers',
  stickers: 'Stickers',
  products: 'Produits',
  product_items: 'Contenus des produits',
  app_settings: 'Configuration',
  notifications: 'Notifications',
  administrators: 'Administrateurs',
  roles: 'Rôles',
};

const ACTIONS: Record<AuditEntry['action'], { label: string; color: string }> = {
  insert: { label: 'Ajout', color: 'mint' },
  update: { label: 'Modification', color: 'electric' },
  delete: { label: 'Suppression', color: 'coral' },
};

const show = (value: unknown) => (value === undefined ? '—' : JSON.stringify(value, null, 1));

/** Every administrative change, written by the database itself and impossible to alter (H16). */
export function AuditPage() {
  const [entity, setEntity] = useState<string | null>(null);
  const [page, setPage] = useState(1);
  const [open, setOpen] = useState<AuditEntry | null>(null);
  const audit = useAudit({ entity, page });
  const admins = useAdministrators();
  const who = (id: string | null) => (id ? (admins.data?.get(id) ?? 'Administrateur supprimé') : 'Système');

  return (
    <>
      <PageHeader
        title="Journal d’audit"
        description="Toutes les modifications faites depuis le back-office, enregistrées par la base de données. Le journal ne peut être ni modifié ni effacé."
        actions={
          <Select
            placeholder="Tous les éléments"
            clearable
            data={Object.entries(ENTITIES).map(([value, label]) => ({ value, label }))}
            value={entity}
            onChange={(value) => {
              setEntity(value);
              setPage(1);
            }}
          />
        }
      />
      <Card withBorder radius="lg" p="md">
        {audit.isPending ? (
          <Loading />
        ) : (
          <Table.ScrollContainer minWidth={720}>
            <Table highlightOnHover verticalSpacing="xs">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>Date</Table.Th>
                  <Table.Th>Par</Table.Th>
                  <Table.Th>Action</Table.Th>
                  <Table.Th>Élément</Table.Th>
                  <Table.Th>Champs modifiés</Table.Th>
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {audit.data?.rows.map((entry) => {
                  const fields = changedFields(entry).map((f) => f.field);
                  return (
                    <Table.Tr key={entry.id} style={{ cursor: 'pointer' }} onClick={() => setOpen(entry)}>
                      <Table.Td>{formatDateTime(entry.created_at)}</Table.Td>
                      <Table.Td>{who(entry.actor_id)}</Table.Td>
                      <Table.Td>
                        <Badge color={ACTIONS[entry.action].color} variant="light">
                          {ACTIONS[entry.action].label}
                        </Badge>
                      </Table.Td>
                      <Table.Td>
                        <Text size="sm">{ENTITIES[entry.entity] ?? entry.entity}</Text>
                        <Text size="xs" c="dimmed">
                          {String(entry.after?.slug ?? entry.before?.slug ?? entry.after?.key ?? entry.entity_id)}
                        </Text>
                      </Table.Td>
                      <Table.Td>
                        <Text size="xs" lineClamp={1} maw={280}>
                          {entry.action === 'update' ? fields.join(', ') : '—'}
                        </Text>
                      </Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        )}
        <Group justify="space-between" mt="md">
          <Text size="sm" c="dimmed">
            {formatNumber(audit.data?.total ?? 0)} entrée(s)
          </Text>
          <Pagination total={Math.ceil((audit.data?.total ?? 0) / AUDIT_PAGE_SIZE)} value={page} onChange={setPage} />
        </Group>
      </Card>
      <Drawer opened={open !== null} onClose={() => setOpen(null)} position="right" size="lg" title="Détail de la modification">
        {open && (
          <Stack>
            <Text size="sm">
              {ACTIONS[open.action].label} · {ENTITIES[open.entity] ?? open.entity} · {formatDateTime(open.created_at)} ·{' '}
              {who(open.actor_id)}
            </Text>
            <Table withTableBorder withColumnBorders verticalSpacing="xs" layout="fixed">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th w={140}>Champ</Table.Th>
                  <Table.Th>Avant</Table.Th>
                  <Table.Th>Après</Table.Th>
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {changedFields(open).map((f) => (
                  <Table.Tr key={f.field}>
                    <Table.Td>
                      <Text size="xs" fw={600}>
                        {f.field}
                      </Text>
                    </Table.Td>
                    <Table.Td>
                      <Code block fz={11} style={{ whiteSpace: 'pre-wrap', wordBreak: 'break-word' }}>
                        {show(f.before)}
                      </Code>
                    </Table.Td>
                    <Table.Td>
                      <Code block fz={11} style={{ whiteSpace: 'pre-wrap', wordBreak: 'break-word' }}>
                        {show(f.after)}
                      </Code>
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Stack>
        )}
      </Drawer>
    </>
  );
}
