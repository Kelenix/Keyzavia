import { Badge, Button, Card, Group, Modal, NumberInput, Stack, Switch, Table, Text, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { IconPlus } from '@tabler/icons-react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { saveCategory, useCategories, type CategoryWithCount } from '../api/catalog';
import { cleanI18n, I18nFields, Loading, PageHeader } from '../components/common';
import { showDone } from '../lib/errors';
import { fr, SLUG_PATTERN, slugify } from '../lib/format';
import { texts } from './theme-editor/form';

/** Theme categories (§15.3). A category is turned off rather than deleted: themes point to it. */
export function CategoriesPage() {
  const categories = useCategories();
  const [editing, setEditing] = useState<CategoryWithCount | 'new' | null>(null);
  const queries = useQueryClient();
  const toggle = useMutation({
    mutationFn: (c: CategoryWithCount) => {
      const { id, themes: _themes, ...row } = c;
      return saveCategory(id, { ...row, is_active: !c.is_active });
    },
    onSuccess: () => queries.invalidateQueries({ queryKey: ['categories'] }),
  });

  return (
    <>
      <PageHeader
        title="Catégories"
        description="Rubriques du catalogue de thèmes. Une catégorie inactive disparaît de l’application sans toucher à ses thèmes."
        actions={
          <Button leftSection={<IconPlus size={16} />} onClick={() => setEditing('new')}>
            Nouvelle catégorie
          </Button>
        }
      />
      <Card withBorder radius="lg" p="md">
        {categories.isPending ? (
          <Loading />
        ) : (
          <Table.ScrollContainer minWidth={640}>
            <Table highlightOnHover verticalSpacing="sm">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>Nom</Table.Th>
                  <Table.Th>Identifiant</Table.Th>
                  <Table.Th ta="right">Ordre</Table.Th>
                  <Table.Th ta="right">Thèmes</Table.Th>
                  <Table.Th>Active</Table.Th>
                  <Table.Th />
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {categories.data?.map((c) => (
                  <Table.Tr key={c.id}>
                    <Table.Td fw={600}>{fr(c.name)}</Table.Td>
                    <Table.Td>
                      <Text size="sm" c="dimmed">
                        {c.slug}
                      </Text>
                    </Table.Td>
                    <Table.Td ta="right">{c.position}</Table.Td>
                    <Table.Td ta="right">
                      <Badge variant="light" color="gray">
                        {c.themes[0]?.count ?? 0}
                      </Badge>
                    </Table.Td>
                    <Table.Td>
                      <Switch
                        checked={c.is_active}
                        onChange={() => toggle.mutate(c)}
                        aria-label={`Activer ${fr(c.name)}`}
                        disabled={toggle.isPending}
                      />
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
      </Card>
      <Modal
        opened={editing !== null}
        onClose={() => setEditing(null)}
        title={editing === 'new' ? 'Nouvelle catégorie' : 'Modifier la catégorie'}
        size="lg"
      >
        {editing !== null && <CategoryForm category={editing === 'new' ? null : editing} onDone={() => setEditing(null)} />}
      </Modal>
    </>
  );
}

function CategoryForm({ category, onDone }: { category: CategoryWithCount | null; onDone: () => void }) {
  const queries = useQueryClient();
  const form = useForm({
    initialValues: {
      slug: category?.slug ?? '',
      name: texts(category?.name),
      description: texts(category?.description),
      icon: category?.icon ?? '',
      position: category?.position ?? 0,
      is_active: category?.is_active ?? true,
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
      icon: (v) => (!v || /^[a-z0-9_]{1,40}$/.test(v) ? null : 'Minuscules, chiffres et _ (ex. palette).'),
    },
    onValuesChange: (values, previous) => {
      if (!category && values.name.en !== previous.name.en && previous.slug === slugify(previous.name.en)) {
        form.setFieldValue('slug', slugify(values.name.en));
      }
    },
  });
  const save = useMutation({
    mutationFn: (values: typeof form.values) => {
      const description = cleanI18n(values.description);
      return saveCategory(category?.id ?? null, {
        slug: values.slug,
        name: cleanI18n(values.name),
        description: description.en ? description : null,
        icon: values.icon || null,
        position: values.position,
        is_active: values.is_active,
      });
    },
    onSuccess: () => {
      showDone('Catégorie enregistrée.');
      void queries.invalidateQueries({ queryKey: ['categories'] });
      onDone();
    },
  });
  return (
    <form onSubmit={form.onSubmit((values) => save.mutate(values))}>
      <Stack>
        <I18nFields form={form} path="name" label="Nom" required maxLength={60} />
        <I18nFields form={form} path="description" label="Description (facultative, anglais requis si remplie)" multiline maxLength={500} />
        <Group grow align="flex-start">
          <TextInput label="Identifiant" {...form.getInputProps('slug')} />
          <TextInput label="Icône" description="Nom d’icône Material (facultatif)" {...form.getInputProps('icon')} />
          <NumberInput label="Ordre" min={0} {...form.getInputProps('position')} />
        </Group>
        <Switch label="Visible dans l’application" {...form.getInputProps('is_active', { type: 'checkbox' })} />
        <Group justify="flex-end">
          <Button type="submit" loading={save.isPending}>
            Enregistrer
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
