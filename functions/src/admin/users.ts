import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { normalizeStaffId, staffEmailAlias } from '../authentication';
import { requireActiveIdentity } from '../authorization/guard';
import { recordAuditLog } from './audit';
import {
  AdminDomainError,
  canResetTargetRole,
  validateCreateLecturerInput,
  validateCreateStudentInput,
  validateResetUserPasswordInput,
  validateUpdateStudentProfileInput,
} from './domain';

const ADMIN_ROLES = ['admin', 'super_admin'] as const;

const firestore = getFirestore();

function toIso(value: unknown): string | null {
  if (value && typeof value === 'object' && 'toDate' in value && typeof value.toDate === 'function') {
    return (value.toDate as () => Date)().toISOString();
  }
  return typeof value === 'string' ? value : null;
}

function rethrow(error: unknown): never {
  if (error instanceof HttpsError) throw error;
  if (error instanceof AdminDomainError) throw new HttpsError(error.code, error.message);
  if (
    error &&
    typeof error === 'object' &&
    'code' in error &&
    typeof (error as { code?: unknown }).code === 'string' &&
    (error as { code: string }).code === 'auth/email-already-exists'
  ) {
    throw new HttpsError('already-exists', 'An account with this identifier already exists.');
  }
  throw new HttpsError('internal', 'Administrative operation failed.');
}

function serializeUserDoc(uid: string, data: Record<string, unknown>) {
  return {
    uid,
    role: data.role ?? null,
    status: data.status ?? 'inactive',
    displayName: data.displayName ?? null,
    email: data.email ?? null,
    contactEmail: data.contactEmail ?? null,
    matricNumber: data.matricNumber ?? null,
    staffId: data.staffId ?? null,
    phone: data.phone ?? null,
    icNumberMasked: data.icNumberMasked ?? null,
    programme: data.programme ?? null,
    academicStatus: data.academicStatus ?? null,
    currentSemesterId: data.currentSemesterId ?? null,
    sponsor: data.sponsor ?? null,
    guardian: data.guardian ?? null,
    avatarDataUrl: data.avatarDataUrl ?? null,
    department: data.department ?? null,
    employmentStatus: data.employmentStatus ?? null,
    dateJoined: data.dateJoined ?? null,
    createdAt: toIso(data.createdAt),
    updatedAt: toIso(data.updatedAt),
  };
}

export const getAdminDashboardOverview = onCall(async (request) => {
  try {
    await requireActiveIdentity(request, ADMIN_ROLES);
    const [usersSnap, coursesSnap, offeringsSnap, semestersSnap, ticketsSnap] = await Promise.all([
      firestore.collection('users').get(),
      firestore.collection('courses').get(),
      firestore.collection('courseOfferings').get(),
      firestore.collection('semesters').get(),
      firestore.collection('supportTickets').get(),
    ]);

    let totalStudents = 0;
    let activeStudents = 0;
    let totalLecturers = 0;
    let activeLecturers = 0;
    const students: ReturnType<typeof serializeUserDoc>[] = [];

    for (const doc of usersSnap.docs) {
      const data = doc.data();
      if (data.role === 'student') {
        totalStudents += 1;
        if (data.status === 'active') activeStudents += 1;
        students.push(serializeUserDoc(doc.id, data));
      } else if (data.role === 'lecturer') {
        totalLecturers += 1;
        if (data.status === 'active') activeLecturers += 1;
      }
    }

    students.sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));

    const activeCourses = coursesSnap.docs.filter((d) => d.data().status !== 'archived').length;
    const openSupportTickets = ticketsSnap.docs.filter((d) => d.data().status !== 'resolved').length;

    const sortedSemesters = semestersSnap.docs
      .map((d) => ({ id: d.id, ...d.data() } as Record<string, unknown>))
      .sort((a, b) => Number(a.semesterNumber ?? 99) - Number(b.semesterNumber ?? 99));
    const firstSem = sortedSemesters[0] ?? null;

    return {
      totalStudents,
      activeStudents,
      totalLecturers,
      activeLecturers,
      activeCourses,
      totalOfferings: offeringsSnap.size,
      openSupportTickets,
      currentSemester: firstSem
        ? {
            semesterId: firstSem.id as string,
            displayName: (firstSem.displayName as string) ?? (firstSem.id as string),
            academicSession: (firstSem.academicSession as string) ?? '2026/2027',
          }
        : null,
      recentStudents: students.slice(0, 6),
    };
  } catch (error) {
    return rethrow(error);
  }
});

export const listUsers = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const role = request.data?.role;
    if (role !== 'student' && role !== 'lecturer' && role !== 'admin') {
      throw new HttpsError('invalid-argument', 'role must be student, lecturer, or admin.');
    }
    if (role === 'admin' && caller.role !== 'super_admin') {
      throw new HttpsError('permission-denied', 'Only Super Admin may list admin accounts.');
    }
    const search =
      typeof request.data?.search === 'string' ? request.data.search.trim().toLowerCase() : '';
    const statusFilter =
      request.data?.status === 'active' || request.data?.status === 'inactive'
        ? (request.data.status as 'active' | 'inactive')
        : null;

    const snap = await firestore.collection('users').where('role', '==', role).get();
    const allUsers = snap.docs
      .map((doc) => serializeUserDoc(doc.id, doc.data()))
      .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));

    let activeCount = 0;
    let inactiveCount = 0;
    for (const user of allUsers) {
      if (user.status === 'active') activeCount += 1;
      else inactiveCount += 1;
    }

    const filtered = allUsers.filter((user) => {
      if (statusFilter && user.status !== statusFilter) return false;
      if (!search) return true;
      const haystack = [
        user.displayName,
        user.matricNumber,
        user.staffId,
        user.contactEmail,
        user.email,
        user.department,
        user.programme,
      ]
        .filter((v): v is string => typeof v === 'string')
        .join(' ')
        .toLowerCase();
      return haystack.includes(search);
    });

    return {
      users: filtered,
      counts: { total: allUsers.length, active: activeCount, inactive: inactiveCount },
    };
  } catch (error) {
    return rethrow(error);
  }
});

export const getStudentProfile = onCall(async (request) => {
  try {
    await requireActiveIdentity(request, ADMIN_ROLES);
    const studentUid =
      typeof request.data?.studentUid === 'string' ? request.data.studentUid.trim() : '';
    if (!studentUid || studentUid.includes('/')) {
      throw new HttpsError('invalid-argument', 'studentUid is required.');
    }

    const [profileDoc, enrollmentsSnap] = await Promise.all([
      firestore.collection('users').doc(studentUid).get(),
      firestore.collection('enrollments').where('studentUid', '==', studentUid).get(),
    ]);

    if (!profileDoc.exists || profileDoc.data()?.role !== 'student') {
      throw new HttpsError('not-found', 'Student profile was not found.');
    }

    const enrollments = enrollmentsSnap.docs.map((doc) => ({
      enrollmentId: doc.id,
      ...doc.data(),
      createdAt: toIso(doc.data().createdAt),
      updatedAt: toIso(doc.data().updatedAt),
    }));

    return {
      student: serializeUserDoc(profileDoc.id, profileDoc.data()!),
      enrollments,
    };
  } catch (error) {
    return rethrow(error);
  }
});

export const createSyntheticStudent = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateCreateStudentInput(request.data);
    const auth = getAuth();

    const existing = await auth.getUserByEmail(input.loginEmail).catch(() => null);
    if (existing) {
      throw new HttpsError('already-exists', 'A student with this matric number already exists.');
    }

    const createdUser = await auth.createUser({
      email: input.loginEmail,
      password: input.password,
      displayName: input.displayName,
      disabled: input.status !== 'active',
    });

    try {
      await auth.setCustomUserClaims(createdUser.uid, {
        role: 'student',
        active: input.status === 'active',
      });
      const now = FieldValue.serverTimestamp();
      await firestore.collection('users').doc(createdUser.uid).set({
        role: 'student',
        status: input.status,
        email: input.loginEmail,
        displayName: input.displayName,
        matricNumber: input.matricNumber,
        contactEmail: input.contactEmail,
        phone: input.phone,
        icNumberMasked: input.icNumberMasked,
        programme: input.programme,
        academicStatus: input.academicStatus,
        currentSemesterId: input.currentSemesterId,
        sponsor: input.sponsor,
        guardian: input.guardian,
        avatarDataUrl: input.avatarDataUrl,
        dataClassification: 'synthetic_demo',
        createdAt: now,
        updatedAt: now,
      });
    } catch (cause) {
      await firestore.collection('users').doc(createdUser.uid).delete().catch(() => {});
      await auth.deleteUser(createdUser.uid).catch(() => {});
      throw cause;
    }

    await recordAuditLog(caller, {
      action: 'create_student',
      targetType: 'student',
      targetId: createdUser.uid,
      summary: `Created student ${input.displayName} (${input.matricNumber.toUpperCase()})`,
    });

    return {
      uid: createdUser.uid,
      matricNumber: input.matricNumber,
      loginEmail: input.loginEmail,
      displayName: input.displayName,
      status: input.status,
    };
  } catch (error) {
    return rethrow(error);
  }
});

export const updateStudentProfile = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const { studentUid, fields } = validateUpdateStudentProfileInput(request.data);
    const ref = firestore.collection('users').doc(studentUid);
    const snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?.role !== 'student') {
      throw new HttpsError('not-found', 'Student profile was not found.');
    }

    if (typeof fields.displayName === 'string') {
      await getAuth().updateUser(studentUid, { displayName: fields.displayName });
    }
    await ref.update({ ...fields, updatedAt: FieldValue.serverTimestamp() });
    await recordAuditLog(caller, {
      action: 'update_student_profile',
      targetType: 'student',
      targetId: studentUid,
      summary: `Updated student profile (${studentUid})`,
    });
    const updated = await ref.get();
    return { student: serializeUserDoc(updated.id, updated.data()!) };
  } catch (error) {
    return rethrow(error);
  }
});

export const createSyntheticLecturer = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateCreateLecturerInput(request.data);
    const auth = getAuth();

    const existing = await auth.getUserByEmail(input.loginEmail).catch(() => null);
    if (existing) {
      throw new HttpsError('already-exists', 'A lecturer with this staff ID already exists.');
    }

    const createdUser = await auth.createUser({
      email: input.loginEmail,
      password: input.password,
      displayName: input.displayName,
      disabled: input.accountStatus !== 'active',
    });

    try {
      await auth.setCustomUserClaims(createdUser.uid, {
        role: 'lecturer',
        active: input.accountStatus === 'active',
      });
      const now = FieldValue.serverTimestamp();
      await firestore.collection('users').doc(createdUser.uid).set({
        role: 'lecturer',
        status: input.accountStatus,
        email: input.loginEmail,
        displayName: input.displayName,
        staffId: input.staffId,
        department: input.department,
        contactEmail: input.contactEmail,
        employmentStatus: input.employmentStatus,
        dateJoined: input.dateJoined,
        dataClassification: 'synthetic_demo',
        createdAt: now,
        updatedAt: now,
      });
    } catch (cause) {
      await firestore.collection('users').doc(createdUser.uid).delete().catch(() => {});
      await auth.deleteUser(createdUser.uid).catch(() => {});
      throw cause;
    }

    await recordAuditLog(caller, {
      action: 'create_lecturer',
      targetType: 'lecturer',
      targetId: createdUser.uid,
      summary: `Created lecturer ${input.displayName} (${input.staffId})`,
    });

    return {
      uid: createdUser.uid,
      staffId: input.staffId,
      loginEmail: input.loginEmail,
      displayName: input.displayName,
      status: input.accountStatus,
    };
  } catch (error) {
    return rethrow(error);
  }
});

export const updateUserStatus = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const targetUid =
      typeof request.data?.targetUid === 'string' ? request.data.targetUid.trim() : '';
    const status = request.data?.status;
    if (!targetUid || targetUid.includes('/')) {
      throw new HttpsError('invalid-argument', 'targetUid is required.');
    }
    if (status !== 'active' && status !== 'inactive') {
      throw new HttpsError('invalid-argument', 'status must be active or inactive.');
    }
    if (targetUid === caller.uid && status === 'inactive') {
      throw new HttpsError('failed-precondition', 'Super Admin cannot deactivate their own account.');
    }

    const ref = firestore.collection('users').doc(targetUid);
    const snapshot = await ref.get();
    if (!snapshot.exists) {
      throw new HttpsError('not-found', 'User profile was not found.');
    }
    const profile = snapshot.data()!;
    const role = profile.role;
    if (role !== 'student' && role !== 'lecturer' && role !== 'admin' && role !== 'super_admin') {
      throw new HttpsError('failed-precondition', 'User has an unsupported role.');
    }
    if ((role === 'admin' || role === 'super_admin') && caller.role !== 'super_admin') {
      throw new HttpsError('permission-denied', 'Only Super Admin may modify admin account status.');
    }

    const auth = getAuth();
    const existingAuthUser = await auth.getUser(targetUid);
    const previousClaims = existingAuthUser.customClaims ?? {};
    const previousDisabled = existingAuthUser.disabled;
    const isActive = status === 'active';

    try {
      await auth.updateUser(targetUid, { disabled: !isActive });
      await auth.setCustomUserClaims(targetUid, { ...previousClaims, role, active: isActive });
      await ref.update({ status, updatedAt: FieldValue.serverTimestamp() });
    } catch (cause) {
      await auth.updateUser(targetUid, { disabled: previousDisabled }).catch(() => {});
      await auth.setCustomUserClaims(targetUid, previousClaims).catch(() => {});
      throw cause;
    }

    await recordAuditLog(caller, {
      action: 'update_user_status',
      targetType: role,
      targetId: targetUid,
      summary: `Set ${role} (${profile.displayName ?? targetUid}) status to ${status}`,
    });

    return { uid: targetUid, status };
  } catch (error) {
    return rethrow(error);
  }
});

export const createSyntheticAdmin = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ['super_admin']);
    const displayName =
      typeof request.data?.displayName === 'string' ? request.data.displayName.trim() : '';
    const password = typeof request.data?.password === 'string' ? request.data.password : '';
    if (!displayName || password.length < 6 || password.length > 128) {
      throw new HttpsError('invalid-argument', 'Display name and a password (min 6 chars) are required.');
    }
    let normalizedId: string;
    let loginEmail: string;
    try {
      normalizedId = normalizeStaffId(request.data?.staffId);
      loginEmail = staffEmailAlias(normalizedId);
    } catch (err) {
      throw new HttpsError('invalid-argument', err instanceof Error ? err.message : 'Enter a valid admin ID.');
    }

    const auth = getAuth();
    const existing = await auth.getUserByEmail(loginEmail).catch(() => null);
    if (existing) {
      throw new HttpsError('already-exists', 'An admin with this ID already exists.');
    }

    const createdUser = await auth.createUser({
      email: loginEmail,
      password,
      displayName,
      disabled: false,
    });

    try {
      await auth.setCustomUserClaims(createdUser.uid, { role: 'admin', active: true });
      const now = FieldValue.serverTimestamp();
      await firestore.collection('users').doc(createdUser.uid).set({
        role: 'admin',
        status: 'active',
        email: loginEmail,
        displayName,
        staffId: normalizedId.toUpperCase(),
        department:
          typeof request.data?.department === 'string' && request.data.department.trim() !== ''
            ? request.data.department.trim()
            : 'Administration',
        dataClassification: 'synthetic_demo',
        createdAt: now,
        updatedAt: now,
      });
    } catch (cause) {
      await firestore.collection('users').doc(createdUser.uid).delete().catch(() => {});
      await auth.deleteUser(createdUser.uid).catch(() => {});
      throw cause;
    }

    await recordAuditLog(caller, {
      action: 'create_admin',
      targetType: 'admin',
      targetId: createdUser.uid,
      summary: `Created admin account ${displayName} (${normalizedId.toUpperCase()})`,
    });

    return {
      uid: createdUser.uid,
      staffId: normalizedId.toUpperCase(),
      loginEmail,
      displayName,
      status: 'active',
    };
  } catch (error) {
    return rethrow(error);
  }
});

export const resetAdminPassword = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ['super_admin']);
    const targetUid =
      typeof request.data?.targetUid === 'string' ? request.data.targetUid.trim() : '';
    const newPassword = typeof request.data?.newPassword === 'string' ? request.data.newPassword : '';
    if (!targetUid || targetUid.includes('/')) {
      throw new HttpsError('invalid-argument', 'targetUid is required.');
    }
    if (newPassword.length < 6 || newPassword.length > 128) {
      throw new HttpsError('invalid-argument', 'newPassword must be between 6 and 128 characters.');
    }
    const snapshot = await firestore.collection('users').doc(targetUid).get();
    if (!snapshot.exists || snapshot.data()?.role !== 'admin') {
      throw new HttpsError('not-found', 'Managed admin account was not found.');
    }

    await getAuth().updateUser(targetUid, { password: newPassword });
    await recordAuditLog(caller, {
      action: 'reset_admin_password',
      targetType: 'admin',
      targetId: targetUid,
      summary: `Reset password for admin ${snapshot.data()?.displayName ?? targetUid}`,
    });

    return { uid: targetUid, reset: true };
  } catch (error) {
    return rethrow(error);
  }
});

export const resetUserPassword = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const { targetUid, newPassword } = validateResetUserPasswordInput(request.data);
    const snapshot = await firestore.collection('users').doc(targetUid).get();
    if (!snapshot.exists) {
      throw new HttpsError('not-found', 'User account was not found.');
    }
    const targetData = snapshot.data()!;
    const targetRole = targetData.role;
    if (!canResetTargetRole(caller.role, targetRole)) {
      throw new HttpsError(
        'permission-denied',
        'You do not have permission to reset the password for this account role.',
      );
    }

    await getAuth().updateUser(targetUid, { password: newPassword });
    await recordAuditLog(caller, {
      action: 'reset_user_password',
      targetType: String(targetRole),
      targetId: targetUid,
      summary: `Reset password for ${targetRole} ${targetData.displayName ?? targetUid}`,
    });

    return { uid: targetUid, role: targetRole, reset: true };
  } catch (error) {
    return rethrow(error);
  }
});

export const deleteAdminAccount = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ['super_admin']);
    const targetUid =
      typeof request.data?.targetUid === 'string' ? request.data.targetUid.trim() : '';
    if (!targetUid || targetUid.includes('/')) {
      throw new HttpsError('invalid-argument', 'targetUid is required.');
    }
    if (targetUid === caller.uid) {
      throw new HttpsError('failed-precondition', 'Super Admin cannot delete their own account.');
    }
    const ref = firestore.collection('users').doc(targetUid);
    const snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?.role !== 'admin') {
      throw new HttpsError('not-found', 'Managed admin account was not found.');
    }
    const displayName = (snapshot.data()?.displayName as string) ?? targetUid;

    await getAuth().deleteUser(targetUid);
    await ref.delete();
    await recordAuditLog(caller, {
      action: 'delete_admin',
      targetType: 'admin',
      targetId: targetUid,
      summary: `Deleted admin account ${displayName}`,
    });

    return { uid: targetUid, deleted: true };
  } catch (error) {
    return rethrow(error);
  }
});

export const listAuditLogs = onCall(async (request) => {
  try {
    await requireActiveIdentity(request, ['super_admin']);
    const snap = await firestore.collection('auditLogs').get();
    const logs = snap.docs
      .map((doc) => {
        const d = doc.data();
        return {
          id: doc.id,
          actorUid: d.actorUid ?? '',
          actorName: d.actorName ?? 'Admin',
          actorRole: d.actorRole ?? 'admin',
          action: d.action ?? '',
          targetType: d.targetType ?? '',
          targetId: d.targetId ?? '',
          summary: d.summary ?? '',
          createdAt: toIso(d.createdAt),
        };
      })
      .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''))
      .slice(0, 100);
    return { logs };
  } catch (error) {
    return rethrow(error);
  }
});
