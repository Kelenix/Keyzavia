import { Alert, Anchor, Button, Center, Code, Image, Loader, PinInput, Stack, Text } from '@mantine/core';
import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';
import { errorMessage } from '../lib/errors';
import { AuthCard } from './AuthCard';
import { useAuth } from './AuthProvider';
import { enrollTotp, verifyTotp } from './session';

/** Second factor, required for every administrator (H16): set up once, then asked at each sign-in. */
export function MfaPage({ enroll }: { enroll: boolean }) {
  const { state, signOut } = useAuth();
  const userId = state.step === 'signed-out' || state.step === 'loading' ? null : state.admin.userId;
  const [code, setCode] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  // A query so that the factor is created once, even if the page is drawn twice.
  const factor = useQuery({ queryKey: ['mfa-enroll', userId], queryFn: enrollTotp, enabled: enroll, staleTime: Infinity, retry: false });

  const verify = async (value: string) => {
    setBusy(true);
    setError(null);
    try {
      await verifyTotp(value, factor.data?.id);
    } catch (e) {
      setCode('');
      setError((e as { code?: string }).code === 'mfa_verification_failed' ? 'Code incorrect.' : errorMessage(e));
    } finally {
      setBusy(false);
    }
  };

  return (
    <AuthCard
      title={enroll ? 'Activer la double authentification' : 'Code de vérification'}
      subtitle={
        enroll
          ? 'Obligatoire pour tous les administrateurs. Scannez ce QR code avec une application d’authentification (Google Authenticator, Microsoft Authenticator, 1Password…), puis saisissez le code à 6 chiffres affiché.'
          : 'Saisissez le code à 6 chiffres de votre application d’authentification.'
      }
    >
      <Stack>
        {enroll && factor.isPending && (
          <Center>
            <Loader />
          </Center>
        )}
        {enroll && factor.data && (
          <>
            <Center>
              <Image src={factor.data.totp.qr_code} alt="QR code de la double authentification" w={200} h={200} />
            </Center>
            <Text size="xs" c="dimmed" ta="center">
              Sans appareil photo, saisissez cette clé dans l’application :
              <br />
              <Code data-testid="totp-secret">{factor.data.totp.secret}</Code>
            </Text>
          </>
        )}
        {factor.error && <Alert color="red">{errorMessage(factor.error)}</Alert>}
        {error && <Alert color="red">{error}</Alert>}
        <Center>
          <PinInput
            length={6}
            type="number"
            oneTimeCode
            autoFocus
            value={code}
            onChange={setCode}
            onComplete={verify}
            disabled={busy || (enroll && !factor.data)}
            aria-label="Code à 6 chiffres"
          />
        </Center>
        <Button onClick={() => verify(code)} loading={busy} disabled={code.length !== 6} fullWidth>
          Vérifier
        </Button>
        <Anchor component="button" type="button" size="sm" onClick={() => signOut()}>
          Se déconnecter
        </Anchor>
      </Stack>
    </AuthCard>
  );
}
