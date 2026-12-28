from pathlib import Path
from collections import Counter
import hashlib,json,subprocess,re
b=Path(__file__).resolve().parent;r=b.parents[4]
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
canon=lambda o:hashlib.sha256(json.dumps(o,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
def git(*args,cwd=r):return subprocess.check_output(['git',*args],cwd=cwd,text=True).strip()
review=json.loads((b/'review.json').read_text());base=json.loads((b/'baseline.json').read_text());a=json.loads((r/'docs/ui-audit/mobile/audit.json').read_text());f=json.loads((r/'docs/ui-audit/mobile/fix-groups.json').read_text());plan=json.loads((r/'docs/ui-audit/mobile/segment-plan.json').read_text())
old=json.loads(git('show','a5b59e2:docs/ui-audit/mobile/audit.json'));assert len(old['findings'])==481 and a['findings'][:481]==old['findings'];assert len(a['findings'])==484
assert f['source_finding_count']==plan['total_record_count']==484;assert f['findings_sha256']==canon(a['findings']);assert f['previous_481_findings_sha256']==canon(old['findings']);assert f['current_finding_progress']==a['segment_remediation']['finding_progress'];assert f['segment_counts']==dict(Counter(x['segment'] for x in a['findings']));assert f['classification_counts']==dict(Counter(x['classification'] for x in a['findings']))
for lane in f['evidence_lanes']:assert lane['count']==sum(f['classification_counts'].get(c,0) for c in lane['classifications'])
assert len({x['id'] for x in a['findings']})==484
for id in ['CARD-044','CARD-045','CARD-046']:assert f['finding_batch_map'][id]=='F39'
for file,h in review['harness_sha256'].items():assert sha(b/file)==h,file
for file,h in review['source_sha256'].items():assert sha(r/file)==h,file
for file,h in review['reference_sha256'].items():assert sha(b/'reference'/file)==h,file
for file,h in base['original_sha256'].items():assert hashlib.sha256(subprocess.check_output(['git','show','a5b59e2:'+file],cwd=r)).hexdigest()==h
for file,h in base['archive_sha256'].items():assert sha(b/file)==h
import os
for file in ['lib/features/finance/secure_card_screen.dart','lib/features/cards/presentation/card_details_screen.dart']:
 orig=subprocess.check_output(['git','show','a5b59e2:'+file],cwd=r,text=True)
 dest=b/'harness/before'/file
 def relocate(m):
  if m[1].startswith(('package:','dart:')):return m[0]
  target=(r/file).parent.joinpath(m[1]).resolve().relative_to(r/'lib')
  url=os.path.relpath(b/'harness/before/lib'/target,dest.parent) if str(target)=='features/finance/secure_card_screen.dart' else 'package:bonde/'+str(target)
  return "import '"+url+"';"
 normalized=re.sub(r"import '([^']+)';",relocate,orig)
 assert dest.read_text()==normalized,file
m=json.loads((b/'capture-manifest.json').read_text());records=m['records'];counts=Counter(x['phase'] for x in records);assert counts=={'before':165,'after':165},counts
from PIL import Image
for x in records:assert sha(b/x['path'])==x['sha256'] and list(Image.open(b/x['path']).size)==x['dimensions']
assert {Path(x['path']).name for x in records if x['phase']=='before'}=={Path(x['path']).name for x in records if x['phase']=='after'}
for key in ['new-regressions','before-captures','after-captures','affected-tests','before-return-assets','after-return-assets']:
 log=(b/'checks'/f'{key}.log').read_text();assert 'All tests passed!' in log and 'Some tests failed' not in log,key
log=(b/'checks/baseline-regressions.log').read_text();assert '+0 -4:' in log and 'Compilation failed' not in log and 'Failed to load' not in log
assert 'No issues found!' in (b/'checks/analysis.log').read_text();assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(review['development_apk']['path']);assert sha(apk)==review['development_apk']['sha256'];assert all(apk.stat().st_mtime>=(r/p).stat().st_mtime for p in review['source_sha256'] if p.startswith('lib/'))
for link in re.findall(r'(?:href|src)="([^"]+)"',(b/'review.html').read_text()):
 if not link.startswith(('https:','#')):assert (b/link).exists(),link
assert git('branch','--show-current')=='feat/mobile-figma-ui-remediation';assert git('rev-parse','main')=='3c33f75735a644d705025d977ffd6fc90c59d38a'
web=r.parent/'Bonde-Web';assert git('branch','--show-current',cwd=web)=='feat/mobile-figma-ui-remediation';assert git('rev-parse','HEAD',cwd=web).startswith('f707001');assert git('status','--porcelain',cwd=web)=='';assert git('rev-parse','main',cwd=web)=='1f95676917ce7ddb4ab2cca786e771571a756757'
assert all(not x.startswith(('ios/','android/','pubspec')) for x in git('diff','--name-only','a5b59e2').splitlines())
assert next(x for x in a['remediation_review']['coverage_gates'] if x['id']=='C02')['status'].startswith('partial');assert a['remediation_review']['full_mobile_signoff'] in [False,'pending']
print('PASS:484 unique findings;481 earlier objects exact;progress/count/hash consistency;330 full-view captures;source/archive/reference/APK hashes;check logs;gallery links;branch/main/website/native/dependency boundaries. No release signing or deployment performed.')
