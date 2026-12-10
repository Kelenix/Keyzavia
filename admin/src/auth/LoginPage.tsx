import { Alert, Anchor, Button, PasswordInput, Stack, TextInput } from '@mantine/core';
import { useForm } from '@mantine/form';
import { useState } from 'react';
import { Link, Navigate, useLocation } from 'react-router';
import { errorMessage } from '../lib/errors';
import { supabase } from '../lib/supabase';
import { AuthCard } from './AuthCard';
import { useAuth } from './AuthProvider';

export function LoginPage() {
  const { state } = useAuth();
  const location = useLocation();
  const [error, setError] = useState<string | null>(null);
  const form = useForm({
    initialValues: { email: '', password: '' },
    validate: {
      email: (v) => (/^\S+@\S+\.\S+$/.test(v) ? null : 'Adresse e-mail invalide'),
      password: (v) => (v ? null : 'Mot de passe requis'),
    },
  });

  if (state.step === 'enroll' || state.step === 'verify' || state.step === 'ready') {
    return <Navigate to={(location.state as { from?: string } | null)?.from ?? '/'} replace />;
  }

  const submit = form.onSubmit(async ({ email, password }) => {
    setError(null);
    const { error: signInError } = await supabase.auth.signInWithPassword({ email, password });
    if (!signInError) return;
    setError(signInError.code === 'invalid_credentials' && !/Too many/.test(signInError.message)
      ? 'E-mail ou mot de passe incorrect.'
      : errorMessage(signInError));
  });

  const notice = state.step === 'signed-out' ? state.notice : undefined;
  return (
    <AuthCard title="Back-office" subtitle="Accès réservé aux administrateurs de Keyzavia.">
      <form onSubmit={submit}>
        <Stack>
          {(error ?? notice) && <Alert color={error ? 'red' : 'electric'}>{error ?? notice}</Alert>}
          <TextInput label="E-mail" autoComplete="username" {...form.getInputProps('email')} />
          <PasswordInput label="Mot de passe" autoComplete="current-password" {...form.getInputProps('password')} />
          <Button type="submit" loading={form.submitting} fullWidth>
            Se connecter
          </Button>
          <Anchor component={Link} to="/forgot-password" size="sm" ta="center">
            Mot de passe oublié ?
          </Anchor>
        </Stack>
      </form>
    </AuthCard>
  );
}
