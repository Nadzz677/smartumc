import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { ActiveCallerIdentity } from '../authorization/guard';

export interface AuditLogInput {
  action: string;
  targetType: string;
  targetId: string;
  summary: string;
}

/**
 * Writes an immutable audit log entry for administrative actions.
 * Readable only by `super_admin` via the `listAuditLogs` callable.
 */
export async function recordAuditLog(
  actor: ActiveCallerIdentity,
  entry: AuditLogInput,
): Promise<void> {
  const firestore = getFirestore();
  await firestore.collection('auditLogs').doc().create({
    actorUid: actor.uid,
    actorName:
      typeof actor.profile.displayName === 'string' && actor.profile.displayName.trim() !== ''
        ? actor.profile.displayName.trim()
        : actor.uid,
    actorRole: actor.role,
    action: entry.action,
    targetType: entry.targetType,
    targetId: entry.targetId,
    summary: entry.summary,
    createdAt: FieldValue.serverTimestamp(),
  });
}
