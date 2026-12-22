import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('../bonde.sh', import.meta.url));
function run(args, overrides = {}) {
  const env = { ...process.env };
  for (const key of ['API_URL', 'SOCKET_URL', 'SUPABASE_URL']) delete env[key];
  return spawnSync('bash', [script, ...args], {
    env: { ...env, ...overrides }, encoding: 'utf8',
  });
}
for (const command of ['build:apk', 'build:appbundle', 'build:ios', 'build:ipa', 'build:ios-simulator', 'run']) {
  test(`${command} uses the same public backend on both configuration paths`, () => {
    const result = run([command, 'prod', '--dry-run']);
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.stdout, /API_URL=https:\/\/api\.usebonde\.com\/api flutter/);
    assert.match(result.stdout, /--dart-define=API_URL=https:\/\/api\.usebonde\.com\/api/);
    assert.match(result.stdout, /--flavor prod --dart-define=.*--dart-define=APP_ENV=prod/);
  });
}
test('dev accepts an explicit local API and forwards device arguments safely', () => {
  const result = run(['run', 'dev', '--dry-run', '-d', 'phone with spaces'], { API_URL: 'http://192.168.1.2:3001/api/' });
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.stdout, /API_URL=http:\/\/192\.168\.1\.2:3001\/api/);
  assert.match(result.stdout, /--dart-define=APP_ENV=dev/);
  assert.match(result.stdout, /-d phone\\ with\\ spaces/);
});
test('prod rejects HTTP and all builds reject a missing API prefix', () => {
  assert.notEqual(run(['build:ipa', 'prod', '--dry-run'], { API_URL: 'http://localhost:3001/api' }).status, 0);
  assert.notEqual(run(['build:ios', 'dev', '--dry-run'], { API_URL: 'https://api.usebonde.com' }).status, 0);
});
test('release-only outputs reject debug builds', () => {
  for (const command of ['build:ipa', 'build:appbundle']) {
    assert.notEqual(run([command, 'prod', '--debug', '--dry-run']).status, 0);
  }
});
test('Linux fails iOS builds clearly before attempting Flutter', { skip: process.platform !== 'linux' }, () => {
  const result = run(['build:ipa', 'prod']);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /iOS builds require macOS with Xcode/);
});
