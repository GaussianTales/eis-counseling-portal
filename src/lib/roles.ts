export type AppRole = 'student' | 'parent' | 'club_head' | 'counselor' | 'principal' | 'admin';

export type Profile = {
  id: string;
  email: string;
  full_name: string | null;
  role: AppRole | null;
};

/** Where each role lands after signing in. */
export const homeFor: Record<AppRole, string> = {
  student: '/student',
  parent: '/parent',
  club_head: '/club',
  counselor: '/counselor',
  principal: '/leadership',
  admin: '/admin',
};

export const roleLabel: Record<AppRole, string> = {
  student: 'Student',
  parent: 'Parent / guardian',
  club_head: 'Club head / teacher',
  counselor: 'Counselor',
  principal: 'Principal / director',
  admin: 'IT administrator',
};

export const allRoles = Object.keys(homeFor) as AppRole[];
