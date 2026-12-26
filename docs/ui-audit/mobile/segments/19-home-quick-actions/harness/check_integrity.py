"""Run from the Bonde-Mobile repository root after this batch is recorded."""
from pathlib import Path
import collections
import hashlib
import json
import re
import subprocess

root = Path('docs/ui-audit/mobile')
batch = root / 'segments/19-home-quick-actions'
read = lambda p: json.loads(p.read_text())
sha = lambda data: hashlib.sha256(data).hexdigest()
digest = lambda data: sha(json.dumps(data, sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode())
audit = read(root / 'audit.json')
prior = json.loads(subprocess.check_output(['git', 'show', 'f6faf4f:docs/ui-audit/mobile/audit.json']))['findings']
assert len(prior) == 434 and audit['findings'][:434] == prior
assert len(audit['findings']) == 436 and len({f['id'] for f in audit['findings']}) == 436
assert [f['id'] for f in audit['findings'][-2:]] == ['HOM-029', 'HOM-030']
print('PASS all434 prior canonical finding objects preserved;436 unique records')
groups = read(root / 'fix-groups.json')
assert groups['source_finding_count'] == 436
assert groups['findings_sha256'] == digest(audit['findings'])
assert groups['previous_434_findings_sha256'] == digest(prior)
for key, field in [('segment_counts', 'segment'), ('classification_counts', 'classification')]:
    assert groups[key] == dict(collections.Counter(f[field] for f in audit['findings']))
assert set(groups['finding_batch_map']) == {f['id'] for f in audit['findings']}
for item in groups['batches']:
    assert item['finding_count'] == len(item['finding_ids'])
    for finding in item['finding_ids']:
        assert groups['finding_batch_map'][finding] == item['id']
for finding in ['HOM-029', 'HOM-030']:
    assert groups['finding_batch_map'][finding] == 'F25'
plan = read(root / 'segment-plan.json')
assert plan['total_record_count'] == 436 and plan['original_record_count'] == 387
assert sum(len(s['finding_ids']) for s in plan['sequence']) == 436
home = next(s for s in plan['sequence'] if s['segment'] == 'Home')
assert len(home['finding_ids']) == 30 and home['status'] == 'parts1_2_implemented_remaining_parts_pending'
print('PASS dependency mapping,counts/hashes;Home30;later parts pending')
review = read(batch / 'review.json')
for path, expected in review['source_files'].items():
    assert sha(Path(path).read_bytes()) == expected, path
# Snapshots preserve exact source bodies; only local imports are relocated.
archives = {
    'home_screen_before.dart': 'lib/features/home/presentation/home_screen.dart',
    'home_action_owner_before.dart': 'lib/features/home/presentation/home_action_owner.dart',
    'home_quick_actions_before.dart': 'lib/features/home/presentation/widgets/home_quick_actions.dart',
}
for archive, source in archives.items():
    original = subprocess.check_output(['git', 'show', 'f6faf4f:' + source], text=True)
    def relocate(match):
        value = match.group(1)
        if value in ['home_action_owner.dart', 'widgets/home_quick_actions.dart', 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart']:
            return "import '" + ('home_action_owner_before.dart' if value.startswith('home_action') else 'home_quick_actions_before.dart') + "';"
        if value.startswith('package:') or value.startswith('dart:'):
            return match.group(0)
        target = (Path(source).parent / value).resolve().relative_to(Path('lib').resolve())
        return "import 'package:bonde/" + str(target) + "';"
    expected = re.sub(r"import '([^']+)';", relocate, original)
    assert (batch / 'harness' / archive).read_text() == expected, archive
for source in ['lib/core/router/app_router.dart', 'lib/core/widgets/bonde_balance_card.dart']:
    assert Path(source).read_bytes() == subprocess.check_output(['git', 'show', 'f6faf4f:' + source])
for directory in ['lib/features/finance', 'lib/features/passcode', 'lib/features/wallet', 'lib/features/chats']:
    assert not subprocess.check_output(['git', 'diff', 'f6faf4f', '--', directory])
print('PASS source hashes,three exact relocated baseline archives,unchanged financial/chat implementation')
manifest = read(batch / 'capture-manifest.json')['sha256']
assert len(manifest) == 140
for path, expected in manifest.items():
    assert sha((batch / path).read_bytes()) == expected, path
for phase in ['before', 'after']:
    assert len(list((batch / phase).glob('*.png'))) == 68
    assert '+35: All tests passed!' in (batch / (phase + '-captures.log')).read_text()
for name, count in [('focused', 90), ('router', 73), ('baseline-repro', 3)]:
    assert f'+{count}: All tests passed!' in (batch / (name + '.log')).read_text()
assert '+909 ~2: All tests passed!' in (batch / 'regression.log').read_text()
assert 'No issues found!' in (batch / 'analysis.log').read_text()
assert '✓ Built' in (batch / 'app-build.log').read_text()
print('PASS136 original screenshots,four contact sheets,both35-case matrices,regression,analyzer and APK')
assert subprocess.check_output(['git', 'branch', '--show-current'], text=True).strip() == 'feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git', 'rev-parse', 'main'], text=True).strip() == '3c33f75735a644d705025d977ffd6fc90c59d38a'
subprocess.run(['git', 'diff', 'f6faf4f', '--check'], check=True)
print('PASS existing branch,unchanged main and whitespace checks')
