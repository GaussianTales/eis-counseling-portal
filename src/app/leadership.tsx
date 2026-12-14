import { View } from 'react-native';
import { Body, Card, ErrorText, Muted, Screen, styles } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useQuery } from '@/lib/useQuery';

type Row = { class_of: number; students: number; activities: number; verified_activities: number };

/** Principal / director: totals only. The database never sends individual student records here. */
export default function LeadershipHome() {
  const overview = useQuery<Row[]>(() => supabase.rpc('school_overview') as never);

  return (
    <Screen title="School overview">
      <Card title="By graduating class">
        {overview.data?.length === 0 && <Muted>No students yet.</Muted>}
        {overview.data?.map((r) => (
          <View key={r.class_of} style={styles.row}>
            <Body>Class of {r.class_of}</Body>
            <Muted>
              {r.students} students · {r.activities} activities ({r.verified_activities} verified)
            </Muted>
          </View>
        ))}
        <ErrorText message={overview.error} />
      </Card>
      <Card title="Coming next">
        <Muted>Outcome dashboards, audit log review and consent-text approval.</Muted>
      </Card>
    </Screen>
  );
}
