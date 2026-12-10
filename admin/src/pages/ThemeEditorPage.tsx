import { Alert, Anchor, Button, Card, Grid, Group, Image, Select, Stack, Tabs, TagsInput, Text, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { useDebouncedValue } from '@mantine/hooks';
import { IconArrowLeft, IconDeviceFloppy } from '@tabler/icons-react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useEffect, useMemo, useRef, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { isOwnProduct, useCategories, useContentProducts, useFonts, useSounds } from '../api/catalog';
import { NEW_BACKGROUND, pictureVersion, prepareBackground, saveTheme, useTheme, useThemeBackground } from '../api/themes';
import { I18nFields, Loading, PageHeader, StatusBadge } from '../components/common';
import { PublicationActions } from '../components/PublicationActions';
import { errorMessage, showDone, showError } from '../lib/errors';
import { formatBytes, fr, slugify } from '../lib/format';
import { svgUrl, themeSvg } from '../lib/render';
import { cleanConfig, sameJson, toFormConfig } from '../lib/themeConfig';
import { AppearanceFields } from './theme-editor/AppearanceFields';
import { formValues, toInput, validateTheme, type ThemeForm } from './theme-editor/form';
import { SaleFields } from './theme-editor/SaleFields';
import { ThemeStatsCard } from './theme-editor/ThemeStatsCard';

/** Creation and edition of a theme (§15.3), with a preview drawn like in the app. */
export function ThemeEditorPage() {
  const { id = 'new' } = useParams();
  const isNew = id === 'new';
  const navigate = useNavigate();
  const queries = useQueryClient();
  const theme = useTheme(isNew ? null : id);
  const existing = theme.data ?? null;
  const categories = useCategories();
  const fonts = useFonts();
  const sounds = useSounds();
  const products = useContentProducts();
  const storedBackground = useThemeBackground(theme.data);
  const [newBackground, setNewBackground] = useState<Blob | null>(null);
  const [backgroundBusy, setBackgroundBusy] = useState(false);
  const created = useRef<string | null>(null);

  const ownProducts = useMemo(
    () => (products.data ?? []).filter((p) => isOwnProduct(p, existing?.id ?? null)),
    [products.data, existing?.id],
  );
  const packs = useMemo(
    () => (products.data ?? []).filter((p) => p.product_items.length > 1 && p.product_items.some((i) => i.theme_id === existing?.id)),
    [products.data, existing?.id],
  );

  const form = useForm<ThemeForm>({
    initialValues: formValues(null, []),
    // A new theme takes its identifier from its English name, until the identifier is edited.
    onValuesChange: (values, previous) => {
      if (isNew && values.name.en !== previous.name.en && previous.slug === slugify(previous.name.en)) {
        form.setFieldValue('slug', slugify(values.name.en));
      }
    },
  });

  // The form follows the saved theme (first load, then after each save).
  const loaded = useRef<string | null>(null);
  useEffect(() => {
    if (!existing || !products.data) return;
    const key = `${existing.id}:${existing.updated_at}`;
    if (loaded.current === key) return;
    loaded.current = key;
    const values = formValues(existing, ownProducts.map((p) => p.id));
    form.setValues(values);
    form.resetDirty(values);
    form.clearErrors();
    setNewBackground(null);
  }, [existing, products.data, ownProducts]);

  const background = newBackground ?? storedBackground.data ?? null;
  const waitingBackground = form.values.config.background.type === 'image' && !newBackground && storedBackground.isFetching;

  // Live preview, drawn by the renderer that makes the catalog pictures.
  const [config] = useDebouncedValue(form.values.config, 250);
  const [preview, setPreview] = useState<string | null>(null);
  useEffect(() => {
    if (!fonts.data) return;
    let url: string | null = null;
    let cancelled = false;
    themeSvg(cleanConfig(config), fonts.data, background ?? undefined)
      .then((svg) => {
        if (cancelled) return;
        url = svgUrl(svg);
        setPreview(url);
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
      if (url) URL.revokeObjectURL(url);
    };
  }, [config, background, fonts.data]);

  const chooseBackground = async (file: File) => {
    setBackgroundBusy(true);
    try {
      setNewBackground(await prepareBackground(file));
      form.setFieldValue('config.background.image', NEW_BACKGROUND);
      form.clearFieldError('config.background.image');
    } catch (e) {
      showError(e);
    } finally {
      setBackgroundBusy(false);
    }
  };

  const save = useMutation({
    mutationFn: (values: ThemeForm) => {
      const input = toInput(values);
      const lookChanged =
        !existing || newBackground !== null || !sameJson(input.config, cleanConfig(toFormConfig(existing.config)));
      return saveTheme({
        existing,
        input,
        background,
        lookChanged,
        fonts: fonts.data ?? [],
        sounds: sounds.data ?? [],
        ownProducts: ownProducts.map((p) => p.id),
        onCreated: (newId) => {
          created.current = newId;
        },
      });
    },
    onSuccess: async (themeId) => {
      showDone('Thème enregistré.');
      await queries.invalidateQueries();
      if (isNew) navigate(`/themes/${themeId}`, { replace: true });
    },
    onError: (error) => {
      showError(error);
      // The theme exists even if its pictures failed: the next save goes on from it.
      if (isNew && created.current) navigate(`/themes/${created.current}`, { replace: true });
    },
  });

  const submit = form.onSubmit((values) => {
    const errors = validateTheme(values, Boolean(background));
    if (Object.keys(errors).length) {
      form.setErrors(errors);
      showError(new Error('Formulaire incomplet : corrigez les champs signalés en rouge (tous les onglets).'));
      return;
    }
    save.mutate(values);
  });

  if (!isNew && theme.isPending) return <Loading />;
  if (!isNew && !existing) {
    return <Alert color="red">{theme.error ? errorMessage(theme.error) : 'Thème introuvable.'}</Alert>;
  }

  const dirty = form.isDirty() || newBackground !== null;
  const live = existing?.status === 'published' || existing?.status === 'archived';
  const backgroundAsset = existing?.theme_assets.find((a) => a.kind === 'background' && a.version === existing.version);
  const backgroundLabel = newBackground
    ? `Nouvelle image (${formatBytes(newBackground.size)}), enregistrée avec le thème`
    : backgroundAsset
      ? `Image actuelle (${formatBytes(backgroundAsset.size_bytes)})`
      : 'Aucune image';

  return (
    <form id="theme-form" onSubmit={submit} noValidate>
      <Anchor component={Link} to="/themes" size="sm" mb="xs" display="inline-flex" style={{ alignItems: 'center', gap: 4 }}>
        <IconArrowLeft size={14} /> Thèmes
      </Anchor>
      <PageHeader
        title={
          <Group gap="sm">
            {fr(existing?.name) || form.values.name.en || 'Nouveau thème'}
            {existing && <StatusBadge status={existing.status} publishedAt={existing.published_at} />}
          </Group>
        }
        description={existing ? `Version ${existing.version} · identifiant ${existing.slug}` : 'Le thème est créé en brouillon.'}
        actions={
          <>
            {existing && (
              <PublicationActions
                table="themes"
                id={existing.id}
                status={existing.status}
                label={`le thème « ${fr(existing.name)} »`}
                blocked={dirty ? 'Enregistrez d’abord les modifications.' : null}
              />
            )}
            <Button
              type="submit"
              leftSection={<IconDeviceFloppy size={16} />}
              loading={save.isPending}
              disabled={(!dirty && !isNew) || waitingBackground || backgroundBusy}
            >
              Enregistrer
            </Button>
          </>
        }
      />
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, lg: 7 }}>
          <Tabs defaultValue="info" keepMounted={false}>
            <Tabs.List mb="md">
              <Tabs.Tab value="info">Informations</Tabs.Tab>
              <Tabs.Tab value="look">Apparence</Tabs.Tab>
              <Tabs.Tab value="sale">Vente</Tabs.Tab>
              {existing && <Tabs.Tab value="stats">Statistiques</Tabs.Tab>}
            </Tabs.List>
            <Tabs.Panel value="info">
              <Card withBorder radius="md" p="md">
                <Stack>
                  <I18nFields form={form} path="name" label="Nom" required maxLength={60} />
                  <I18nFields form={form} path="description" label="Description" required multiline maxLength={500} />
                  <Group grow align="flex-start">
                    <TextInput
                      label="Identifiant"
                      description="Utilisé dans les adresses des fichiers ; figé après la première publication."
                      disabled={Boolean(existing?.published_at)}
                      {...form.getInputProps('slug')}
                    />
                    <Select
                      label="Catégorie"
                      placeholder="Choisir"
                      searchable
                      data={(categories.data ?? []).map((c) => ({ value: c.id, label: fr(c.name) }))}
                      {...form.getInputProps('category_id')}
                    />
                  </Group>
                  <TagsInput
                    label="Mots-clés"
                    description="Aident la recherche dans l’application (20 au plus). Entrée pour valider."
                    maxTags={20}
                    clearable
                    {...form.getInputProps('tags')}
                  />
                  <TextInput label="Licence" maxLength={200} {...form.getInputProps('license')} />
                </Stack>
              </Card>
            </Tabs.Panel>
            <Tabs.Panel value="look">
              {live && (
                <Alert color="electric" mb="md">
                  Ce thème est déjà sur les téléphones : modifier son apparence crée la version{' '}
                  {pictureVersion(existing)}, que l’application proposera en mise à jour.
                </Alert>
              )}
              <AppearanceFields
                form={form}
                fonts={fonts.data ?? []}
                sounds={sounds.data ?? []}
                onBackground={chooseBackground}
                backgroundLabel={backgroundLabel}
                backgroundBusy={backgroundBusy}
              />
            </Tabs.Panel>
            <Tabs.Panel value="sale">
              <SaleFields form={form} products={ownProducts} packs={packs} />
            </Tabs.Panel>
            {existing && (
              <Tabs.Panel value="stats">
                <ThemeStatsCard id={existing.id} />
              </Tabs.Panel>
            )}
          </Tabs>
        </Grid.Col>
        <Grid.Col span={{ base: 12, lg: 5 }}>
          <Card withBorder radius="md" p="md" pos="sticky" top={76}>
            <Text fw={600} mb="xs">
              Aperçu
            </Text>
            {preview ? (
              <Image src={preview} alt="Aperçu du clavier" radius="md" data-testid="theme-preview" />
            ) : (
              <Loading />
            )}
            <Text size="xs" c="dimmed" mt="xs">
              Dessiné par le même moteur que les images du catalogue, avec la vraie police. Les images sont créées à
              l’enregistrement.
            </Text>
          </Card>
        </Grid.Col>
      </Grid>
    </form>
  );
}
