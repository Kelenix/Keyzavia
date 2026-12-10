import { Badge, Center, Group, Image, Loader, SimpleGrid, Stack, Text, TextInput, Textarea, Title, Tooltip } from '@mantine/core';
import type { UseFormReturnType } from '@mantine/form';
import { IconPhotoOff } from '@tabler/icons-react';
import type { ReactNode } from 'react';
import { ACCESS_LABELS, formatDateTime, STATUS_COLORS, STATUS_LABELS } from '../lib/format';
import type { Access, Status } from '../lib/types';

export function PageHeader({ title, description, actions }: { title: ReactNode; description?: string; actions?: ReactNode }) {
  return (
    <Group justify="space-between" align="flex-start" mb="lg" wrap="wrap">
      <div>
        <Title order={1} size="h2">
          {title}
        </Title>
        {description && (
          <Text c="dimmed" size="sm" mt={4} maw={720}>
            {description}
          </Text>
        )}
      </div>
      {actions && <Group gap="sm">{actions}</Group>}
    </Group>
  );
}

export function StatusBadge({ status, publishedAt }: { status: Status; publishedAt?: string | null }) {
  const badge = (
    <Badge color={STATUS_COLORS[status]} variant="light">
      {STATUS_LABELS[status]}
    </Badge>
  );
  return status === 'scheduled' && publishedAt ? <Tooltip label={`Le ${formatDateTime(publishedAt)}`}>{badge}</Tooltip> : badge;
}

export function AccessBadge({ access }: { access: Access }) {
  const color = access === 'free' ? 'gray' : access === 'premium' ? 'sunshine' : 'coral';
  return (
    <Badge color={color} variant={access === 'free' ? 'outline' : 'filled'} c={access === 'premium' ? 'dark' : undefined}>
      {access === 'premium' ? 'Premium' : ACCESS_LABELS[access]}
    </Badge>
  );
}

/** A catalog picture, or a placeholder when there is none yet. */
export function Thumb({ src, height = 60, width }: { src?: string | null; height?: number; width?: number }) {
  return src ? (
    <Image src={src} h={height} w={width ?? 'auto'} fit="contain" radius="sm" />
  ) : (
    <Center h={height} w={width ?? height * 1.6} bg="gray.1" style={{ borderRadius: 6 }}>
      <IconPhotoOff size={18} color="var(--mantine-color-gray-5)" />
    </Center>
  );
}

export function Loading() {
  return (
    <Center py="xl">
      <Loader />
    </Center>
  );
}

const LANGUAGES = [
  { key: 'fr', label: 'Français' },
  { key: 'en', label: 'Anglais' },
  { key: 'it', label: 'Italien' },
] as const;

/** One field per language of the app. English is required by the database. */
export function I18nFields<T>({
  form,
  path,
  label,
  required = false,
  multiline = false,
  maxLength,
}: {
  form: UseFormReturnType<T>;
  path: string;
  label: string;
  required?: boolean;
  multiline?: boolean;
  maxLength: number;
}) {
  const Field = multiline ? Textarea : TextInput;
  return (
    <Stack gap={4}>
      <Text size="sm" fw={500}>
        {label}
      </Text>
      <SimpleGrid cols={{ base: 1, md: 3 }} spacing="xs">
        {LANGUAGES.map(({ key, label: language }) => (
          <Field
            key={key}
            placeholder={language}
            aria-label={`${label} (${language})`}
            maxLength={maxLength}
            withAsterisk={required && key === 'en'}
            autosize={multiline || undefined}
            minRows={multiline ? 2 : undefined}
            {...form.getInputProps(`${path}.${key}`)}
          />
        ))}
      </SimpleGrid>
    </Stack>
  );
}

/** Validation rule of the English text (`name.en`…): required, the other languages are optional. */
export const requiredEnglish = (value: string | undefined) =>
  value?.trim() ? null : 'Obligatoire en anglais (langue par défaut de l’application).';

/** Drops empty translations: the database only accepts non-empty strings. */
export function cleanI18n<T extends { fr?: string; en: string; it?: string }>(value: T): T {
  return Object.fromEntries(Object.entries(value).filter(([, v]) => typeof v === 'string' && v.trim())
    .map(([k, v]) => [k, (v as string).trim()])) as T;
}
