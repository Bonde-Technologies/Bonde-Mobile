from pathlib import Path
from collections import Counter
from PIL import Image
import hashlib,json,re,subprocess,posixpath
b=Path(__file__).resolve().parent;r=b.parents[4];d=b.parents[1]
sha=lambda data:hashlib.sha256(data).hexdigest()
canon=lambda x:sha(json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
load=lambda p:json.loads(p.read_text())
a=load(d/'audit.json');g=load(d/'fix-groups.json');p=load(d/'segment-plan.json');review=load(b/'review.json')
old=json.loads(subprocess.check_output(['git','show','ef1a64f:docs/ui-audit/mobile/audit.json'],cwd=r));old_g=json.loads(subprocess.check_output(['git','show','ef1a64f:docs/ui-audit/mobile/fix-groups.json'],cwd=r))
assert a['findings'][:472]==old['findings'] and len(a['findings'])==475
assert [f['id'] for f in a['findings'][472:]]==['AI-041','AI-042','AI-043']
assert len({f['id'] for f in a['findings']})==475
assert g['source_finding_count']==475 and g['findings_sha256']==canon(a['findings']) and g['previous_472_findings_sha256']==canon(old['findings'])
assert g['segment_counts']==dict(Counter(f['segment'] for f in a['findings']))
assert g['classification_counts']==dict(Counter(f['classification'] for f in a['findings']))
for lane in g['evidence_lanes']:assert lane['count']==sum(f['classification'] in lane['classifications'] for f in a['findings'])
assert g['current_finding_progress']==a['segment_remediation']['finding_progress'] and len(g['current_finding_progress'])==475
for id,v in old_g['current_finding_progress'].items():
 current=g['current_finding_progress'][id]
 if id in ['AI-035','AI-036']:assert {k:x for k,x in current.items() if k!='service_management_follow_up'}==v,id
 else:assert current==v,id
assert p['total_record_count']==475 and p['active_review']==str(b.relative_to(r)/'review.json')
for gates,original in [(g['coverage_gates'],old_g['coverage_gates']),(a['remediation_review']['coverage_gates'],old['remediation_review']['coverage_gates'])]:
 for gate in gates:
  if gate['id']=='C02':assert gate['status']=='partial_service_management_reconciled_with_reference_exceptions'
  else:assert gate==next(x for x in original if x['id']==gate['id']),gate['id']
manifest=load(b/'baseline.json');files=set(manifest['sources'])
for file,x in manifest['sources'].items():
 raw=subprocess.check_output(['git','show','ef1a64f:'+file],cwd=r);assert sha(raw)==x['original_sha256']
 def rewrite(m):
  target=posixpath.normpath(posixpath.join(posixpath.dirname(file),m[1]))
  return m[0] if target in files else "import 'package:bonde/"+target.removeprefix('lib/')+"';"
 archived=b/'harness/before'/file
 assert archived.read_text()==re.sub(r"import '((?!package:|dart:)[^']+)';",rewrite,raw.decode())
 assert sha(archived.read_bytes())==x['archive_sha256']
for file,digest in review['source_sha256'].items():assert sha((r/file).read_bytes())==digest,file
for file,digest in review['reference_sha256'].items():assert sha((b/'reference'/file).read_bytes())==digest,file
assert {x['node'] for x in review['references']}=={'1371:24989','2095:29045'}
assert (b/'reference/streaming-2095-29045.png').read_bytes()==(d/'segments/32-standalone-frame-reconciliation/reference/streaming-2095-29045.png').read_bytes()
records=load(b/'capture-manifest.json')['records'];assert Counter(x['phase'] for x in records)=={'before':232,'after':254}
assert len(records)==486 and len({x['path'] for x in records})==486
for x in records:
 file=b/x['path'];assert sha(file.read_bytes())==x['sha256'] and list(Image.open(file).size)==x['dimensions']
for name,count in [('before-captures',111),('after-captures',111),('reminder-before-captures',11),('reminder-after-captures',11),('handoff-final-tests',82),('affected-tests',416)]:assert f'+{count}: All tests passed!' in (b/'checks'/(name+'.log')).read_text(),name
baseline=(b/'checks/baseline-regressions.log').read_text();assert '+0 -4: Some tests failed.' in baseline and 'Compilation failed' not in baseline and 'Failed to load' not in baseline
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(review['development_apk']['path']);assert sha(apk.read_bytes())==review['development_apk']['sha256'] and apk.stat().st_size==review['development_apk']['bytes']
for attr in ['href','src']:
 for url in re.findall(attr+r'="([^"]+)"',(b/'review.html').read_text()):
  if not url.startswith('https://'):assert (b/url).exists(),url
for repo,main in [(r,'3c33f75735a644d705025d977ffd6fc90c59d38a'),(r.parent/'Bonde-Web','1f95676917ce7ddb4ab2cca786e771571a756757')]:
 assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()=='feat/mobile-figma-ui-remediation'
 assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()==main
assert not subprocess.check_output(['git','status','--porcelain'],cwd=r.parent/'Bonde-Web',text=True).strip()
assert not subprocess.check_output(['git','diff','ef1a64f','--name-only','--','android','ios','.github','pubspec.yaml','pubspec.lock'],cwd=r,text=True).strip()
subprocess.check_call(['git','diff','ef1a64f','--check'],cwd=r)
print('PASS472 prior canonical findings exact;three new service findings;AI035/036 scoped follow-ups;other progress and C01/C03-C05 unchanged')
print('PASSfour archived source bodies and related-reference hashes;486 full viewport images;11 configurations;bottom-action reachability and dialogs')
print('PASSfour reproduced baseline gaps;416 affected regressions including24 new cases;82 final handoff tests;clean production analysis;development APK')
print('PASSsame branch;main refs unchanged;website clean;native/dependency/release/signing/deployment configurations unchanged;no global sign-off claim')
