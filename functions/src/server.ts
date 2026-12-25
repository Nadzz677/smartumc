/**
 * Standalone SmartUMC Callable HTTP Server for Firebase Spark (free) deployments.
 *
 * Implements the exact Firebase HTTPS Callable wire protocol so Flutter's
 * built-in `FirebaseFunctions.instance.httpsCallableFromUrl(...)` invokes all
 * 28 trusted backend handlers directly against real Firebase Auth & Firestore
 * without requiring Firebase Blaze Cloud Functions hosting.
 */
import { randomBytes } from 'node:crypto';
import * as fs from 'node:fs';
import * as http from 'node:http';
import * as path from 'node:path';
import { cert, getApps, initializeApp, ServiceAccount } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { HttpsError } from 'firebase-functions/v2/https';

const MAX_BODY_BYTES = 1024 * 1024; // 1 MB payload limit

const HTTP_STATUS_BY_CODE: Record<string, { http: number; status: string }> = {
  'invalid-argument': { http: 400, status: 'INVALID_ARGUMENT' },
  'failed-precondition': { http: 400, status: 'FAILED_PRECONDITION' },
  'out-of-range': { http: 400, status: 'OUT_OF_RANGE' },
  unauthenticated: { http: 401, status: 'UNAUTHENTICATED' },
  'permission-denied': { http: 403, status: 'PERMISSION_DENIED' },
  'not-found': { http: 404, status: 'NOT_FOUND' },
  aborted: { http: 409, status: 'ABORTED' },
  'already-exists': { http: 409, status: 'ALREADY_EXISTS' },
  'resource-exhausted': { http: 429, status: 'RESOURCE_EXHAUSTED' },
  cancelled: { http: 499, status: 'CANCELLED' },
  internal: { http: 500, status: 'INTERNAL' },
  unavailable: { http: 503, status: 'UNAVAILABLE' },
  'deadline-exceeded': { http: 504, status: 'DEADLINE_EXCEEDED' },
};

function findServiceAccountPath(functionsDir: string): string | null {
  const explicit = process.env.GOOGLE_APPLICATION_CREDENTIALS?.trim();
  if (explicit && fs.existsSync(explicit)) return explicit;

  const direct = path.join(functionsDir, 'serviceAccountKey.json');
  if (fs.existsSync(direct)) return direct;

  const entries = fs.readdirSync(functionsDir);
  const matched = entries.find(
    (name) =>
      name.endsWith('.json') &&
      (name.includes('firebase-adminsdk') || name.toLowerCase().includes('serviceaccount')),
  );
  return matched ? path.join(functionsDir, matched) : null;
}

function loadServiceAccount(functionsDir: string): ServiceAccount {
  const inlineJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim();
  if (inlineJson) {
    return JSON.parse(inlineJson) as ServiceAccount;
  }
  const keyPath = findServiceAccountPath(functionsDir);
  if (!keyPath) {
    throw new Error(
      'Missing Firebase Service Account JSON. Save it in functions/serviceAccountKey.json ' +
        'or set FIREBASE_SERVICE_ACCOUNT_JSON / GOOGLE_APPLICATION_CREDENTIALS.',
    );
  }
  return JSON.parse(fs.readFileSync(keyPath, 'utf8')) as ServiceAccount;
}

function ensureQrSigningSecret(functionsDir: string): void {
  if (process.env.ATTENDANCE_QR_SIGNING_SECRET?.trim()) return;

  const secretFile = path.join(functionsDir, '.secret.local');
  if (fs.existsSync(secretFile)) {
    const lines = fs.readFileSync(secretFile, 'utf8').split(/\r?\n/);
    for (const line of lines) {
      const idx = line.indexOf('=');
      if (idx > 0 && line.slice(0, idx).trim() === 'ATTENDANCE_QR_SIGNING_SECRET') {
        const value = line.slice(idx + 1).trim();
        if (value.length >= 16) {
          process.env.ATTENDANCE_QR_SIGNING_SECRET = value;
          return;
        }
      }
    }
  }

  const generated = randomBytes(32).toString('hex');
  process.env.ATTENDANCE_QR_SIGNING_SECRET = generated;
  try {
    fs.writeFileSync(secretFile, `ATTENDANCE_QR_SIGNING_SECRET=${generated}\n`, {
      encoding: 'utf8',
      mode: 0o600,
    });
  } catch {
    // Non-fatal on read-only cloud containers; secret remains in process env.
  }
}

function setCorsHeaders(res: http.ServerResponse): void {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader(
    'Access-Control-Allow-Headers',
    'Authorization, Content-Type, Firebase-Instance-ID-Token, X-Firebase-AppCheck',
  );
  res.setHeader('Access-Control-Max-Age', '3600');
}

function sendJson(res: http.ServerResponse, statusCode: number, body: unknown): void {
  setCorsHeaders(res);
  res.statusCode = statusCode;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.end(JSON.stringify(body));
}

function readJsonBody(req: http.IncomingMessage): Promise<Record<string, unknown>> {
  return new Promise((resolve, reject) => {
    let totalBytes = 0;
    const chunks: Buffer[] = [];
    req.on('data', (chunk: Buffer) => {
      totalBytes += chunk.length;
      if (totalBytes > MAX_BODY_BYTES) {
        reject(new HttpsError('invalid-argument', 'Request payload is too large.'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (chunks.length === 0) {
        resolve({});
        return;
      }
      try {
        const parsed = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
          resolve(parsed as Record<string, unknown>);
        } else {
          reject(new HttpsError('invalid-argument', 'Request body must be a JSON object.'));
        }
      } catch {
        reject(new HttpsError('invalid-argument', 'Malformed JSON body.'));
      }
    });
    req.on('error', reject);
  });
}

export interface CallableLike {
  run: (request: {
    data: unknown;
    auth?: { uid: string; token: Record<string, unknown> };
    rawRequest: http.IncomingMessage;
  }) => Promise<unknown>;
}

export function createSmartUmcServer(options: {
  projectId: string;
  callables: Record<string, CallableLike>;
  verifyIdToken: (token: string) => Promise<{ uid: string; [key: string]: unknown }>;
}): http.Server {
  const { projectId, callables, verifyIdToken } = options;

  return http.createServer(async (req, res) => {
    setCorsHeaders(res);

    if (req.method === 'OPTIONS') {
      res.statusCode = 204;
      res.end();
      return;
    }

    const rawUrl = req.url ?? '/';
    const pathname = rawUrl.split('?')[0].replace(/\/+$/, '') || '/';

    if (req.method === 'GET' && (pathname === '/' || pathname === '/health')) {
      sendJson(res, 200, {
        ok: true,
        projectId,
        functions: Object.keys(callables).length,
      });
      return;
    }

    if (req.method !== 'POST') {
      sendJson(res, 405, {
        error: { status: 'INVALID_ARGUMENT', message: 'Only POST callable requests are supported.' },
      });
      return;
    }

    const segments = pathname.split('/').filter(Boolean);
    const fnName = segments[segments.length - 1] ?? '';
    if (!fnName || !Object.prototype.hasOwnProperty.call(callables, fnName)) {
      sendJson(res, 404, {
        error: { status: 'NOT_FOUND', message: `Callable "${fnName}" was not found.` },
      });
      return;
    }

    try {
      const body = await readJsonBody(req);
      const data = Object.prototype.hasOwnProperty.call(body, 'data') ? body.data : body;

      let authContext: { uid: string; token: Record<string, unknown> } | undefined;
      const authHeader = req.headers.authorization;
      if (typeof authHeader === 'string' && authHeader.toLowerCase().startsWith('bearer ')) {
        const idToken = authHeader.slice(7).trim();
        if (idToken.length > 0) {
          try {
            const decoded = await verifyIdToken(idToken);
            authContext = {
              uid: decoded.uid,
              token: decoded as Record<string, unknown>,
            };
          } catch {
            sendJson(res, 401, {
              error: { status: 'UNAUTHENTICATED', message: 'Invalid or expired Firebase Auth token.' },
            });
            return;
          }
        }
      }

      const callable = callables[fnName];
      const result = await callable.run({
        data,
        auth: authContext,
        rawRequest: req,
      });
      sendJson(res, 200, { result: result ?? null });
    } catch (error) {
      if (error instanceof HttpsError) {
        const mapped = HTTP_STATUS_BY_CODE[error.code] ?? { http: 500, status: 'INTERNAL' };
        sendJson(res, mapped.http, {
          error: {
            status: mapped.status,
            message: error.message,
            ...(error.details !== undefined ? { details: error.details } : {}),
          },
        });
        return;
      }
      console.error(`[SmartUMC API] Unexpected error in ${fnName}:`, error);
      sendJson(res, 500, {
        error: { status: 'INTERNAL', message: 'An unexpected backend error occurred.' },
      });
    }
  });
}

if (require.main === module) {
  const functionsDir = path.resolve(__dirname, '..');
  ensureQrSigningSecret(functionsDir);
  const serviceAccount = loadServiceAccount(functionsDir);
  const projectId =
    (serviceAccount as { project_id?: string }).project_id ??
    serviceAccount.projectId ??
    process.env.GCLOUD_PROJECT ??
    'smartumc-2cdc4';

  if (getApps().length === 0) {
    initializeApp({
      credential: cert(serviceAccount),
      projectId,
    });
  }

  // Load all 28 exported callables AFTER Admin SDK initialization with real credentials.
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  const exported = require('./index') as Record<string, unknown>;
  const callables: Record<string, CallableLike> = {};
  for (const [name, fn] of Object.entries(exported)) {
    if (fn && typeof (fn as CallableLike).run === 'function') {
      callables[name] = fn as CallableLike;
    }
  }

  const auth = getAuth();
  const port = Number(process.env.PORT || 8787);
  const host = process.env.HOST || '0.0.0.0';
  const server = createSmartUmcServer({
    projectId,
    callables,
    verifyIdToken: (token) => auth.verifyIdToken(token),
  });

  server.listen(port, host, () => {
    console.log(
      `SmartUMC API server ready on http://127.0.0.1:${port} -> Firebase project "${projectId}" (${Object.keys(callables).length} functions).`,
    );
  });
}
