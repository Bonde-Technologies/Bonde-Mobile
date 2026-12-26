"""Run from the Bonde-Mobile repository root after recording the review."""
from pathlib import Path
import collections
import hashlib
import json
import re
import subprocess

root = Path('docs/ui-audit/mobile')
batch = root / 'segments/20-home-complete'
read = lambda p: json.loads(p.read_text())
sha = lambda b: hashlib.sha256(b).hexdigest()
digest = lambda data: sha(json.dumps(data, sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode())
audit = read(root / 'audit.json')
prior = json.loads(subprocess.check_output(['git', 'show', 'fb26ff4:docs/ui-audit/mobile/audit.json']))['findings']
assert len(prior) == 436 and audit['findings'][:436] == prior
assert len(audit['findings']) == 438 and len({f['id'] for f in audit['findings']}) == 438
assert [f['id'] for f in audit['findings'][-2:]] == ['HOM-031', 'HOM-032']
assert 'HOM-033' not in {f['id'] for f in audit['findings']}
print('PASS all436 prior canonical finding objects preserved;438 unique records;disproved inset diagnosis excluded')
groups = read(root / 'fix-groups.json')
assert groups['source_finding_count'] == 438
assert groups['findings_sha256'] == digest(audit['findings'])
assert groups['previous_436_findings_sha256'] == digest(prior)
for key, field in [('segment_counts', 'segment'), ('classification_counts', 'classification')]:
    assert groups[key] == dict(collections.Counter(f[field] for f in audit['findings']))
assert set(groups['finding_batch_map']) == {f['id'] for f in audit['findings']}
for item in groups['batches']:
    assert item['finding_count'] == len(item['finding_ids'])
    for finding in item['finding_ids']:
        assert groups['finding_batch_map'][finding] == item['id']
plan = read(root / 'segment-plan.json')
assert plan['total_record_count'] == 438 and plan['original_record_count'] == 387
assert sum(len(s['finding_ids']) for s in plan['sequence']) == 438
home = next(s for s in plan['sequence'] if s['segment'] == 'Home')
assert len(home['finding_ids']) == 32 and home['remaining_scope_ids'] == []
assert home['status'] == 'implemented_pending_visual_native_live_review_with_data_exceptions'
assert home['upstream_data_exceptions_ids'] == ['HOM-007', 'HOM-021']
ai = next(s for s in plan['sequence'] if s['segment'] == 'AI')
assert ai['status'] == 'not_started' and len(ai['finding_ids']) == 35
assert audit['all_findings_resolved'] is False
print('PASS dependency/count/hash agreement;Home32 consolidated;two upstream exceptions;AI35 not started')
review = read(batch / 'review.json')
for path, expected in review['source_files'].items():
    assert sha(Path(path).read_bytes()) == expected, path
archives = {
    'home_screen_before.dart': 'lib/features/home/presentation/home_screen.dart',
    'bottom_nav_before.dart': 'lib/core/widgets/bonde_bottom_nav_bar.dart',
    'app_router_before.dart': 'lib/core/router/app_router.dart',
    'section_header_before.dart': 'lib/features/home/presentation/widgets/home_section_header.dart',
    'chat_screen_before.dart': 'lib/features/chats/presentation/chat_screen.dart',
}
for archive, source in archives.items():
    original = subprocess.check_output(['git', 'show', 'fb26ff4:' + source], text=True)
    def relocate(match):
        value = match.group(1)
        if value.startswith('dart:'):
            return match.group(0)
        target = value if value.startswith('package:') else 'package:bonde/' + str((Path(source).parent / value).resolve().relative_to(Path('lib').resolve()))
        redirects = {}
        if archive == 'app_router_before.dart':
            redirects = {'package:bonde/features/home/presentation/home_screen.dart': 'home_screen_before.dart', 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart': 'bottom_nav_before.dart'}
        if archive == 'home_screen_before.dart':
            redirects = {'package:bonde/features/home/presentation/widgets/home_section_header.dart': 'section_header_before.dart'}
        return "import '" + redirects.get(target, target) + "';"
    expected = re.sub(r"import '([^']+)';", relocate, original)
    assert (batch / 'harness' / archive).read_text() == expected, archive
for source in ['lib/core/widgets/bonde_insight_overlay.dart', 'lib/core/widgets/bonde_talk_card.dart', 'lib/core/widgets/bonde_insight_header.dart', 'lib/core/widgets/bonde_chat_input_box.dart', 'lib/core/widgets/bonde_transaction_card.dart', 'lib/core/widgets/bonde_transaction_tile.dart', 'lib/core/widgets/bonde_balance_card.dart', 'lib/features/home/presentation/home_action_owner.dart', 'lib/features/home/presentation/home_cubit.dart']:
    assert Path(source).read_bytes() == subprocess.check_output(['git', 'show', 'fb26ff4:' + source]), source
for directory in ['lib/features/finance', 'lib/features/passcode', 'lib/features/biometrics', 'lib/features/auth']:
    assert not subprocess.check_output(['git', 'diff', 'fb26ff4', '--', directory])
print('PASS current source hashes,five exact import-relocated archives,unchanged shared AI/Wallet cards and financial/auth implementations')
manifest = read(batch / 'capture-manifest.json')['sha256']
assert len(manifest) == 297
for path, expected in manifest.items():
    assert sha((batch / path).read_bytes()) == expected, path
for phase in ['before', 'after']:
    assert len(list((batch / phase).glob('*.png'))) == 146
    assert '+54: All tests passed!' in (batch / (phase + '-captures.log')).read_text()
assert '+4: All tests passed!' in (batch / 'baseline-repro.log').read_text()
assert 'All tests passed!' in (batch / 'focused.log').read_text()
assert re.search(r'\+\d+ ~2: All tests passed!', (batch / 'regression.log').read_text())
assert 'No issues found!' in (batch / 'analysis.log').read_text()
assert '✓ Built' in (batch / 'app-build.log').read_text()
print('PASS292 original full-screen captures,five contact sheets,54-case phases,regression,analyzer and APK')
assert subprocess.check_output(['git', 'branch', '--show-current'], text=True).strip() == 'feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git', 'rev-parse', 'main'], text=True).strip() == '3c33f75735a644d705025d977ffd6fc90c59d38a'
subprocess.run(['git', 'diff', 'fb26ff4', '--check'], check=True)
print('PASS existing feature branch,unchanged main and whitespace')
