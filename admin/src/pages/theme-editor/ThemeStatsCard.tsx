import { AreaChart } from '@mantine/charts';
import { Card, SimpleGrid, Text } from '@mantine/core';
import dayjs from 'dayjs';
import { useThemeStats } from '../../api/themes';
import { Loading } from '../../components/common';
import { formatNumber } from '../../lib/format';

/** Use of the theme (§15.3): downloads, applications, favorites and sales. */
export function ThemeStatsCard({ id }: { id: string }) {
  const stats = useThemeStats(id);
  if (!stats.data) return <Loading />;
  const s = stats.data;
  const figures = [
    { label: 'Téléchargements', value: s.downloads },
    { label: 'Sur 30 jours', value: s.recentDownloads },
    { label: 'Appliqué', value: s.applies },
    { label: 'En favori', value: s.favorites },
    { label: 'Achats', value: s.purchases },
  ];
  return (
    <Card withBorder radius="md" p="md">
      <SimpleGrid cols={{ base: 2, sm: 5 }} mb="md">
        {figures.map((f) => (
          <div key={f.label}>
            <Text size="xs" c="dimmed">
              {f.label}
            </Text>
            <Text fw={700} size="xl">
              {formatNumber(f.value)}
            </Text>
          </div>
        ))}
      </SimpleGrid>
      <Text size="sm" fw={500} mb="xs">
        Téléchargements par jour (30 jours)
      </Text>
      <AreaChart
        h={180}
        data={s.daily.map((d) => ({ ...d, day: dayjs(d.day).format('DD/MM') }))}
        dataKey="day"
        series={[{ name: 'downloads', label: 'Téléchargements', color: 'electric.6' }]}
        curveType="monotone"
        withDots={false}
        gridAxis="y"
      />
    </Card>
  );
}
