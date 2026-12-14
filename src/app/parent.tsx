import { View } from 'react-native';
import { Body, Card, ErrorText, Muted, Screen, styles } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useQuery } from '@/lib/useQuery';

type Child = {
  id: string;
  class_of: number;
  profiles: { full_name: string | null } | null;
  activity_logs: { id: string; title: string; verified_at: string | null }[];
};

export default function ParentHome() {
  // The database only returns children linked to this parent, so no filter is needed here.
  const children = useQuery<Child[]>(() =>
    supabase.from('students').select('id, class_of, profiles(full_name), activity_logs(id, title, verified_at)') as never,
  );

  return (
    <Screen title="My child's progress">
      {children.data?.map((c) => (
        <Card key={c.id} title={`${c.profiles?.full_name ?? 'Student'} · Class of ${c.class_of}`}>
          <Muted>Activities</Muted>
          {c.activity_logs.length === 0 && <Muted>None logged yet.</Muted>}
          {c.activity_logs.map((a) => (
            <View key={a.id} style={styles.row}>
              <Body>{a.title}</Body>
              <Muted>{a.verified_at ? 'Verified ✓' : 'Pending'}</Muted>
            </View>
          ))}
        </Card>
      ))}
      <Card title="Coming next">
        <Muted>Deadlines, test dates, financial-aid tasks and counselor-approved meeting summaries, in English and Mongolian.</Muted>
      </Card>
      <ErrorText message={children.error} />
    </Screen>
  );
}
