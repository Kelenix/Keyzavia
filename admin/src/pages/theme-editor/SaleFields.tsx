import { Alert, Button, Card, Group, Modal, NumberInput, SegmentedControl, Select, Stack, Switch, Text, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { useDisclosure } from '@mantine/hooks';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { createProduct, PRODUCT_ID_PATTERN } from '../../api/catalog';
import { cleanI18n, I18nFields } from '../../components/common';
import { showDone } from '../../lib/errors';
import { formatMoney, fr } from '../../lib/format';
import type { Product } from '../../lib/types';
import { texts, type ThemeFormApi } from './form';

interface Props {
  form: ThemeFormApi;
  /** Products this theme can be sold as alone. */
  products: Product[];
  /** Packs (products of several themes) that include this theme. */
  packs: Product[];
}

const productLabel = (p: Product) =>
  `${fr(p.name)} — ${p.store_product_id}${p.reference_price_micros ? ` (${formatMoney(p.reference_price_micros, p.reference_currency)})` : ''}`;

/** Access to the theme (§12): free, Keyzavia Plus, or bought alone through Google Play. */
export function SaleFields({ form, products, packs }: Props) {
  const [creating, { open, close }] = useDisclosure();
  const { access_type: access } = form.values;
  return (
    <Card withBorder radius="md" p="md">
      <Stack>
        <SegmentedControl
          data={[
            { value: 'free', label: 'Gratuit' },
            { value: 'premium', label: 'Premium (Keyzavia Plus)' },
            { value: 'purchase', label: 'Achat seul' },
          ]}
          {...form.getInputProps('access_type')}
        />
        {access === 'premium' && (
          <Switch
            label="Peut aussi être débloqué en regardant une publicité récompensée"
            {...form.getInputProps('reward_eligible', { type: 'checkbox' })}
          />
        )}
        {access !== 'free' && (
          <>
            <Group align="flex-end" gap="sm">
              <Select
                label="Produit Google Play"
                description={
                  access === 'purchase'
                    ? 'Obligatoire : le produit que l’application propose à l’achat.'
                    : 'Facultatif : le thème est aussi vendu à l’unité.'
                }
                placeholder="Aucun"
                clearable
                searchable
                data={products.map((p) => ({ value: p.id, label: productLabel(p) }))}
                style={{ flex: 1 }}
                {...form.getInputProps('productId')}
              />
              <Button variant="light" onClick={open}>
                Créer un produit
              </Button>
            </Group>
            <Text size="xs" c="dimmed">
              Le prix réel vient de Google Play (selon le pays). Le back-office ne modifie jamais un paiement.
            </Text>
          </>
        )}
        {packs.length > 0 && (
          <Text size="sm">
            Inclus aussi dans : {packs.map((p) => fr(p.name)).join(', ')}.
          </Text>
        )}
      </Stack>
      <Modal opened={creating} onClose={close} title="Nouveau produit Google Play" size="lg">
        {creating && (
          <CreateProductForm
            slug={form.values.slug}
            name={form.values.name}
            onCreated={(id) => {
              form.setFieldValue('productId', id);
              close();
            }}
          />
        )}
      </Modal>
    </Card>
  );
}

function CreateProductForm({ slug, name, onCreated }: { slug: string; name: ThemeFormApi['values']['name']; onCreated: (id: string) => void }) {
  const queries = useQueryClient();
  const form = useForm({
    initialValues: {
      storeProductId: slug ? `kz_theme_${slug.replace(/-/g, '_')}` : '',
      name: texts(cleanI18n({ ...name })),
      price: 1.99 as number | string,
    },
    validate: {
      storeProductId: (v) => (PRODUCT_ID_PATTERN.test(v) ? null : 'Minuscules, chiffres, points et _ ; commence par une lettre.'),
      name: { en: (v) => (v.trim() ? null : 'Obligatoire en anglais.') },
    },
  });
  const create = useMutation({
    mutationFn: (values: typeof form.values) =>
      createProduct({
        storeProductId: values.storeProductId,
        name: cleanI18n(values.name),
        priceMicros: typeof values.price === 'number' ? Math.round(values.price * 1e6) : null,
      }),
    onSuccess: async (id) => {
      showDone('Produit ajouté.');
      await queries.invalidateQueries({ queryKey: ['products'] });
      onCreated(id);
    },
  });
  return (
    <form onSubmit={form.onSubmit((values) => create.mutate(values))}>
      <Stack>
        <Alert color="sunshine" c="dark">
          Créez aussi ce produit, avec le même identifiant, dans la Google Play Console (Produits intégrés à
          l’application). Sans lui, l’achat échoue dans l’application.
        </Alert>
        <TextInput label="Identifiant du produit" {...form.getInputProps('storeProductId')} />
        <I18nFields form={form} path="name" label="Nom affiché" required maxLength={60} />
        <NumberInput
          label="Prix de référence (USD)"
          description="Indicatif, pour les statistiques ; le prix facturé est celui de Google Play."
          min={0}
          decimalScale={2}
          fixedDecimalScale
          {...form.getInputProps('price')}
        />
        <Group justify="flex-end">
          <Button type="submit" loading={create.isPending}>
            Créer le produit
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
