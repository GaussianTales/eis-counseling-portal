import { useState } from 'react';
import { Button, Card, ErrorText, Field, Muted, Screen } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/providers/AuthProvider';

/** Signed in, but no role yet: parents enter their link code; everyone else waits for IT. */
export default function Pending() {
  const { refreshProfile } = useAuth();
  const [code, setCode] = useState('');
  const [relationship, setRelationship] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function redeem() {
    setBusy(true);
    setError(null);
    const { error } = await supabase.rpc('redeem_parent_code', {
      p_code: code,
      p_relationship: relationship || null,
    });
    setBusy(false);
    if (error) setError(error.message);
    else await refreshProfile();
  }

  return (
    <Screen title="Welcome">
      <Card title="Parent or guardian?">
        <Muted>Enter the code your child's counselor gave you to link your account to your child.</Muted>
        <Field label="Link code" value={code} onChangeText={setCode} autoCapitalize="characters" placeholder="A1B2C3D4" />
        <Field label="Relationship (optional)" value={relationship} onChangeText={setRelationship} placeholder="Mother, father, guardian…" />
        <Button label="Link to my child" disabled={busy || code.trim().length < 6} onPress={redeem} />
        <ErrorText message={error} />
      </Card>
      <Card title="Student or staff?">
        <Muted>
          Your account isn't set up yet. Ask the school IT office to add your school email to the portal, then sign in again.
        </Muted>
        <Button label="Check again" variant="secondary" onPress={refreshProfile} />
      </Card>
    </Screen>
  );
}
