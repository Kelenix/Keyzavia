import { Alert, Anchor, Button, PasswordInput, Stack, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { errorMessage, showDone } from '../lib/errors';
import { supabase } from '../lib/supabase';
import { AuthCard } from './AuthCard';
import { useAuth } from './AuthProvider';

const MIN_PASSWORD = 12;

/** Sends a reset link. The answer is the same whether the address exists or not. */
export function ForgotPasswordPage() {
  const [sent, setSent] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const form = useForm({
    initialValues: { email: '' },
    validate: { email: (v) => (/^\S+@\S+\.\S+$/.test(v) ? null : 'Adresse e-mail invalide') },
  });
  const submit = form.onSubmit(async ({ email }) => {
    setError(null);
    const { error: sendError } = await supabase.auth.resetPasswordForEmail(email, {
      redirectTo: `${window.location.origin}/reset-password`,
    });
    if (sendError) setError(errorMessage(sendError));
    else setSent(true);
  });
  return (
    <AuthCard title="Mot de passe oublié" subtitle="Recevez un lien pour choisir un nouveau mot de passe.">
      <form onSubmit={submit}>
        <Stack>
          {sent && (
            <Alert color="mint">
              Si un compte administrateur existe pour cette adresse, un e-mail vient d’être envoyé. Le lien est valable
              une heure ; la double authentification sera demandée.
            </Alert>
          )}
          {error && <Alert color="red">{error}</Alert>}
          <TextInput label="E-mail" autoComplete="username" {...form.getInputProps('email')} />
          <Button type="submit" loading={form.submitting} fullWidth disabled={sent}>
            Envoyer le lien
          </Button>
          <Anchor component={Link} to="/login" size="sm" ta="center">
            Retour à la connexion
          </Anchor>
        </Stack>
      </form>
    </AuthCard>
  );
}

/** New password, after the reset link and the second factor (or from the account menu). */
export function ResetPasswordPage() {
  const { endRecovery } = useAuth();
  const navigate = useNavigate();
  const [error, setError] = useState<string | null>(null);
  const form = useForm({
    initialValues: { password: '', confirm: '' },
    validate: {
      password: (v) => (v.length >= MIN_PASSWORD ? null : `Au moins ${MIN_PASSWORD} caractères`),
      confirm: (v, values) => (v === values.password ? null : 'Les deux mots de passe diffèrent'),
    },
  });
  const submit = form.onSubmit(async ({ password }) => {
    setError(null);
    const { error: updateError } = await supabase.auth.updateUser({ password });
    if (updateError) {
      setError(updateError.code === 'same_password' ? 'Choisissez un mot de passe différent de l’actuel.' : errorMessage(updateError));
      return;
    }
    endRecovery();
    showDone('Mot de passe modifié.');
    navigate('/', { replace: true });
  });
  return (
    <AuthCard title="Nouveau mot de passe" subtitle={`Au moins ${MIN_PASSWORD} caractères.`}>
      <form onSubmit={submit}>
        <Stack>
          {error && <Alert color="red">{error}</Alert>}
          <PasswordInput label="Nouveau mot de passe" autoComplete="new-password" {...form.getInputProps('password')} />
          <PasswordInput label="Confirmation" autoComplete="new-password" {...form.getInputProps('confirm')} />
          <Button type="submit" loading={form.submitting} fullWidth>
            Enregistrer
          </Button>
        </Stack>
      </form>
    </AuthCard>
  );
}
