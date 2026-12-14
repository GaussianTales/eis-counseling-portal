import { useState } from 'react';
import { View } from 'react-native';
import { Body, Button, Card, ErrorText, Field, Muted, Screen, styles } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useQuery } from '@/lib/useQuery';
import { useAuth } from '@/providers/AuthProvider';

type Activity = { id: string; title: string; hours: number | null; occurred_on: string; verified_at: string | null };

export default function StudentHome() {
  const { profile } = useAuth();
  const activities = useQuery<Activity[]>(() =>
    supabase.from('activity_logs').select('id, title, hours, occurred_on, verified_at').order('occurred_on', { ascending: false }),
  );
  const [title, setTitle] = useState('');
  const [hours, setHours] = useState('');
  const [error, setError] = useState<string | null>(null);

  async function addActivity() {
    setError(null);
    const { error } = await supabase.from('activity_logs').insert({
      student_id: profile!.id,
      title: title.trim(),
      hours: hours ? Number(hours) : null,
    });
    if (error) return setError(error.message);
    setTitle('');
    setHours('');
    activities.reload();
  }

  return (
    <Screen title="My college journey">
      <Card title="Coming next">
        <Muted>Self-inquiry surveys, academic profile, essay workshop, school list and timeline will appear here.</Muted>
      </Card>

      <Card title="My activities">
        {activities.data?.length === 0 && <Muted>No activities yet. Log your first one below.</Muted>}
        {activities.data?.map((a) => (
          <View key={a.id} style={styles.row}>
            <Body>{a.title}</Body>
            <Muted>
              {a.hours != null ? `${a.hours} h · ` : ''}
              {a.verified_at ? 'Verified ✓' : 'Not yet verified'}
            </Muted>
          </View>
        ))}
        <ErrorText message={activities.error} />
      </Card>

      <Card title="Log an activity">
        <Field label="What did you do?" value={title} onChangeText={setTitle} placeholder="Robotics club build session" />
        <Field label="Hours (optional)" value={hours} onChangeText={setHours} keyboardType="decimal-pad" placeholder="2" />
        <Button label="Save" disabled={!title.trim()} onPress={addActivity} />
        <ErrorText message={error} />
      </Card>
    </Screen>
  );
}
