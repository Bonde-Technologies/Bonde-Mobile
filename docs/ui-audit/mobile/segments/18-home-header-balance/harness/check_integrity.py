"""Run from the Bonde-Mobile repository root."""
from pathlib import Path
import collections
import hashlib
import json
import subprocess

root=Path('docs/ui-audit/mobile');batch=root/'segments/18-home-header-balance'
read=lambda p:json.loads(p.read_text())
digest=lambda value:hashlib.sha256(json.dumps(value,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
audit=read(root/'audit.json');prior=json.loads(subprocess.check_output(['git','show','408de06:docs/ui-audit/mobile/audit.json']))['findings']
assert len(prior)==432 and audit['findings'][:432]==prior
assert len(audit['findings'])==434 and len({f['id'] for f in audit['findings']})==434
assert [f['id'] for f in audit['findings'][-2:]]==['HOM-027','HOM-028']
print('PASS all432 previous canonical finding objects preserved;434 unique records')
groups=read(root/'fix-groups.json')
assert groups['findings_sha256']==digest(audit['findings'])
assert groups['previous_432_findings_sha256']==digest(prior)
assert groups['source_finding_count']==434
for key,field in [('segment_counts','segment'),('classification_counts','classification')]:assert groups[key]==dict(collections.Counter(f[field] for f in audit['findings']))
assert set(groups['finding_batch_map'])=={f['id'] for f in audit['findings']}
for item in groups['batches']:
 assert item['finding_count']==len(item['finding_ids'])
 for finding in item['finding_ids']:assert groups['finding_batch_map'][finding]==item['id']
plan=read(root/'segment-plan.json');assert plan['total_record_count']==434 and plan['original_record_count']==387
assert sum(len(s['finding_ids']) for s in plan['sequence'])==434
home=next(s for s in plan['sequence'] if s['segment']=='Home');assert len(home['finding_ids'])==28 and home['status']=='part1_implemented_remaining_parts_pending'
print('PASS dependency mapping,count/hash agreement;Home28;later parts pending')
review=read(batch/'review.json')
for path,hash_value in review['source_files'].items():assert hashlib.sha256(Path(path).read_bytes()).hexdigest()==hash_value,path
wallet='lib/core/widgets/bonde_balance_card.dart';assert Path(wallet).read_bytes()==subprocess.check_output(['git','show','408de06:'+wallet])
manifest=read(batch/'capture-manifest.json')['sha256'];assert len(manifest)==366
for path,hash_value in manifest.items():assert hashlib.sha256((batch/path).read_bytes()).hexdigest()==hash_value,path
for phase in ['before','after']:
 assert len(list((batch/phase).glob('*.png')))==181
 assert '+93: All tests passed!' in (batch/f'{phase}-captures.log').read_text()
print('PASS source hashes,unchanged Wallet card,362 screenshots,4 contact sheets and both93-case matrices')
for name in ['regression','focused','baseline-repro']:assert 'All tests passed!' in (batch/f'{name}.log').read_text()
assert 'No issues found!' in (batch/'analysis.log').read_text();assert '✓ Built' in (batch/'app-build.log').read_text()
assert subprocess.check_output(['git','branch','--show-current'],text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
subprocess.run(['git','diff','408de06','--check'],check=True)
print('PASS regression,analyzer,normal Android build,branch/main and whitespace checks')
