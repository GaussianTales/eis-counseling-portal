import { useState } from 'react';
import { View } from 'react-native';
import { Body, Button, Card, ErrorText, Muted, Screen, styles } from '@/components/ui';
import { supabase } from '@/lib/supabase';
import { useQuery } from '@/lib/useQuery';

type Student = { id: string; class_of: number; profiles: { full_name: string | null; email: string } | null };

export default function CounselorHome() {
  // Only this counselor's assigned students come back (database rule).
  const students = useQuery<Student[]>(() =>
    supabase.from('students').select('id, class_of, profiles(full_name, email)').order('class_of') as never,
  );
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [error, setError] = useState<string | null>(null);

  async function makeParentCode(studentId: string) {
    setError(null);
    const { data, error } = await supabase.rpc('create_parent_code', { p_student: studentId });
    if (error) return setError(error.message);
    setCodes((c) => ({ ...c, [studentId]: data as string }));
  }

  return (
    <Screen title="My caseload">
      <Card title="Assigned students">
        {students.data?.length === 0 && <Muted>No students assigned yet. IT assigns caseloads.</Muted>}
        {students.data?.map((s) => (
          <View key={s.id} style={{ gap: 6 }}>
            <View style={styles.row}>
              <Body>{s.profiles?.full_name ?? s.profiles?.email}</Body>
              <Muted>Class of {s.class_of}</Muted>
            </View>
            {codes[s.id] ? (
              <Muted>Parent link code: {codes[s.id]} (valid 14 days, one use)</Muted>
            ) : (
              <Button label="Create parent link code" variant="secondary" onPress={() => makeParentCode(s.id)} />
            )}
          </View>
        ))}
        <ErrorText message={students.error ?? error} />
      </Card>
      <Card title="Coming next">
        <Muted>Cohort dashboard, essay review queue, meeting notes and AI summaries you approve before anyone else sees them.</Muted>
      </Card>
    </Screen>
  );
}
