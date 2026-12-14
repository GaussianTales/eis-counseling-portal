import type { AppRole } from './roles';
import { supabase } from './supabase';

/**
 * Demo mode: the public demo site sets EXPO_PUBLIC_DEMO=1 at build time.
 * It adds one-tap sign-in for fictional demo accounts (see supabase/demo/demo-seed.sql),
 * so every role can be tried before the school's Microsoft sign-in is ready.
 * These logins are public on purpose: the accounts only ever see fictional data,
 * and the database stops anyone changing their password or email.
 */
export const isDemo = process.env.EXPO_PUBLIC_DEMO === '1';

const DEMO_PASSWORD = 'EIS-demo-2026';

export const demoAccounts: { role: AppRole; email: string; label: string; note: string }[] = [
  { role: 'student', email: 'student@eis-demo.example', label: 'Student', note: 'Anu, class of 2027: logs activities' },
  { role: 'parent', email: 'parent@eis-demo.example', label: 'Parent', note: 'Mother of two students' },
  { role: 'counselor', email: 'counselor@eis-demo.example', label: 'Counselor', note: 'Caseload of five students' },
  { role: 'club_head', email: 'club@eis-demo.example', label: 'Club head', note: 'Robotics and Debate: verifies members' },
  { role: 'principal', email: 'principal@eis-demo.example', label: 'Principal', note: 'School totals only' },
  { role: 'admin', email: 'admin@eis-demo.example', label: 'IT admin', note: 'Accounts, no student work' },
];

export async function signInDemo(email: string) {
  const { error } = await supabase.auth.signInWithPassword({ email, password: DEMO_PASSWORD });
  if (error) throw error;
}
