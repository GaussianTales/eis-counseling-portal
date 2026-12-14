import { Redirect } from 'expo-router';
import { Loading } from '@/components/ui';
import { useAuth } from '@/providers/AuthProvider';

/**
 * Microsoft/Google send the browser back here after sign-in.
 * Supabase finishes the sign-in by itself; we just wait, then go home.
 */
export default function AuthCallback() {
  const { loading, session } = useAuth();
  if (loading || !session) return <Loading />;
  return <Redirect href="/" />;
}
