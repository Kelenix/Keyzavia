import {
  ActionIcon,
  Button,
  Card,
  ColorInput,
  FileButton,
  Group,
  SegmentedControl,
  Select,
  SimpleGrid,
  Slider,
  Stack,
  Switch,
  Text,
  Title,
  type ColorInputProps,
} from '@mantine/core';
import { IconPhoto, IconPlus, IconTrash } from '@tabler/icons-react';
import type { ReactNode } from 'react';
import { fr } from '../../lib/format';
import { KEY_SHAPES, PRESS_EFFECTS } from '../../lib/themeConfig';
import type { Font, Sound } from '../../lib/types';
import type { ThemeFormApi } from './form';

const SWATCHES = ['#2563EB', '#00BFA6', '#FFD166', '#FF6B6B', '#F5F9FF', '#14243B', '#FFFFFF', '#000000'];

function ColorField(props: ColorInputProps & { optional?: boolean }) {
  const { optional, ...rest } = props;
  return (
    <ColorInput
      format="hex"
      swatches={SWATCHES}
      swatchesPerRow={8}
      placeholder={optional ? 'Par défaut' : '#RRGGBB'}
      {...rest}
    />
  );
}

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <Card withBorder radius="md" p="md">
      <Title order={4} size="h5" mb="sm">
        {title}
      </Title>
      <Stack gap="sm">{children}</Stack>
    </Card>
  );
}

function Labeled({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div>
      <Text size="sm" fw={500} mb={6}>
        {label}
      </Text>
      {children}
    </div>
  );
}

interface Props {
  form: ThemeFormApi;
  fonts: Font[];
  sounds: Sound[];
  onBackground: (file: File) => void;
  backgroundLabel: string;
  backgroundBusy: boolean;
}

/** Every setting of the shared theme format the keyboard draws (keyboard-theme.schema.json). */
export function AppearanceFields({ form, fonts, sounds, onBackground, backgroundLabel, backgroundBusy }: Props) {
  const { config } = form.values;
  const gradient = config.background.gradient!;
  const input = (path: string, type?: 'checkbox') => form.getInputProps(`config.${path}`, type ? { type } : undefined);
  const fontChoices = fonts
    .filter((f) => f.status === 'published' || f.slug === config.text.font)
    .map((f) => ({ value: f.slug, label: f.status === 'published' ? f.family : `${f.family} (non publiée)` }));
  if (!fontChoices.some((f) => f.value === 'inter')) fontChoices.unshift({ value: 'inter', label: 'Inter' });

  return (
    <Stack>
      <Section title="Fond">
        <SegmentedControl
          data={[
            { value: 'color', label: 'Couleur' },
            { value: 'gradient', label: 'Dégradé' },
            { value: 'image', label: 'Image' },
          ]}
          {...input('background.type')}
        />
        {config.background.type === 'color' && <ColorField label="Couleur" {...input('background.color')} />}
        {config.background.type === 'gradient' && (
          <>
            <SegmentedControl
              size="xs"
              data={[
                { value: 'linear', label: 'Linéaire' },
                { value: 'radial', label: 'Radial' },
              ]}
              {...input('background.gradient.kind')}
            />
            <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="xs">
              {gradient.colors.map((_, i) => (
                <Group key={i} gap={4} align="flex-end" wrap="nowrap">
                  <ColorField label={`Couleur ${i + 1}`} style={{ flex: 1 }} {...input(`background.gradient.colors.${i}`)} />
                  {gradient.colors.length > 2 && (
                    <ActionIcon
                      variant="subtle"
                      color="red"
                      mb={4}
                      aria-label={`Retirer la couleur ${i + 1}`}
                      onClick={() => form.removeListItem('config.background.gradient.colors', i)}
                    >
                      <IconTrash size={16} />
                    </ActionIcon>
                  )}
                </Group>
              ))}
            </SimpleGrid>
            {gradient.colors.length < 4 && (
              <Button
                variant="subtle"
                size="xs"
                w="fit-content"
                leftSection={<IconPlus size={14} />}
                onClick={() => form.insertListItem('config.background.gradient.colors', '#FFFFFF')}
              >
                Ajouter une couleur
              </Button>
            )}
            {gradient.kind !== 'radial' && (
              <Labeled label="Angle">
                <Slider min={0} max={360} step={5} label={(v) => `${v}°`} {...input('background.gradient.angle')} />
              </Labeled>
            )}
          </>
        )}
        {config.background.type === 'image' && (
          <Stack gap={6}>
            <Group>
              <FileButton onChange={(file) => file && onBackground(file)} accept="image/png,image/jpeg,image/webp">
                {(props) => (
                  <Button variant="light" leftSection={<IconPhoto size={16} />} loading={backgroundBusy} {...props}>
                    Choisir une image…
                  </Button>
                )}
              </FileButton>
              <Text size="sm">{backgroundLabel}</Text>
            </Group>
            <Text size="xs" c="dimmed">
              PNG, JPEG ou WebP, 15 Mo au plus, 480 px de côté au moins. L’image est réduite à 1440 px et ré-encodée en
              JPEG : aucune donnée cachée (lieu, appareil) n’est conservée.
            </Text>
            {form.errors['config.background.image'] && (
              <Text size="xs" c="red">
                {form.errors['config.background.image']}
              </Text>
            )}
          </Stack>
        )}
        <Labeled label="Luminosité du fond">
          <Slider min={-1} max={1} step={0.05} label={(v) => v.toFixed(2)} {...input('background.brightness')} />
        </Labeled>
      </Section>

      <Section title="Touches">
        <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="sm">
          <Select label="Forme" data={KEY_SHAPES} allowDeselect={false} {...input('keys.shape')} />
          <ColorField label="Couleur" {...input('keys.color')} />
          <ColorField label="Couleur à l’appui" optional {...input('keys.pressedColor')} />
          <ColorField label="Couleur de la bordure" optional {...input('keys.border.color')} />
        </SimpleGrid>
        <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="lg">
          <Labeled label="Opacité">
            <Slider min={0} max={1} step={0.05} label={(v) => `${Math.round(v * 100)} %`} {...input('keys.opacity')} />
          </Labeled>
          <Labeled label="Épaisseur de la bordure">
            <Slider min={0} max={4} step={0.5} label={(v) => `${v} dp`} {...input('keys.border.width')} />
          </Labeled>
        </SimpleGrid>
        <Switch label="Ombre sous les touches" {...input('keys.shadow', 'checkbox')} />
      </Section>

      <Section title="Touches spéciales et texte">
        <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="sm">
          <ColorField label="Fond des touches spéciales" optional {...input('specialKeys.color')} />
          <ColorField label="Texte des touches spéciales" optional {...input('specialKeys.textColor')} />
          <ColorField label="Couleur du texte" {...input('text.color')} />
          <Select label="Police" data={fontChoices} allowDeselect={false} searchable {...input('text.font')} />
        </SimpleGrid>
        <Labeled label="Taille du texte">
          <Slider min={0.8} max={1.3} step={0.05} label={(v) => `× ${v.toFixed(2)}`} {...input('text.size')} />
        </Labeled>
      </Section>

      <Section title="Barres d’outils et de suggestions">
        <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="sm">
          <ColorField label="Fond de la barre d’outils" optional {...input('toolbar.background')} />
          <ColorField label="Icônes de la barre d’outils" optional {...input('toolbar.iconColor')} />
          <ColorField label="Texte des suggestions" optional {...input('suggestionBar.textColor')} />
          <ColorField label="Suggestion mise en avant" optional {...input('suggestionBar.highlightColor')} />
        </SimpleGrid>
      </Section>

      <Section title="Effets et son">
        <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="sm">
          <Select label="Effet à l’appui" data={PRESS_EFFECTS} allowDeselect={false} {...input('effects.press')} />
          <Select
            label="Son des touches"
            placeholder="Aucun"
            clearable
            data={sounds.map((s) => ({ value: s.slug, label: fr(s.name) }))}
            value={config.sound?.id || null}
            onChange={(value) => form.setFieldValue('config.sound.id', value ?? '')}
          />
        </SimpleGrid>
        {config.sound?.id && (
          <Labeled label="Volume">
            <Slider min={0} max={1} step={0.05} label={(v) => `${Math.round(v * 100)} %`} {...input('sound.volume')} />
          </Labeled>
        )}
      </Section>
    </Stack>
  );
}
