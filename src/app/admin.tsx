import { useState } from 'react';
import { Pressable, Text, View } from 'react-native';
import { Body, Button, Card, ErrorText, Field, Muted, Screen, styles } from '@/components/ui';
import { allRoles, roleLabel, type AppRole, type Profile } from '@/lib/roles';
import { supabase } from '@/lib/supabase';
import { useQuery } from '@/lib/useQuery';

const inviteRoles = allRoles.filter((r) => r !== 'parent'); // parents join with a counselor's code

/** School IT: approve accounts and set roles. Does not show student work. */
export default function AdminHome() {
  const people = useQuery<Profile[]>(() =>
    supabase.from('profiles').select('id, email, full_name, role').order('created_at', { ascending: false }) as never,
  );
  const [email, setEmail] = useState('');
  const [role, setRole] = useState<AppRole>('student');
  const [classOf, setClassOf] = useState('2028');
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  async function invite() {
    setError(null);
    setMessage(null);
    const { error } = await supabase.from('account_invites').upsert({
      email: email.trim().toLowerCase(),
      role,
      class_of: role === 'student' ? Number(classOf) : null,
    });
    if (error) return setError(error.message);
    setMessage(`${email} will be a ${roleLabel[role]} the first time they sign in.`);
    setEmail('');
  }

  async function changeRole(p: Profile, next: AppRole) {
    const { error } = await supabase.rpc('admin_set_role', { p_user: p.id, p_role: next });
    if (error) setError(error.message);
    people.reload();
  }

  return (
    <Screen title="Accounts">
      <Card title="Pre-approve a school account">
        <Muted>Add the person's school Microsoft email. Bulk import from the roster comes later.</Muted>
        <Field label="School email" value={email} onChangeText={setEmail} autoCapitalize="none" keyboardType="email-address" />
        <View style={[styles.row, { flexWrap: 'wrap', justifyContent: 'flex-start' }]}>
          {inviteRoles.map((r) => (
            <Chip key={r} label={roleLabel[r]} selected={role === r} onPress={() => setRole(r)} />
          ))}
        </View>
        {role === 'student' && <Field label="Class of" value={classOf} onChangeText={setClassOf} keyboardType="number-pad" />}
        <Button label="Pre-approve" disabled={!email.includes('@')} onPress={invite} />
        {message && <Muted>{message}</Muted>}
        <ErrorText message={error} />
      </Card>

      <Card title="Signed-in accounts">
        {people.data?.map((p) => (
          <View key={p.id} style={{ gap: 4 }}>
            <View style={styles.row}>
              <Body>{p.full_name ?? p.email}</Body>
              <Muted>{p.role ? roleLabel[p.role] : 'Waiting for approval'}</Muted>
            </View>
            {!p.role && (
              <View style={[styles.row, { flexWrap: 'wrap', justifyContent: 'flex-start' }]}>
                {(['counselor', 'club_head', 'principal'] as AppRole[]).map((r) => (
                  <Chip key={r} label={`Make ${roleLabel[r]}`} onPress={() => changeRole(p, r)} />
                ))}
              </View>
            )}
          </View>
        ))}
        <ErrorText message={people.error} />
      </Card>
    </Screen>
  );
}

function Chip({ label, selected, onPress }: { label: string; selected?: boolean; onPress: () => void }) {
  return (
    <Pressable
      onPress={onPress}
      style={{
        paddingHorizontal: 10,
        paddingVertical: 6,
        borderRadius: 999,
        borderWidth: 1,
        borderColor: '#13315C',
        backgroundColor: selected ? '#13315C' : 'transparent',
      }}
    >
      <Text style={{ color: selected ? '#fff' : '#13315C', fontSize: 13 }}>{label}</Text>
    </Pressable>
  );
}
