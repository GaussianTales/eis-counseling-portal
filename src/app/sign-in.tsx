import { useState } from 'react';
import { Text, View } from 'react-native';
import { Body, Button, Card, ErrorText, Field, Muted, Screen, styles } from '@/components/ui';
import { sendEmailCode, signInWithProvider, verifyEmailCode } from '@/lib/auth';
import { demoAccounts, isDemo, signInDemo } from '@/lib/demo';

export default function SignIn() {
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [email, setEmail] = useState('');
  const [code, setCode] = useState('');
  const [codeSent, setCodeSent] = useState(false);

  async function run(action: () => Promise<void>) {
    setError(null);
    setBusy(true);
    try {
      await action();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Something went wrong.');
    } finally {
      setBusy(false);
    }
  }

  return (
    <Screen title="EIS College Counseling" showUser={false}>
      <Body>Elite International School of Ulaanbaatar</Body>

      {isDemo && (
        <Card title="Try the demo">
          <Muted>Pick a role to look around. Every person and record here is fictional, and the data resets every night.</Muted>
          {demoAccounts.map((a) => (
            <View key={a.email} style={{ gap: 2 }}>
              <Button label={`Sign in as ${a.label}`} disabled={busy} onPress={() => run(() => signInDemo(a.email))} />
              <Text style={[styles.muted, { textAlign: 'center', fontSize: 12 }]}>{a.note}</Text>
            </View>
          ))}
        </Card>
      )}

      <Card title="Students and staff">
        <Muted>Use the same Microsoft account you use for Teams.</Muted>
        <Button label="Sign in with Microsoft (school account)" disabled={busy} onPress={() => run(() => signInWithProvider('azure'))} />
      </Card>

      <Card title="Parents and guardians">
        <Button label="Continue with Google" variant="secondary" disabled={busy} onPress={() => run(() => signInWithProvider('google'))} />
        <Text style={[styles.muted, { textAlign: 'center' }]}>or get a code by email</Text>
        {!codeSent ? (
          <View style={{ gap: 10 }}>
            <Field label="Email" value={email} onChangeText={setEmail} autoCapitalize="none" keyboardType="email-address" autoComplete="email" placeholder="you@example.com" />
            <Button
              label="Email me a sign-in code"
              variant="secondary"
              disabled={busy || !email.includes('@')}
              onPress={() => run(async () => { await sendEmailCode(email); setCodeSent(true); })}
            />
          </View>
        ) : (
          <View style={{ gap: 10 }}>
            <Muted>We sent a code to {email}. It expires in about an hour.</Muted>
            <Field label="Code" value={code} onChangeText={setCode} keyboardType="number-pad" autoComplete="one-time-code" placeholder="123456" />
            <Button label="Sign in" disabled={busy || code.trim().length < 6} onPress={() => run(() => verifyEmailCode(email, code))} />
            <Button label="Use a different email" variant="secondary" onPress={() => { setCodeSent(false); setCode(''); }} />
          </View>
        )}
      </Card>

      <ErrorText message={error} />
    </Screen>
  );
}
