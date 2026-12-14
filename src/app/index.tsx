import { Redirect } from 'expo-router';
import { homeFor } from '@/lib/roles';
import { useAuth } from '@/providers/AuthProvider';

/** Sends everyone to the right place: sign-in, waiting room, or their role's home. */
export default function Index() {
  const { session, profile } = useAuth();
  if (!session) return <Redirect href="/sign-in" />;
  if (!profile?.role) return <Redirect href="/pending" />;
  return <Redirect href={homeFor[profile.role] as never} />;
}
