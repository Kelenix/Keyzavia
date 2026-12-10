import { Center, Loader } from '@mantine/core';
import { Navigate, Outlet, useLocation } from 'react-router';
import { useAuth } from './AuthProvider';
import { MfaPage } from './MfaPage';

/** Every page but the sign-in ones: an administrator with the second factor, or the step missing. */
export function RequireAdmin() {
  const { state, recovery } = useAuth();
  const location = useLocation();
  switch (state.step) {
    case 'loading':
      return (
        <Center mih="100vh">
          <Loader />
        </Center>
      );
    case 'signed-out':
      return <Navigate to="/login" state={{ from: location.pathname }} replace />;
    case 'enroll':
    case 'verify':
      return <MfaPage enroll={state.step === 'enroll'} />;
    case 'ready':
      return recovery && location.pathname !== '/reset-password' ? <Navigate to="/reset-password" replace /> : <Outlet />;
  }
}
