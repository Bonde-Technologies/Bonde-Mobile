from pathlib import Path
from collections import Counter
from PIL import Image
import hashlib,json,re,subprocess,posixpath
b=Path(__file__).resolve().parent;r=b.parents[4];d=b.parents[1]
sha=lambda data:hashlib.sha256(data).hexdigest()
canon=lambda x:sha(json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
load=lambda p:json.loads(p.read_text())
a=load(d/'audit.json');g=load(d/'fix-groups.json');p=load(d/'segment-plan.json');review=load(b/'review.json')
old=json.loads(subprocess.check_output(['git','show','db0d279:docs/ui-audit/mobile/audit.json'],cwd=r))
assert a['findings'][:471]==old['findings'] and len(a['findings'])==472
assert a['findings'][-1]['id']=='AI-040' and len({f['id'] for f in a['findings']})==472
assert g['findings_sha256']==canon(a['findings']) and g['previous_471_findings_sha256']==canon(old['findings'])
assert g['segment_counts']==dict(Counter(f['segment'] for f in a['findings']))
assert g['classification_counts']==dict(Counter(f['classification'] for f in a['findings']))
assert len(g['current_finding_progress'])==472 and g['current_finding_progress']==a['segment_remediation']['finding_progress']
old_g=json.loads(subprocess.check_output(['git','show','db0d279:docs/ui-audit/mobile/fix-groups.json'],cwd=r))
changed={'AI-014','AI-015','AI-017','AI-039'}
for id,v in old_g['current_finding_progress'].items():
 current=g['current_finding_progress'][id]
 assert (current==v) if id not in changed else ({k:x for k,x in current.items() if k!='standalone_follow_up'}==v),id
assert p['total_record_count']==472 and p['active_review']==str(b.relative_to(r)/'review.json')
for gates in [g['coverage_gates'],a['remediation_review']['coverage_gates']]:
 assert next(x for x in gates if x['id']=='C01')['status']=='reconciled_named_standalone_nodes_pending_visual_native_acceptance'
 assert all(x==next(y for y in (old_g['coverage_gates'] if gates is g['coverage_gates'] else old['remediation_review']['coverage_gates']) if y['id']==x['id']) for x in gates if x['id']!='C01')
manifest=load(b/'baseline.json');files=set(manifest['source_sha256'])
for f,x in manifest['source_sha256'].items():
 raw=subprocess.check_output(['git','show','db0d279:'+f],cwd=r)
 assert sha(raw)==x['original_sha256']
 def rewrite(m):
  target=posixpath.normpath(posixpath.join(posixpath.dirname(f),m[1]))
  return m[0] if target in files else "import 'package:bonde/"+target.removeprefix('lib/')+"';"
 archive=b/'harness/before'/f
 assert archive.read_text()==re.sub(r"import '((?!package:|dart:)[^']+)';",rewrite,raw.decode())
 assert sha(archive.read_bytes())==x['archive_sha256']
assert not subprocess.check_output(['git','diff','db0d279','--','lib/features/home'],cwd=r)
for f,digest in review['source_sha256'].items():assert sha((r/f).read_bytes())==digest,f
for f,digest in review['reference_sha256'].items():assert sha((b/'reference'/f).read_bytes())==digest
assert {x['node'] for x in review['references']}=={'2095:29196','2095:29045','2158:18994','2158:19151'}
records=load(b/'capture-manifest.json')['records'];assert Counter(x['phase'] for x in records)=={'before':100,'after':111}
assert len(records)==211
for x in records:
 f=b/x['path'];assert sha(f.read_bytes())==x['sha256'] and list(Image.open(f).size)==x['dimensions']
for n,count in [('baseline-reproduction',33),('after-captures',44),('after-ai-final',33),('affected-tests',294)]:assert f'+{count}: All tests passed!' in (b/'checks'/(n+'.log')).read_text(),n
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(review['development_apk']['path']);assert sha(apk.read_bytes())==review['development_apk']['sha256']
for attr in ['href','src']:
 for url in re.findall(attr+r'="([^"]+)"',(b/'review.html').read_text()):
  if not url.startswith('https://'):assert (b/url).exists(),url
for repo,main in [(r,'3c33f75735a644d705025d977ffd6fc90c59d38a'),(r.parent/'Bonde-Web','1f95676917ce7ddb4ab2cca786e771571a756757')]:
 assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()=='feat/mobile-figma-ui-remediation'
 assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()==main
assert not subprocess.check_output(['git','status','--porcelain'],cwd=r.parent/'Bonde-Web',text=True).strip()
assert not subprocess.check_output(['git','diff','db0d279','--name-only','--','android','ios','.github','pubspec.yaml','pubspec.lock'],cwd=r,text=True).strip()
subprocess.check_call(['git','diff','db0d279','--check'],cwd=r)
print('PASS471 prior canonical objects exact;one new discovery finding;four existing finding follow-ups;all other progress and C02-C05 preserved')
print('PASSfour exact standalone exports;four reproducible baseline sources;211 full-viewport captures across11 configurations')
print('PASS294 Home/AI regressions;33 baseline,44 current and33 final AI capture cases;clean production analysis;local development APK')
print('PASSsame branch;main refs unchanged;website clean;native/release/signing/deployment configurations unchanged')
