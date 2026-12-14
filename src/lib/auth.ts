import { makeRedirectUri } from 'expo-auth-session';
import * as WebBrowser from 'expo-web-browser';
import { Platform } from 'react-native';
import { supabase } from './supabase';

// Lets the web pop-up / phone browser close itself after sign-in.
WebBrowser.maybeCompleteAuthSession();

/** web: https://your-site/auth/callback   phone: eisportal://auth/callback */
export const redirectTo = makeRedirectUri({ path: 'auth/callback' });

/**
 * 'azure'  = school Microsoft 365 / Teams account (students and staff)
 * 'google' = personal Google account (parents)
 */
export async function signInWithProvider(provider: 'azure' | 'google') {
  const scopes = provider === 'azure' ? 'openid email profile' : undefined;

  if (Platform.OS === 'web') {
    // Browser: Supabase sends the whole page to Microsoft/Google and back.
    const { error } = await supabase.auth.signInWithOAuth({
      provider,
      options: { redirectTo, scopes },
    });
    if (error) throw error;
    return;
  }

  // Phone: open a secure in-app browser, then trade the returned code for a session.
  const { data, error } = await supabase.auth.signInWithOAuth({
    provider,
    options: { redirectTo, scopes, skipBrowserRedirect: true },
  });
  if (error) throw error;

  const result = await WebBrowser.openAuthSessionAsync(data.url, redirectTo);
  if (result.type !== 'success') return; // user closed the browser

  const code = new URL(result.url).searchParams.get('code');
  if (!code) throw new Error('Sign-in did not return a code. Please try again.');
  const { error: exchangeError } = await supabase.auth.exchangeCodeForSession(code);
  if (exchangeError) throw exchangeError;
}

/** Parents: step 1, email a 6-digit code. */
export async function sendEmailCode(email: string) {
  const { error } = await supabase.auth.signInWithOtp({
    email: email.trim(),
    options: { shouldCreateUser: true },
  });
  if (error) throw error;
}

/** Parents: step 2, type the code from the email. */
export async function verifyEmailCode(email: string, token: string) {
  const { error } = await supabase.auth.verifyOtp({
    email: email.trim(),
    token: token.trim(),
    type: 'email',
  });
  if (error) throw error;
}

export async function signOut() {
  await supabase.auth.signOut();
}
