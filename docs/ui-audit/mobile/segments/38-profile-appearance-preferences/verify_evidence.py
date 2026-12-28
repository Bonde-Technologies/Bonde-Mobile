from pathlib import Path
from html.parser import HTMLParser
from PIL import Image
import hashlib,json,subprocess,collections
b=Path(__file__).resolve().parent;root=b.parents[4];sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest();read=lambda p:json.loads(p.read_text())
r=read(b/'review.json');m=read(b/'capture-manifest.json');baseline=read(b/'baseline.json')
for kind in ['source_sha256','harness_sha256','reference_sha256']:
 for p,digest in r[kind].items():assert sha((root if kind=='source_sha256' else b)/p)==digest,(kind,p)
for p,digest in baseline['archive_sha256'].items():assert sha(b/p)==digest,p
for p,digest in baseline['original_sha256'].items():assert hashlib.sha256(subprocess.check_output(['git','show','c6ce70d:'+p],cwd=root)).hexdigest()==digest,p
assert len(m['records'])==286;counts=collections.Counter()
for x in m['records']:
 p=b/x['path'];assert sha(p)==x['sha256'];assert list(Image.open(p).size)==x['dimensions'];counts[x['phase']]+=1
assert counts=={'before':143,'after':143}
for name in ['affected-tests','lifecycle-regressions','baseline-regressions','captures-before','captures-after']:
 text=(b/'checks'/f'{name}.log').read_text();assert 'All tests passed!' in text and 'Some tests failed' not in text and '\x00' not in text,name
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(r['development_apk']['path']);assert sha(apk)==r['development_apk']['sha256'];assert apk.stat().st_mtime>=max((root/x).stat().st_mtime for x in r['source_sha256'] if x.startswith('lib/') or x.startswith('pubspec'))
a=read(root/'docs/ui-audit/mobile/audit.json');f=read(root/'docs/ui-audit/mobile/fix-groups.json');p=read(root/'docs/ui-audit/mobile/segment-plan.json');old=json.loads(subprocess.check_output(['git','show','c6ce70d:docs/ui-audit/mobile/audit.json'],cwd=root))['findings']
assert len(old)==487 and a['findings'][:487]==old and len(a['findings'])==492
assert [x['id'] for x in a['findings'][487:]]==['PRF-050','PRF-051','PRF-052','PRF-053','PRF-054']
digest=lambda x:hashlib.sha256(json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
assert f['findings_sha256']==digest(a['findings']) and f['previous_487_findings_sha256']==digest(old)
assert f['source_finding_count']==p['total_record_count']==492
assert f['segment_counts']==dict(collections.Counter(x['segment'] for x in a['findings']))
assert f['classification_counts']==dict(collections.Counter(x['classification'] for x in a['findings']))
assert sum(x['count'] for x in f['evidence_lanes'])==492
assert f['current_finding_progress']==a['segment_remediation']['finding_progress']
assert len(next(x for x in p['sequence'] if x['segment']=='Profile and Settings')['finding_ids'])==54
assert a['segment_remediation']['user_visual_approval']=='pending'
assert next(x for x in f['coverage_gates'] if x['id']=='C02')['status'].startswith('partial')
assert subprocess.check_output(['git','branch','--show-current'],cwd=root,text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],cwd=root,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
web=root.parent/'Bonde-Web';assert subprocess.check_output(['git','rev-parse','HEAD'],cwd=web,text=True).strip().startswith('f707001');assert not subprocess.check_output(['git','status','--porcelain'],cwd=web,text=True)
assert subprocess.check_output(['git','rev-parse','main'],cwd=web,text=True).strip()=='1f95676917ce7ddb4ab2cca786e771571a756757'
changed=subprocess.check_output(['git','diff','c6ce70d','--name-only'],cwd=root,text=True).splitlines();assert not any(x.startswith(('android/','ios/')) for x in changed)
oldlock=subprocess.check_output(['git','show','c6ce70d:pubspec.lock'],cwd=root,text=True);currentlock=(root/'pubspec.lock').read_text();assert currentlock==oldlock.replace('  timezone:\n    dependency: transitive','  timezone:\n    dependency: "direct main"')
class Links(HTMLParser):
 def handle_starttag(self,tag,attrs):
  for k,v in attrs:
   if k in ['src','href'] and v and not v.startswith(('https:','http:','#')):assert (b/v).exists(),v
Links().feed((b/'review.html').read_text())
assert r['signing_verification']==r['deployment']=='deferred' and not r['real_preference_or_push_mutations']
print('PASS:492 findings;487 unchanged;286 captures;source/archive/reference/APK hashes;passing checks;local links;branch/main/website boundaries;timezone locked version unchanged;no platform/signing/deployment changes.')
