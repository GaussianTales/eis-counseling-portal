// Small set of shared building blocks so every screen looks the same.
// Deliberately plain: swap in a design system later without touching the screens' logic.
import type { ReactNode } from 'react';
import {
  ActivityIndicator,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
  type TextInputProps,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { signOut } from '@/lib/auth';
import { isDemo } from '@/lib/demo';
import { roleLabel } from '@/lib/roles';
import { useAuth } from '@/providers/AuthProvider';

export const colors = {
  navy: '#0B2545',
  blue: '#13315C',
  accent: '#C8A24A', // school-crest gold; change to the school's real colours
  bg: '#F5F7FA',
  card: '#FFFFFF',
  text: '#1B1F24',
  muted: '#5B6573',
  danger: '#B42318',
  border: '#D8DEE6',
};

export function Screen({ title, children, showUser = true }: { title: string; children: ReactNode; showUser?: boolean }) {
  const { profile } = useAuth();
  return (
    <SafeAreaView style={styles.safe}>
      <ScrollView contentContainerStyle={styles.container}>
        {isDemo && (
          <View style={styles.demoBanner}>
            <Text style={styles.demoBannerText}>Demo: all people and data are fictional</Text>
          </View>
        )}
        <View style={styles.header}>
          <Text style={styles.title}>{title}</Text>
          {showUser && profile && (
            <View style={styles.userRow}>
              <Text style={styles.muted}>
                {profile.full_name ?? profile.email}
                {profile.role ? ` · ${roleLabel[profile.role]}` : ''}
              </Text>
              <Pressable onPress={signOut} accessibilityRole="button">
                <Text style={styles.link}>Sign out</Text>
              </Pressable>
            </View>
          )}
        </View>
        {children}
      </ScrollView>
    </SafeAreaView>
  );
}

export function Card({ title, children }: { title?: string; children: ReactNode }) {
  return (
    <View style={styles.card}>
      {title && <Text style={styles.cardTitle}>{title}</Text>}
      {children}
    </View>
  );
}

export function Button({
  label,
  onPress,
  variant = 'primary',
  disabled,
}: {
  label: string;
  onPress: () => void;
  variant?: 'primary' | 'secondary';
  disabled?: boolean;
}) {
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      disabled={disabled}
      style={({ pressed }) => [
        styles.button,
        variant === 'secondary' && styles.buttonSecondary,
        (pressed || disabled) && { opacity: 0.6 },
      ]}
    >
      <Text style={[styles.buttonText, variant === 'secondary' && styles.buttonTextSecondary]}>{label}</Text>
    </Pressable>
  );
}

export function Field(props: TextInputProps & { label: string }) {
  const { label, style, ...rest } = props;
  return (
    <View style={{ gap: 4 }}>
      <Text style={styles.label}>{label}</Text>
      <TextInput placeholderTextColor={colors.muted} style={[styles.input, style]} {...rest} />
    </View>
  );
}

export function Muted({ children }: { children: ReactNode }) {
  return <Text style={styles.muted}>{children}</Text>;
}

export function Body({ children }: { children: ReactNode }) {
  return <Text style={styles.body}>{children}</Text>;
}

export function ErrorText({ message }: { message: string | null }) {
  return message ? <Text style={styles.error}>{message}</Text> : null;
}

export function Loading() {
  return (
    <View style={styles.center}>
      <ActivityIndicator color={colors.navy} />
    </View>
  );
}

export const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: colors.bg },
  container: { padding: 20, gap: 16, maxWidth: 720, width: '100%', alignSelf: 'center' },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: 24, backgroundColor: colors.bg },
  header: { gap: 6, marginBottom: 4 },
  demoBanner: { backgroundColor: '#FFF4D6', borderColor: '#C8A24A', borderWidth: 1, borderRadius: 8, paddingVertical: 6, paddingHorizontal: 10 },
  demoBannerText: { color: '#6B4E00', fontSize: 13, fontWeight: '600', textAlign: 'center' },
  title: { fontSize: 26, fontWeight: '700', color: colors.navy },
  userRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', gap: 12 },
  card: {
    backgroundColor: colors.card,
    borderRadius: 12,
    padding: 16,
    gap: 10,
    borderWidth: 1,
    borderColor: colors.border,
  },
  cardTitle: { fontSize: 17, fontWeight: '600', color: colors.blue },
  body: { fontSize: 15, color: colors.text, lineHeight: 21 },
  muted: { fontSize: 14, color: colors.muted, lineHeight: 20 },
  label: { fontSize: 13, fontWeight: '600', color: colors.muted },
  input: {
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: 8,
    paddingHorizontal: 12,
    paddingVertical: 10,
    fontSize: 15,
    backgroundColor: '#fff',
    color: colors.text,
  },
  button: {
    backgroundColor: colors.navy,
    paddingVertical: 12,
    paddingHorizontal: 16,
    borderRadius: 8,
    alignItems: 'center',
  },
  buttonSecondary: { backgroundColor: 'transparent', borderWidth: 1, borderColor: colors.navy },
  buttonText: { color: '#fff', fontWeight: '600', fontSize: 15 },
  buttonTextSecondary: { color: colors.navy },
  link: { color: colors.blue, fontWeight: '600', fontSize: 14 },
  error: { color: colors.danger, fontSize: 14 },
  row: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', gap: 8 },
});
