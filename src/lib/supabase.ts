import 'react-native-url-polyfill/auto';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { createClient } from '@supabase/supabase-js';
import { AppState, Platform } from 'react-native';

const url = process.env.EXPO_PUBLIC_SUPABASE_URL;
const key = process.env.EXPO_PUBLIC_SUPABASE_KEY;

// True only once real values replace the placeholders from .env.example.
export const isConfigured = Boolean(url && key && !url.includes('YOUR-PROJECT-REF') && !key.startsWith('PASTE-'));

export const supabase = createClient(url ?? 'http://localhost:54321', key ?? 'missing-key', {
  auth: {
    // Phones keep the session in app storage; browsers use their own localStorage.
    storage: Platform.OS === 'web' ? undefined : AsyncStorage,
    autoRefreshToken: true,
    persistSession: true,
    // On the web, Supabase reads the sign-in result from the URL after the redirect.
    detectSessionInUrl: Platform.OS === 'web',
    flowType: 'pkce',
  },
});

// On phones, only refresh the login token while the app is open.
if (Platform.OS !== 'web') {
  AppState.addEventListener('change', (state) => {
    if (state === 'active') supabase.auth.startAutoRefresh();
    else supabase.auth.stopAutoRefresh();
  });
}
