import { View } from 'react-native';
import { Body, Button, Card, ErrorText, Muted, Screen, styles } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useQuery } from '@/lib/useQuery';
import { useAuth } from '@/providers/AuthProvider';

type Membership = {
  club_id: string;
  student_id: string;
  status: 'requested' | 'verified' | 'declined';
  clubs: { name: string } | null;
  students: { profiles: { full_name: string | null } | null } | null;
};

export default function ClubHome() {
  const { profile } = useAuth();
  // Only memberships for clubs this teacher advises come back (database rule).
  const members = useQuery<Membership[]>(() =>
    supabase
      .from('club_memberships')
      .select('club_id, student_id, status, clubs(name), students(profiles(full_name))')
      .order('status') as never,
  );

  async function setStatus(m: Membership, status: 'verified' | 'declined') {
    await supabase
      .from('club_memberships')
      .update({ status, verified_by: profile!.id, verified_at: new Date().toISOString() })
      .match({ club_id: m.club_id, student_id: m.student_id });
    members.reload();
  }

  return (
    <Screen title="My clubs">
      <Card title="Roster and requests">
        {members.data?.length === 0 && <Muted>No students in your clubs yet.</Muted>}
        {members.data?.map((m) => (
          <View key={m.club_id + m.student_id} style={{ gap: 6 }}>
            <View style={styles.row}>
              <Body>{m.students?.profiles?.full_name ?? 'Student'}</Body>
              <Muted>{m.clubs?.name} · {m.status}</Muted>
            </View>
            {m.status === 'requested' && (
              <View style={[styles.row, { justifyContent: 'flex-start' }]}>
                <Button label="Verify" onPress={() => setStatus(m, 'verified')} />
                <Button label="Decline" variant="secondary" onPress={() => setStatus(m, 'declined')} />
              </View>
            )}
          </View>
        ))}
        <ErrorText message={members.error} />
      </Card>
      <Card title="Coming next">
        <Muted>Activity-hour verification and recommendation requests from students' brag sheets.</Muted>
      </Card>
    </Screen>
  );
}
