from pathlib import Path
import hashlib,json,subprocess,re,os
from collections import Counter
from PIL import Image
r=Path(__file__).resolve().parents[6];b=r/'docs/ui-audit/mobile/segments/23-approval-center-complete';p=b.parents[1]
sha=lambda d:hashlib.sha256(d).hexdigest();canon=lambda d:sha(json.dumps(d,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
a=json.loads((p/'audit.json').read_text());old=json.loads(subprocess.check_output(['git','show','23faf27:docs/ui-audit/mobile/audit.json'],cwd=r))['findings'];g=json.loads((p/'fix-groups.json').read_text());s=json.loads((p/'segment-plan.json').read_text())
assert len(old)==445 and a['findings'][:445]==old
assert len(a['findings'])==len(set(x['id'] for x in a['findings']))==448
assert g['source_finding_count']==s['total_record_count']==448
assert g['findings_sha256']==canon(a['findings']) and g['previous_445_findings_sha256']==canon(old)
assert g['segment_counts']==dict(Counter(x['segment'] for x in a['findings']))
changes=json.loads((b/'changes.json').read_text());assert len(changes)==34
assert set(changes)=={x['id'] for x in a['findings'] if x['segment']=='Approval Center'}
assert next(x for x in s['sequence'] if x['segment']=='Notifications')['status']=='not_started'
print('PASS448 findings;445 prior objects exact;34 Approval progress notes;Notifications23 not started;counts/hashes agree')
manifest=json.loads((b/'harness/baseline-sources.json').read_text());mapping={name:r/v['archive'] for name,v in manifest.items()}
for name,v in manifest.items():
 source=Path(name);data=subprocess.check_output(['git','show','23faf27:'+name],cwd=r);assert sha(data)==v['sha256'];text=data.decode();target=mapping[name]
 def rewrite(m):
  value=m[1]
  if value.startswith('dart:') or (value.startswith('package:') and not value.startswith('package:bonde/')):return m[0]
  path=Path('lib')/value.removeprefix('package:bonde/') if value.startswith('package:bonde/') else (r/source.parent/value).resolve().relative_to(r)
  result=os.path.relpath(mapping[str(path)],target.parent) if str(path) in mapping else 'package:bonde/'+str(path.relative_to('lib'))
  return "import '"+result+"';"
 assert re.sub(r"import '([^']+)';",rewrite,text)==target.read_text(),name
assert len(manifest)==14
print('PASS14 archived23faf27 sources;exact bodies with import relocation only')
review=json.loads((b/'review.json').read_text())
for name,digest in review['source_sha256'].items():assert sha((r/name).read_bytes())==digest,name
images=json.loads((b/'capture-manifest.json').read_text())['records'];assert len(images)==561
assert Counter(x['phase'] for x in images)=={'before':242,'after':319}
for item in images:
 f=b/item['path'];assert sha(f.read_bytes())==item['sha256'];im=Image.open(f);assert list(im.size)==[item['width'],item['height']]
 match=re.match(r'(\d+)x(\d+)',f.name);assert list(im.size)==[int(match[1]),int(match[2])]
print('PASS561 full-resolution screenshots,dimensions,hashes and current app source hashes')
assert subprocess.check_output(['git','branch','--show-current'],cwd=r,text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],cwd=r,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
print('PASSsame feature branch;main unchanged')
