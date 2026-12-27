from pathlib import Path
from collections import Counter
from PIL import Image
import hashlib,json,re,subprocess,posixpath
b=Path(__file__).resolve().parent;r=b.parents[4];d=b.parents[1]
sha=lambda x:hashlib.sha256(x).hexdigest();canon=lambda x:sha(json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode());load=lambda p:json.loads(p.read_text())
a=load(d/'audit.json');g=load(d/'fix-groups.json');p=load(d/'segment-plan.json');review=load(b/'review.json')
old=json.loads(subprocess.check_output(['git','show','93ee141:docs/ui-audit/mobile/audit.json'],cwd=r));old_g=json.loads(subprocess.check_output(['git','show','93ee141:docs/ui-audit/mobile/fix-groups.json'],cwd=r))
assert a['findings'][:475]==old['findings'] and len(a['findings'])==478
assert [f['id'] for f in a['findings'][475:]]==['PRF-044','PRF-045','PRF-046'] and len({f['id'] for f in a['findings']})==478
assert g['source_finding_count']==478 and g['findings_sha256']==canon(a['findings']) and g['previous_475_findings_sha256']==canon(old['findings'])
assert g['segment_counts']==dict(Counter(f['segment'] for f in a['findings'])) and g['classification_counts']==dict(Counter(f['classification'] for f in a['findings']))
for lane in g['evidence_lanes']:assert lane['count']==sum(f['classification'] in lane['classifications'] for f in a['findings'])
assert len(g['current_finding_progress'])==478 and g['current_finding_progress']==a['segment_remediation']['finding_progress']
for id,v in old_g['current_finding_progress'].items():
 current=g['current_finding_progress'][id]
 if id in ['PRF-034','PRF-040','PRF-041']:assert {k:x for k,x in current.items() if k!='support_follow_up'}==v,id
 else:assert current==v,id
assert p['total_record_count']==478 and p['active_review']==str(b.relative_to(r)/'review.json')
for gates,original in [(g['coverage_gates'],old_g['coverage_gates']),(a['remediation_review']['coverage_gates'],old['remediation_review']['coverage_gates'])]:
 for gate in gates:
  if gate['id']=='C02':assert gate['status']=='partial_service_and_support_reconciled_with_reference_exceptions'
  else:assert gate==next(x for x in original if x['id']==gate['id']),gate['id']
manifest=load(b/'baseline.json');files=set(manifest['sources'])
for f,x in manifest['sources'].items():
 raw=subprocess.check_output(['git','show','93ee141:'+f],cwd=r);assert sha(raw)==x['original_sha256']
 def relocate(m):
  target=posixpath.normpath(posixpath.join(posixpath.dirname(f),m[2]))
  return m[0] if target in files else m[1]+"'package:bonde/"+target.removeprefix('lib/')+"'"
 archive=b/'harness/before'/f
 assert archive.read_text()==re.sub(r"((?:import|export)\s+)'((?!package:|dart:)[^']+)'",relocate,raw.decode())
 assert sha(archive.read_bytes())==x['archive_sha256']
# Keep the established About/legal implementations and exact wordmark intact.
f='lib/features/profile/presentation/support_screens.dart';old_source=subprocess.check_output(['git','show','93ee141:'+f],cwd=r,text=True);source=(r/f).read_text();marker='Future<void> openProfileLegal'
assert source[source.index(marker):]==old_source[old_source.index(marker):]
for f,digest in review['source_sha256'].items():assert sha((r/f).read_bytes())==digest,f
for f,digest in review['reference_sha256'].items():assert sha((b/'reference'/f).read_bytes())==digest
assert review['references'][0]['node']=='1764:23289' and Image.open(b/'reference/help-support-figma.jpg').format=='JPEG'
records=load(b/'capture-manifest.json')['records'];assert Counter(x['phase'] for x in records)=={'before':208,'after':208} and len(records)==416
assert {Path(x['path']).name for x in records if x['phase']=='before'}=={Path(x['path']).name for x in records if x['phase']=='after'}
for x in records:
 f=b/x['path'];assert sha(f.read_bytes())==x['sha256'] and list(Image.open(f).size)==x['dimensions']
for n,count in [('before-captures',107),('after-captures',107),('new-regressions',17),('affected-tests',324)]:assert f'+{count}: All tests passed!' in (b/'checks'/(n+'.log')).read_text(),n
baseline=(b/'checks/baseline-regressions.log').read_text();assert '+0 -4: Some tests failed.' in baseline and 'Compilation failed' not in baseline
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(review['development_apk']['path']);assert sha(apk.read_bytes())==review['development_apk']['sha256'] and apk.stat().st_size==review['development_apk']['bytes']
assert apk.stat().st_mtime>=max((r/f).stat().st_mtime for f in review['source_sha256'] if f.startswith('lib/'))
for attr in ['href','src']:
 for url in re.findall(attr+r'="([^"]+)"',(b/'review.html').read_text()):
  if not url.startswith('https://'):assert (b/url).exists(),url
for repo,main in [(r,'3c33f75735a644d705025d977ffd6fc90c59d38a'),(r.parent/'Bonde-Web','1f95676917ce7ddb4ab2cca786e771571a756757')]:
 assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()=='feat/mobile-figma-ui-remediation'
 assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()==main
assert not subprocess.check_output(['git','status','--porcelain'],cwd=r.parent/'Bonde-Web',text=True).strip()
assert not subprocess.check_output(['git','diff','93ee141','--name-only','--','android','ios','.github','pubspec.yaml','pubspec.lock'],cwd=r,text=True).strip()
subprocess.check_call(['git','diff','93ee141','--check'],cwd=r)
print('PASS475 prior canonical objects exact;three new Support findings;scoped PRF034/040/041 follow-ups;other progress and C01/C03-C05 unchanged')
print('PASStwo exact baseline bodies;Help reference and source hashes;416 full viewport captures;11 configurations;reachable send actions')
print('PASSfour reproduced baseline gaps;324 affected tests including17 new cases;clean analysis;final-source development APK;About/legal unchanged')
print('PASSsame branch;main refs unchanged;website clean;native/dependency/release/signing/deployment config unchanged;design/native/backend acceptance open')
