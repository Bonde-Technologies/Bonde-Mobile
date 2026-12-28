"""Run from the Bonde-Mobile repository root after generating review evidence."""
import collections
import hashlib
import json
from pathlib import Path
import subprocess

root = Path('docs/ui-audit/mobile')
batch = root / 'segments/17-unified-banking-details'
read = lambda path: json.loads(path.read_text())
digest = lambda value: hashlib.sha256(json.dumps(value, sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode()).hexdigest()
audit = read(root / 'audit.json')
prior = json.loads(subprocess.check_output(['git', 'show', '18233ef:docs/ui-audit/mobile/audit.json']))['findings']
assert len(prior) == 431 and audit['findings'][:431] == prior
assert len(audit['findings']) == 432
assert audit['findings'][-1]['id'] == 'KYC-022'
assert len({f['id'] for f in audit['findings']}) == 432
print('PASS all431 previous canonical finding objects preserved;432 unique records')
groups = read(root / 'fix-groups.json')
assert groups['findings_sha256'] == digest(audit['findings'])
assert groups['previous_431_findings_sha256'] == digest(prior)
assert groups['source_finding_count'] == 432
for key, field in [('segment_counts', 'segment'), ('classification_counts', 'classification')]:
    assert groups[key] == dict(collections.Counter(f[field] for f in audit['findings']))
assert set(groups['finding_batch_map']) == {f['id'] for f in audit['findings']}
for item in groups['batches']:
    assert item['finding_count'] == len(item['finding_ids'])
    for finding in item['finding_ids']:
        assert groups['finding_batch_map'][finding] == item['id']
plan = read(root / 'segment-plan.json')
assert plan['total_record_count'] == 432 and plan['original_record_count'] == 387
assert sum(len(s['finding_ids']) for s in plan['sequence']) == 432
assert len(next(s for s in plan['sequence'] if s['segment'] == 'KYC')['finding_ids']) == 22
assert next(s for s in plan['sequence'] if s['segment'] == 'Home')['status'] == 'not_started'
print('PASS dependency mapping,count/hash agreement;KYC22;Home not started')
review = read(batch / 'review.json')
for path, digest in review['source_files'].items():
    assert hashlib.sha256(Path(path).read_bytes()).hexdigest() == digest, path
manifest = read(batch / 'capture-manifest.json')['sha256']
assert len(manifest) == 136
for path, digest in manifest.items():
    assert hashlib.sha256((batch / path).read_bytes()).hexdigest() == digest, path
for phase in ['before', 'after']:
    assert len(list((batch / phase).glob('*.png'))) == 66
    assert '+33: All tests passed!' in (batch / f'{phase}-captures.log').read_text()
print('PASS source hashes,132 original screenshots,4 contact sheets and both33-case matrices')
assert 'All tests passed!' in (batch / 'regression.log').read_text()
assert 'No issues found!' in (batch / 'analysis.log').read_text()
assert '✓ Built' in (batch / 'app-build.log').read_text()
assert subprocess.check_output(['git', 'branch', '--show-current'], text=True).strip() == 'feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git', 'rev-parse', 'main'], text=True).strip() == '3c33f75735a644d705025d977ffd6fc90c59d38a'
subprocess.run(['git', 'diff', '18233ef', '--check'], check=True)
print('PASS regression,analyzer,normal Android build,branch/main and whitespace checks')
