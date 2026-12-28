from pathlib import Path
from PIL import Image
from collections import Counter
import hashlib,json,subprocess,re
r=Path(__file__).resolve().parents[6];b=r/'docs/ui-audit/mobile/segments/28-mobile-integration-signoff';d=b.parents[1]
sha=lambda data:hashlib.sha256(data).hexdigest();canon=lambda v:sha(json.dumps(v,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
a=json.loads((d/'audit.json').read_text());g=json.loads((d/'fix-groups.json').read_text());s=json.loads((d/'segment-plan.json').read_text())
old=json.loads(subprocess.check_output(['git','show','7e3a5c2:docs/ui-audit/mobile/audit.json'],cwd=r))['findings']
assert len(old)==462 and a['findings'][:462]==old
assert len(a['findings'])==len({x['id'] for x in a['findings']})==471
assert g['source_finding_count']==s['total_record_count']==471
assert g['findings_sha256']==canon(a['findings']) and g['previous_462_findings_sha256']==canon(old)
assert g['segment_counts']==dict(Counter(x['segment'] for x in a['findings']))
assert g['classification_counts']==dict(Counter(x['classification'] for x in a['findings']))
for lane in g['evidence_lanes']:assert lane['count']==sum(g['classification_counts'].get(c,0) for c in lane['classifications'])
changes=json.loads((b/'changes.json').read_text());assert set(changes)=={f'INT-{n:03d}' for n in range(1,10)}
for id,note in changes.items():
 assert g['current_finding_progress'][id]['note']==note
 assert a['segment_remediation']['finding_progress'][id]==g['current_finding_progress'][id]
assert s['next_segment_review']=='docs/ui-audit/mobile/next-segment-mobile-release-gates.md'
assert 'no subsequent implementation is started' in (d/'next-segment-mobile-release-gates.md').read_text()
print('PASS471 unique findings;462 prior objects exact;9 progress notes;counts and hashes')
manifest=json.loads((b/'harness/baseline-sources.json').read_text());assert manifest['baseline']=='7e3a5c2' and len(manifest['sources'])==10
for name,entry in manifest['sources'].items():
 data=subprocess.check_output(['git','show','7e3a5c2:'+name],cwd=r);assert sha(data)==entry['sha256'];p=r/name;text=data.decode()
 def relocate(m):
  directive,path=m.groups()
  if path.startswith(('dart:','package:')):return m.group(0)
  resolved=(p.parent/path).resolve()
  if str(resolved).startswith(str(r/'lib')):return directive+"'package:bonde/"+str(resolved.relative_to(r/'lib'))+"'"
  return m.group(0)
 text=re.sub(r"((?:import|export)\s+)'([^']+)'",relocate,text)
 target=b/'harness/before'/name
 assert text==target.read_text(),name
 assert sha(target.read_bytes())==entry['archive_sha256'],name
print('PASS10 archived baseline bodies with dependency import relocation only')
review=json.loads((b/'review.json').read_text())
for name,digest in review['source_sha256'].items():assert sha((r/name).read_bytes())==digest,name
records=json.loads((b/'capture-manifest.json').read_text())['records'];assert len(records)==review['capture_count']==396
assert Counter(x['phase'] for x in records)=={'before':198,'after':198}
assert {f.name for f in (b/'before').glob('*.png')}=={f.name for f in (b/'after').glob('*.png')}
for item in records:
 f=b/item['path'];assert sha(f.read_bytes())==item['sha256'];im=Image.open(f);assert list(im.size)==[item['width'],item['height']]
 m=re.match(r'(\d+)x(\d+)',f.name);assert list(im.size)==[int(m[1]),int(m[2])]
assert len({re.match(r'[^-]+-[^-]+-[^-]+',Path(x['path']).name)[0] for x in records})==11
assert review['checks']['captures']['passed']==132
assert review['checks']['final_network']['passed']==11
assert review['checks']['final_router']['passed']==21
assert review['checks']['captures']['final_after_recapture']['passed']==66
assert (b/'before/390x844-1.0-k300-search-keyboard.png').read_bytes()==(b/'after/390x844-1.0-k300-search-keyboard.png').read_bytes()
assert 'All tests passed!' in (b/'checks/full-suite-current.log').read_text()
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
apk=Path(review['apk']['path']);assert apk.stat().st_size==review['apk']['bytes'] and sha(apk.read_bytes())==review['apk']['sha256']
print('PASS396 full-screen captures;11 configurations;regressions;analysis;APK/source hashes')
for url in re.findall(r'(?:href|src)="([^"]+)"',(b/'review.html').read_text()):
 if not url.startswith(('http:','https:','#')):assert (b/url).exists(),url
assert subprocess.check_output(['git','branch','--show-current'],cwd=r,text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],cwd=r,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
subprocess.check_call(['git','diff','7e3a5c2','--check'],cwd=r)
print('PASSreview links;same branch;main unchanged;diff clean;native gate explicitly open')
