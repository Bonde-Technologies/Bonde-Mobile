from pathlib import Path
import hashlib,json,subprocess,re,os
from collections import Counter
from PIL import Image
r=Path(__file__).resolve().parents[6];b=r/'docs/ui-audit/mobile/segments/21-ai-complete';p=r/'docs/ui-audit/mobile'
sha=lambda v:hashlib.sha256(v).hexdigest()
canon=lambda d:sha(json.dumps(d,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
a=json.loads((p/'audit.json').read_text());old=json.loads(subprocess.check_output(['git','show','88455aa:docs/ui-audit/mobile/audit.json'],cwd=r,text=True))['findings'];g=json.loads((p/'fix-groups.json').read_text());s=json.loads((p/'segment-plan.json').read_text())
assert len(old)==438 and a['findings'][:438]==old
assert len(a['findings'])==442 and len(set(v['id'] for v in a['findings']))==442
assert g['source_finding_count']==s['total_record_count']==442
assert g['findings_sha256']==canon(a['findings']) and g['previous_438_findings_sha256']==canon(old)
assert g['segment_counts']==dict(Counter(v['segment'] for v in a['findings']))
changes=json.loads((b/'changes.json').read_text());assert len(changes)==39
assert set(changes)=={v['id'] for v in a['findings'] if v['segment']=='AI'}
assert next(v for v in s['sequence'] if v['segment']=='Agent Cards')['status']=='not_started'
print('PASS442 findings;438 exact prior objects;AI39 progress;Agent Cards37 not started;count/hash agreement')
manifest=json.loads((b/'harness/baseline-sources.json').read_text());mapping={name:r/v['archive'] for name,v in manifest.items()}
for name,v in manifest.items():
 source=Path(name);data=subprocess.check_output(['git','show','88455aa:'+name],cwd=r);assert sha(data)==v['sha256'];text=data.decode();target=mapping[name]
 def rewrite(m):
  value=m[1]
  if value.startswith('dart:') or (value.startswith('package:') and not value.startswith('package:bonde/')):return m[0]
  path=Path('lib')/value.removeprefix('package:bonde/') if value.startswith('package:bonde/') else (r/source.parent/value).resolve().relative_to(r)
  result=os.path.relpath(mapping[str(path)],target.parent) if str(path) in mapping else 'package:bonde/'+str(path.relative_to('lib'))
  return "import '"+result+"';"
 assert re.sub(r"import '([^']+)';",rewrite,text)==target.read_text(),name
print(f'PASS{len(manifest)} archived88455aa sources;exact bodies with import relocation only')
review=json.loads((b/'review.json').read_text())
for name,digest in review['source_sha256'].items():assert sha((r/name).read_bytes())==digest,name
images=json.loads((b/'capture-manifest.json').read_text())['records'];assert len(images)==671
for item in images:
 f=b/item['path'];assert sha(f.read_bytes())==item['sha256'];im=Image.open(f);assert list(im.size)==[item['width'],item['height']]
 match=re.match(r'(\d+)x(\d+)',f.name);assert list(im.size)==[int(match[1]),int(match[2])]
print('PASS671 full-resolution screenshots,dimensions,hashes and final source hashes')
assert subprocess.check_output(['git','branch','--show-current'],cwd=r,text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],cwd=r,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
print('PASS same feature branch;main unchanged;no push/merge/deploy')
