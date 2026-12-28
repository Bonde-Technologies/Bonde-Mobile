from pathlib import Path
from html.parser import HTMLParser
from PIL import Image
import hashlib,json,subprocess,collections
b=Path(__file__).resolve().parent;root=b.parents[4];sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
read=lambda p:json.loads(p.read_text())
r=read(b/'review.json'); manifest=read(b/'capture-manifest.json');baseline=read(b/'baseline.json')
for bucket in ['source_sha256','harness_sha256','reference_sha256']:
 for file,digest in r[bucket].items():assert sha((root if bucket=='source_sha256' else b)/file)==digest,(bucket,file)
for file,digest in baseline['archive_sha256'].items():assert sha(b/file)==digest,file
for file,digest in baseline['original_sha256'].items():assert hashlib.sha256(subprocess.check_output(['git','show','077dfa5:'+file],cwd=root)).hexdigest()==digest,file
assert len(manifest['records'])==121
counts=collections.Counter()
for x in manifest['records']:
 file=b/x['path'];assert sha(file)==x['sha256'];assert list(Image.open(file).size)==x['dimensions'];counts[x['phase']]+=1
assert counts=={'before':11,'after':110},counts
for name in ['affected-tests','baseline-regressions','captures-before','captures-after']:
 text=(b/'checks'/f'{name}.log').read_text();assert 'All tests passed!' in text and 'Some tests failed' not in text,name
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(r['development_apk']['path']);assert sha(apk)==r['development_apk']['sha256']
assert apk.stat().st_mtime>=max((root/x).stat().st_mtime for x in r['source_sha256'] if x.startswith('lib/'))
a=read(root/'docs/ui-audit/mobile/audit.json');f=read(root/'docs/ui-audit/mobile/fix-groups.json');p=read(root/'docs/ui-audit/mobile/segment-plan.json')
old=json.loads(subprocess.check_output(['git','show','077dfa5:docs/ui-audit/mobile/audit.json'],cwd=root))['findings']
assert len(old)==484 and a['findings'][:484]==old and len(a['findings'])==487
assert [x['id'] for x in a['findings'][484:]]==['PRF-047','PRF-048','PRF-049']
digest=lambda x:hashlib.sha256(json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
assert f['findings_sha256']==digest(a['findings']) and f['previous_484_findings_sha256']==digest(old)
assert f['source_finding_count']==p['total_record_count']==487
assert f['segment_counts']==dict(collections.Counter(x['segment'] for x in a['findings']))
assert f['classification_counts']==dict(collections.Counter(x['classification'] for x in a['findings']))
assert sum(x['count'] for x in f['evidence_lanes'])==487
assert f['current_finding_progress']==a['segment_remediation']['finding_progress']
assert len(next(x for x in p['sequence'] if x['segment']=='Profile and Settings')['finding_ids'])==49
assert a['segment_remediation']['user_visual_approval']=='pending'
assert subprocess.check_output(['git','branch','--show-current'],cwd=root,text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],cwd=root,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
web=root.parent/'Bonde-Web';assert subprocess.check_output(['git','rev-parse','HEAD'],cwd=web,text=True).strip().startswith('f707001');assert not subprocess.check_output(['git','status','--porcelain'],cwd=web,text=True)
assert subprocess.check_output(['git','rev-parse','main'],cwd=web,text=True).strip()=='1f95676917ce7ddb4ab2cca786e771571a756757'
changed=subprocess.check_output(['git','diff','077dfa5','--name-only'],cwd=root,text=True).splitlines()
assert not any(x.startswith(('android/','ios/')) or x.startswith('pubspec') for x in changed)
class Links(HTMLParser):
 def handle_starttag(self,tag,attrs):
  for key,value in attrs:
   if key in ['src','href'] and value and not value.startswith(('https:','http:','#')):assert (b/value).exists(),value
Links().feed((b/'review.html').read_text())
assert r['signing_verification']==r['deployment']=='deferred' and not r['real_uploads']
print('PASS:487 findings;484 unchanged;121 captures;source/archive/reference/APK hashes;passing checks;local links;branch/main/website boundaries;no platform/release changes.')
