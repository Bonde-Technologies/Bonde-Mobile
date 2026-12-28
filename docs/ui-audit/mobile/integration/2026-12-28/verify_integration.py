"""Verify current mobile integration without rewriting the frozen visual audit."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
BASELINE = '573d9a63'


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT, text=True).strip()


def read(path):
    return json.loads(path.read_text())


def digest(data):
    return hashlib.sha256(data).hexdigest()


proof = read(HERE / 'verification.json')
for name, expected in proof['evidence_sha256'].items():
    assert digest((ROOT / name).read_bytes()) == expected, name
assert proof['signing'] == proof['deployment'] == 'deferred'
assert proof['github_actions'] == 'suspended_user_authorized_local_checks'
assert not git('diff', BASELINE, '--', 'lib', 'assets', 'android', 'ios',
               'pubspec.yaml', 'pubspec.lock', 'scripts', 'package.json')
assert set(git('diff', '--name-only', BASELINE, '--', '.github').splitlines()) == {'.github/workflows/ci.yml'}
old_workflow = git('show', BASELINE + ':.github/workflows/ci.yml')
new_workflow = (ROOT / '.github/workflows/ci.yml').read_text().strip()
assert new_workflow == old_workflow.replace('a completed passcode calls the validate endpoint', 'one verified PIN is delivered once')
changed_tests = set(git('diff', '--name-only', BASELINE, '--', 'test').splitlines())
assert changed_tests == {'test/helpers/avatar_fixture.dart'}
old = git('show', BASELINE + ':test/helpers/avatar_fixture.dart').splitlines()
new = (ROOT / 'test/helpers/avatar_fixture.dart').read_text().splitlines()
assert sorted(x for x in old if x.startswith('import ')) == sorted(x for x in new if x.startswith('import '))
assert [x for x in old if x.strip() and not x.startswith('import ')] == [x for x in new if x.strip() and not x.startswith('import ')]
# The old verifier pins the website HEAD and checklist to their December27 snapshot.
# Check its immutable evidence here, preserving the original manifest and checker.
density = ROOT / 'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density'
historical = read(density / 'verification.json')
mutable_history = {'docs/ui-audit/mobile/remaining-mobile-checklist.md', '.github/workflows/ci.yml'}
for bucket in ['artifact_sha256', 'baseline_image_sha256']:
    for name, expected in historical[bucket].items():
        data = subprocess.check_output(['git', 'show', BASELINE + ':' + name], cwd=ROOT) if name in mutable_history else (ROOT / name).read_bytes()
        assert digest(data) == expected, name
for name, expected in read(density / 'current-source.json').items():
    assert digest((ROOT / name).read_bytes()) == expected, name
baseline_audit = json.loads(git('show', BASELINE + ':docs/ui-audit/mobile/audit.json'))
audit = read(ROOT / 'docs/ui-audit/mobile/audit.json')
assert audit['findings'] == baseline_audit['findings'] and len(audit['findings']) == 499
checklist = (ROOT / 'docs/ui-audit/mobile/remaining-mobile-checklist.md').read_text()
for prefix, count in [('APP', 14), ('FGR', 8)]:
    assert len(re.findall(r'^- \[x\] \*\*' + prefix + '-', checklist, re.M)) == count
for prefix, count in [('VAL', 6), ('DEF', 3)]:
    assert len(re.findall(r'^- \[ \] \*\*' + prefix + '-', checklist, re.M)) == count
assert '- [x] **DENS-001' in checklist
for name in ['analyze', 'flutter-tests', 'session-override-tests', 'unsigned-bundle']:
    assert (HERE / (name + '.exit')).read_text().strip() == '0', name
assert 'No issues found!' in (HERE / 'analyze.log').read_text()
assert 'All tests passed!' in (HERE / 'flutter-tests.log').read_text()
assert 'All tests passed!' in (HERE / 'session-override-tests.log').read_text()
assert '# pass 26' in (HERE / 'tooling-tests.log').read_text()
assert '# fail 0' in (HERE / 'tooling-tests.log').read_text()
assert git('-C', '../Bonde-Web', 'rev-parse', 'HEAD') == proof['website_head_at_integration']
assert not git('-C', '../Bonde-Web', 'status', '--porcelain')
print('Verified mobile integration: analysis, complete Flutter suite, session override,26 tooling tests and unsigned bundle passed; application/native source and499 historical findings preserved; signing/deployment deferred.')
