import { notifications } from '@mantine/notifications';

interface ApiError {
  code?: string;
  status?: number;
  statusCode?: string;
  message?: string;
}

/** A French message for an error of the API, the database rules or a file check. */
export function errorMessage(error: unknown): string {
  const e = (error ?? {}) as ApiError;
  const message = e.message ?? '';
  if (/Too many failed attempts/.test(message)) return 'Trop d’essais ratés : réessayez dans 15 minutes.';
  if (e.status === 429 || e.code === 'over_request_rate_limit') return 'Trop de demandes : patientez quelques minutes.';
  if (/has no pictures/.test(message)) return 'Enregistrez d’abord le thème : ses images sont créées à l’enregistrement.';
  if (/slug cannot change/.test(message)) return 'Ce contenu a déjà été publié : son identifiant ne peut plus changer.';
  if (e.code === '23505') return 'Cet identifiant est déjà utilisé.';
  if (e.code === '23514' || e.code === '23502') return `Valeur refusée par la base de données (${message}).`;
  if (e.code === '42501' || e.code === 'PGRST301' || e.status === 401 || e.status === 403 || e.statusCode === '403') {
    return 'Action refusée : la session a expiré ou n’a pas les droits nécessaires. Reconnectez-vous.';
  }
  if (error instanceof TypeError) return 'Serveur injoignable : vérifiez la connexion.';
  return message || 'Une erreur inattendue est survenue.';
}

export const showError = (error: unknown) =>
  notifications.show({ color: 'red', title: 'Échec', message: errorMessage(error) });

export const showDone = (message: string) => notifications.show({ color: 'mint', message });
