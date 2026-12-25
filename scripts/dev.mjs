/**
 * One-command SmartUMC live dev launcher (`npm run dev`):
 * 1. Builds & starts the SmartUMC Real-Firebase Node Callable API server
 *    connected directly to Firebase Console (`smartumc-2cdc4`).
 * 2. Waits until `/health` responds OK.
 * 3. Launches the Admin & Lecturer Web Portal in Chrome wired to real Firebase.
 */
import { spawn, spawnSync } from 'node:child_process';
import process from 'node:process';

const PORT = Number(process.env.SMARTUMC_API_PORT || 8787);
const API_URL = `http://127.0.0.1:${PORT}`;
const isWin = process.platform === 'win32';
const npmCmd = isWin ? 'npm.cmd' : 'npm';
const flutterCmd = isWin ? 'flutter.bat' : 'flutter';

console.log('[SmartUMC] Building trusted backend handlers...');
const build = spawnSync(npmCmd, ['--prefix', 'functions', 'run', 'build'], {
  stdio: 'inherit',
  shell: isWin,
});
if (build.status !== 0) {
  process.exit(build.status ?? 1);
}

console.log(`[SmartUMC] Starting real-Firebase API server on ${API_URL}...`);
const apiProc = spawn(process.execPath, ['functions/lib/server.js'], {
  stdio: 'inherit',
  env: { ...process.env, PORT: String(PORT) },
});

async function waitForHealth(timeoutMs = 15000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    if (apiProc.exitCode !== null) {
      throw new Error(`API server exited early with code ${apiProc.exitCode}.`);
    }
    try {
      const res = await fetch(`${API_URL}/health`);
      if (res.ok) return await res.json();
    } catch {
      // Retry until ready.
    }
    await new Promise((r) => setTimeout(r, 300));
  }
  throw new Error('Timed out waiting for SmartUMC API server health check.');
}

function shutdown(code = 0) {
  if (!apiProc.killed) {
    apiProc.kill();
  }
  process.exit(code);
}

process.on('SIGINT', () => shutdown(0));
process.on('SIGTERM', () => shutdown(0));

try {
  const health = await waitForHealth();
  console.log(
    `[SmartUMC] Connected to real Firebase project "${health.projectId}" (${health.functions} functions). Launching Chrome...`,
  );

  const webProc = spawn(
    flutterCmd,
    [
      'run',
      '-d',
      'chrome',
      `--dart-define=SMARTUMC_API_BASE_URL=${API_URL}`,
    ],
    {
      stdio: 'inherit',
      shell: isWin,
    },
  );

  webProc.on('exit', (code) => shutdown(code ?? 0));
} catch (error) {
  console.error('[SmartUMC] Failed to start:', error.message);
  shutdown(1);
}
