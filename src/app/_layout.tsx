import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { Text, View } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { Loading, styles } from '@/components/ui';
import { isConfigured } from '@/lib/supabase';
import { AuthProvider, useAuth } from '@/providers/AuthProvider';

function RootNavigator() {
  const { loading, session, profile } = useAuth();
  if (loading) return <Loading />;

  const signedIn = Boolean(session);
  const role = profile?.role ?? null;

  // Stack.Protected hides whole groups of screens unless the guard is true,
  // so e.g. a parent can never navigate to the counselor screen by typing its URL.
  // (The database rules are the real lock; this just keeps the app tidy.)
  return (
    <Stack screenOptions={{ headerShown: false }}>
      <Stack.Screen name="index" />
      <Stack.Screen name="auth/callback" />
      <Stack.Protected guard={!signedIn}>
        <Stack.Screen name="sign-in" />
      </Stack.Protected>
      <Stack.Protected guard={signedIn && !role}>
        <Stack.Screen name="pending" />
      </Stack.Protected>
      <Stack.Protected guard={role === 'student'}>
        <Stack.Screen name="student" />
      </Stack.Protected>
      <Stack.Protected guard={role === 'parent'}>
        <Stack.Screen name="parent" />
      </Stack.Protected>
      <Stack.Protected guard={role === 'club_head'}>
        <Stack.Screen name="club" />
      </Stack.Protected>
      <Stack.Protected guard={role === 'counselor'}>
        <Stack.Screen name="counselor" />
      </Stack.Protected>
      <Stack.Protected guard={role === 'principal'}>
        <Stack.Screen name="leadership" />
      </Stack.Protected>
      <Stack.Protected guard={role === 'admin'}>
        <Stack.Screen name="admin" />
      </Stack.Protected>
    </Stack>
  );
}

export default function RootLayout() {
  if (!isConfigured) {
    return (
      <View style={styles.center}>
        <Text style={styles.title}>Almost there</Text>
        <Text style={styles.muted}>
          Copy .env.example to .env.local, add your Supabase URL and key, then restart `npm start`.
        </Text>
      </View>
    );
  }
  return (
    <SafeAreaProvider>
      <AuthProvider>
        <StatusBar style="dark" />
        <RootNavigator />
      </AuthProvider>
    </SafeAreaProvider>
  );
}
