import { BarChart, LineChart } from '@mantine/charts';
import { Card, Grid, SegmentedControl, SimpleGrid, Text, Title, Tooltip } from '@mantine/core';
import dayjs from 'dayjs';
import { useState } from 'react';
import { useDashboard } from '../api/operations';
import { Loading, PageHeader } from '../components/common';
import { formatNumber, formatPercent, fr } from '../lib/format';

const RETENTION = [
  ['d1', 1],
  ['d7', 7],
  ['d30', 30],
] as const;

const PERIODS = [
  { value: '7', label: '7 jours' },
  { value: '30', label: '30 jours' },
  { value: '90', label: '90 jours' },
  { value: '365', label: '1 an' },
];

function Kpi({ label, value, help }: { label: string; value: string; help: string }) {
  return (
    <Tooltip label={help} multiline w={260} withArrow>
      <Card withBorder radius="lg" p="md">
        <Text size="xs" c="dimmed" tt="uppercase" fw={600}>
          {label}
        </Text>
        <Text fw={800} size="1.6rem" ff="heading" mt={4}>
          {value}
        </Text>
      </Card>
    </Tooltip>
  );
}

/** Activity of the app (§15.2). Days are UTC days; no typed text is ever counted (H15). */
export function DashboardPage() {
  const [days, setDays] = useState('30');
  const dashboard = useDashboard(Number(days));
  const d = dashboard.data;
  const period = PERIODS.find((p) => p.value === days)!.label;
  const consented = d
    ? `, par les ${formatNumber(d.statisticsInstallations)} appareils d’adultes ayant accepté les statistiques`
    : '';

  return (
    <>
      <PageHeader
        title="Tableau de bord"
        description="Activité de l’application, sans aucune donnée de saisie : seuls les événements anonymes de l’app sont comptés."
        actions={<SegmentedControl data={PERIODS} value={days} onChange={setDays} />}
      />
      {!d ? (
        <Loading />
      ) : (
        <>
          <SimpleGrid cols={{ base: 2, sm: 3, lg: 6 }} mb="lg">
            <Kpi label="Installations" value={formatNumber(d.installations)} help={`Appareils vus pour la première fois sur ${period}.`} />
            <Kpi label="Actifs aujourd’hui" value={formatNumber(d.activeToday)} help="Utilisateurs vus ces dernières 24 heures." />
            <Kpi label="Actifs sur 30 jours" value={formatNumber(d.activeMonth)} help="Utilisateurs vus ces 30 derniers jours." />
            <Kpi label="Claviers activés" value={formatNumber(d.keyboardsEnabled)} help={`Appareils où le clavier a été activé sur ${period}.`} />
            <Kpi label="Thèmes en ligne" value={formatNumber(d.liveThemes)} help="Thèmes publiés visibles dans le catalogue." />
            <Kpi label="Thèmes consultés" value={formatNumber(d.themesViewed)} help={`Pages de thème ouvertes sur ${period}${consented}.`} />
            <Kpi label="Téléchargements" value={formatNumber(d.downloads)} help={`Thèmes téléchargés sur ${period}.`} />
            <Kpi label="Thèmes appliqués" value={formatNumber(d.themesApplied)} help={`Thèmes appliqués au clavier sur ${period}${consented}.`} />
            <Kpi label="Achats" value={formatNumber(d.purchases)} help={`Achats confirmés par Google Play sur ${period}.`} />
            <Kpi label="Abonnements actifs" value={formatNumber(d.activeSubscriptions)} help="Abonnements Keyzavia Plus en cours (y compris en délai de grâce ou résiliés non échus)." />
            <Kpi label="Acheteurs" value={formatNumber(d.buyers)} help={`Utilisateurs ayant acheté ou souscrit sur ${period}.`} />
            <Kpi
              label="Conversion"
              value={formatPercent(d.conversionRate)}
              help={`Acheteurs ÷ utilisateurs actifs sur ${period} (${formatNumber(d.activeInPeriod)} actifs).`}
            />
          </SimpleGrid>
          <Title order={3} size="h5" mb="sm">
            Adoption et fidélité
          </Title>
          <SimpleGrid cols={{ base: 2, sm: 3, lg: 5 }} mb="lg">
            <Kpi
              label="Taux d’activation"
              value={formatPercent(d.activationRate)}
              help={`Installations de la période dont le clavier a été activé ÷ installations (${period}).`}
            />
            {RETENTION.map(([key, n]) => (
              <Kpi
                key={key}
                label={`Rétention J${n}`}
                value={formatPercent(d.retention[key].rate)}
                help={`Parmi les ${formatNumber(d.retention[key].cohort)} appareils installés sur ${period}, il y a au moins ${n} jour${n > 1 ? 's' : ''}, part revus au moins ${n} jour${n > 1 ? 's' : ''} après leur premier jour.`}
              />
            ))}
            <Kpi
              label="Désabonnement"
              value={formatPercent(d.churnRate)}
              help={`Abonnements terminés (expirés ou révoqués) sur ${period} ÷ abonnements ayant donné accès pendant la période.`}
            />
          </SimpleGrid>
          <Grid gap="lg">
            <Grid.Col span={{ base: 12, lg: 7 }}>
              <Card withBorder radius="lg" p="md">
                <Title order={3} size="h5" mb="md">
                  Activité par jour
                </Title>
                <LineChart
                  h={280}
                  data={d.daily.map((row) => ({ ...row, day: dayjs(row.day).format('DD/MM') }))}
                  dataKey="day"
                  series={[
                    { name: 'installations', label: 'Installations', color: 'electric.6' },
                    { name: 'downloads', label: 'Téléchargements', color: 'mint.6' },
                    { name: 'purchases', label: 'Achats', color: 'coral.6' },
                  ]}
                  curveType="monotone"
                  withDots={false}
                  withLegend
                  gridAxis="y"
                />
              </Card>
            </Grid.Col>
            <Grid.Col span={{ base: 12, lg: 5 }}>
              <Card withBorder radius="lg" p="md">
                <Title order={3} size="h5" mb="md">
                  Thèmes les plus téléchargés
                </Title>
                {d.popularThemes.length ? (
                  <BarChart
                    h={280}
                    orientation="vertical"
                    data={d.popularThemes.map((t) => ({ name: fr(t.name), downloads: t.downloads }))}
                    dataKey="name"
                    series={[{ name: 'downloads', label: 'Téléchargements', color: 'electric.6' }]}
                    yAxisProps={{ width: 120 }}
                    gridAxis="x"
                  />
                ) : (
                  <Text c="dimmed" size="sm">
                    Aucun téléchargement sur la période.
                  </Text>
                )}
              </Card>
            </Grid.Col>
          </Grid>
        </>
      )}
    </>
  );
}
