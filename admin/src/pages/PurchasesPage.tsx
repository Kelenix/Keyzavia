import { Alert, Badge, Card, Group, Pagination, Select, Table, Tabs, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { IconLock, IconSearch } from '@tabler/icons-react';
import { useState, type ReactNode } from 'react';
import { SALES_PAGE_SIZE, usePurchases, useSubscriptions, type Entitlement, type Purchase, type SalesParams } from '../api/commerce';
import { Loading, PageHeader } from '../components/common';
import { formatDate, formatDateTime, formatMoney, formatNumber, fr } from '../lib/format';

const PURCHASE_STATES: Record<Purchase['state'], { label: string; color: string }> = {
  pending: { label: 'En attente', color: 'sunshine' },
  purchased: { label: 'Payé', color: 'mint' },
  cancelled: { label: 'Annulé', color: 'gray' },
  refunded: { label: 'Remboursé', color: 'coral' },
  revoked: { label: 'Révoqué', color: 'red' },
};

const SUBSCRIPTION_STATES: Record<string, { label: string; color: string }> = {
  pending: { label: 'En attente', color: 'sunshine' },
  active: { label: 'Actif', color: 'mint' },
  grace_period: { label: 'Délai de grâce', color: 'sunshine' },
  on_hold: { label: 'Suspendu (paiement)', color: 'coral' },
  paused: { label: 'En pause', color: 'gray' },
  canceled: { label: 'Résilié (jusqu’à échéance)', color: 'grape' },
  expired: { label: 'Expiré', color: 'dark' },
  revoked: { label: 'Révoqué', color: 'red' },
};

const SCOPES: Record<Entitlement['scope'], string> = { plus: 'Keyzavia Plus', remove_ads: 'Sans publicité', content: 'Contenu' };

const ENVIRONMENTS: Record<string, { label: string; color: string }> = {
  production: { label: 'Réel', color: 'electric' },
  test: { label: 'Test Google Play', color: 'sunshine' },
  mock: { label: 'Simulé', color: 'gray' },
};

function StateBadge({ states, state }: { states: Record<string, { label: string; color: string }>; state: string }) {
  const s = states[state] ?? { label: state, color: 'gray' };
  return (
    <Badge color={s.color} variant="light" c={s.color === 'sunshine' ? 'dark' : undefined}>
      {s.label}
    </Badge>
  );
}

function Rights({ entitlements }: { entitlements: Entitlement[] }) {
  if (!entitlements.length) return <Text size="xs" c="dimmed">—</Text>;
  return (
    <Group gap={4}>
      {entitlements.map((e, i) => (
        <Badge key={i} variant="outline" color={e.revoked_at ? 'red' : 'gray'} td={e.revoked_at ? 'line-through' : undefined}>
          {SCOPES[e.scope]}
          {e.ends_at ? ` → ${formatDate(e.ends_at)}` : ''}
        </Badge>
      ))}
    </Group>
  );
}

function Filters({ params, setParams, states }: { params: SalesParams; setParams: (p: SalesParams) => void; states: Record<string, { label: string }> }) {
  return (
    <Group mb="md" grow preventGrowOverflow={false}>
      <TextInput
        placeholder="Numéro de commande Google Play (GPA.…)"
        leftSection={<IconSearch size={16} />}
        value={params.search}
        onChange={(e) => setParams({ ...params, search: e.currentTarget.value, page: 1 })}
      />
      <Select
        placeholder="Tous les états"
        clearable
        data={Object.entries(states).map(([value, s]) => ({ value, label: s.label }))}
        value={params.state}
        onChange={(state) => setParams({ ...params, state, page: 1 })}
      />
    </Group>
  );
}

function Pager({ total, params, setParams }: { total: number; params: SalesParams; setParams: (p: SalesParams) => void }) {
  return (
    <Group justify="space-between" mt="md">
      <Text size="sm" c="dimmed">
        {formatNumber(total)} résultat(s)
      </Text>
      <Pagination total={Math.ceil(total / SALES_PAGE_SIZE)} value={params.page} onChange={(page) => setParams({ ...params, page })} />
    </Group>
  );
}

function SalesTable({ head, children, empty }: { head: string[]; children: ReactNode; empty: boolean }) {
  return (
    <Table.ScrollContainer minWidth={900}>
      <Table verticalSpacing="xs" striped>
        <Table.Thead>
          <Table.Tr>
            {head.map((h) => (
              <Table.Th key={h}>{h}</Table.Th>
            ))}
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>{children}</Table.Tbody>
      </Table>
      {empty && (
        <Text c="dimmed" ta="center" py="lg">
          Aucun résultat.
        </Text>
      )}
    </Table.ScrollContainer>
  );
}

const INITIAL: SalesParams = { search: '', state: null, page: 1 };

function PurchasesTab() {
  const [params, setParams] = useState(INITIAL);
  const [search] = useDebouncedValue(params.search, 300);
  const list = usePurchases({ ...params, search });
  return (
    <>
      <Filters params={params} setParams={setParams} states={PURCHASE_STATES} />
      {list.isPending ? (
        <Loading />
      ) : (
        <SalesTable head={['Date', 'Produit', 'Commande', 'Montant', 'État', 'Droits', 'Source']} empty={!list.data?.rows.length}>
          {list.data?.rows.map((p) => (
            <Table.Tr key={p.id}>
              <Table.Td>{formatDateTime(p.purchased_at)}</Table.Td>
              <Table.Td>
                <Text size="sm">{fr(p.product?.name)}</Text>
                <Text size="xs" c="dimmed">
                  {p.product?.store_product_id}
                </Text>
              </Table.Td>
              <Table.Td>
                <Text size="xs" ff="monospace">
                  {p.order_id ?? '—'}
                </Text>
              </Table.Td>
              <Table.Td>{formatMoney(p.price_micros, p.currency)}</Table.Td>
              <Table.Td>
                <StateBadge states={PURCHASE_STATES} state={p.state} />
                {p.state === 'purchased' && !p.acknowledged && (
                  <Text size="xs" c="coral">
                    Non confirmé à Google Play
                  </Text>
                )}
              </Table.Td>
              <Table.Td>
                <Rights entitlements={p.entitlements} />
              </Table.Td>
              <Table.Td>
                <StateBadge states={ENVIRONMENTS} state={p.environment} />
              </Table.Td>
            </Table.Tr>
          ))}
        </SalesTable>
      )}
      <Pager total={list.data?.total ?? 0} params={params} setParams={setParams} />
    </>
  );
}

function SubscriptionsTab() {
  const [params, setParams] = useState(INITIAL);
  const [search] = useDebouncedValue(params.search, 300);
  const list = useSubscriptions({ ...params, search });
  return (
    <>
      <Filters params={params} setParams={setParams} states={SUBSCRIPTION_STATES} />
      {list.isPending ? (
        <Loading />
      ) : (
        <SalesTable head={['Début', 'Offre', 'Dernière commande', 'État', 'Échéance', 'Droits', 'Source']} empty={!list.data?.rows.length}>
          {list.data?.rows.map((s) => (
            <Table.Tr key={s.id}>
              <Table.Td>{formatDateTime(s.started_at)}</Table.Td>
              <Table.Td>
                <Text size="sm">{fr(s.product?.name)}</Text>
                <Text size="xs" c="dimmed">
                  {s.product?.store_product_id}
                </Text>
              </Table.Td>
              <Table.Td>
                <Text size="xs" ff="monospace">
                  {s.latest_order_id ?? '—'}
                </Text>
              </Table.Td>
              <Table.Td>
                <StateBadge states={SUBSCRIPTION_STATES} state={s.state} />
              </Table.Td>
              <Table.Td>
                {formatDateTime(s.expires_at)}
                <Text size="xs" c="dimmed">
                  {s.auto_renewing ? 'Renouvellement automatique' : 'Sans renouvellement'}
                </Text>
              </Table.Td>
              <Table.Td>
                <Rights entitlements={s.entitlements} />
              </Table.Td>
              <Table.Td>
                <StateBadge states={ENVIRONMENTS} state={s.environment} />
              </Table.Td>
            </Table.Tr>
          ))}
        </SalesTable>
      )}
      <Pager total={list.data?.total ?? 0} params={params} setParams={setParams} />
    </>
  );
}

/** Sales (§15.5), read only. */
export function PurchasesPage() {
  return (
    <>
      <PageHeader title="Achats et abonnements" description="Transactions vérifiées par le serveur auprès de Google Play." />
      <Alert color="electric" icon={<IconLock size={18} />} mb="md">
        Lecture seule : le statut d’un paiement vient uniquement de Google Play. Personne ne peut le modifier depuis le
        back-office ; les remboursements se font dans la Google Play Console.
      </Alert>
      <Card withBorder radius="lg" p="md">
        <Tabs defaultValue="purchases">
          <Tabs.List mb="md">
            <Tabs.Tab value="purchases">Achats</Tabs.Tab>
            <Tabs.Tab value="subscriptions">Abonnements</Tabs.Tab>
          </Tabs.List>
          <Tabs.Panel value="purchases">
            <PurchasesTab />
          </Tabs.Panel>
          <Tabs.Panel value="subscriptions">
            <SubscriptionsTab />
          </Tabs.Panel>
        </Tabs>
      </Card>
    </>
  );
}
