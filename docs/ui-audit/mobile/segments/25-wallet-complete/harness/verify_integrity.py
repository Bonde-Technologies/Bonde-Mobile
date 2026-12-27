from pathlib import Path
from PIL import Image
from collections import Counter
import hashlib,json,subprocess,re,os
r=Path(__file__).resolve().parents[6];b=r/'docs/ui-audit/mobile/segments/25-wallet-complete';d=b.parents[1]
sha=lambda data:hashlib.sha256(data).hexdigest();canon=lambda value:sha(json.dumps(value,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
old=json.loads(subprocess.check_output(['git','show','0477523:docs/ui-audit/mobile/audit.json'],cwd=r))['findings'];a=json.loads((d/'audit.json').read_text());g=json.loads((d/'fix-groups.json').read_text());s=json.loads((d/'segment-plan.json').read_text())
assert len(old)==451 and a['findings'][:451]==old
assert len(a['findings'])==len({x['id'] for x in a['findings']})==455
assert g['source_finding_count']==s['total_record_count']==455
assert g['findings_sha256']==canon(a['findings']) and g['previous_451_findings_sha256']==canon(old)
assert g['segment_counts']==dict(Counter(x['segment'] for x in a['findings']))
assert g['classification_counts']==dict(Counter(x['classification'] for x in a['findings']))
changes=json.loads((b/'changes.json').read_text());assert len(changes)==41
assert set(changes)=={x['id'] for x in a['findings'] if x['segment']=='Wallet'}
assert set(changes)<=set(g['current_finding_progress'])
for id,note in changes.items():
 assert g['current_finding_progress'][id]['note']==note
 assert a['segment_remediation']['finding_progress'][id]==g['current_finding_progress'][id]
assert next(x for x in s['sequence'] if x['segment']=='Transactions and Receipts')['status']=='not_started'
assert len(next(x for x in s['sequence'] if x['segment']=='Transactions and Receipts')['finding_ids'])==29
print('PASS455 findings;451 prior objects exact;41 Wallet notes;Transactions29 not started;counts and hashes agree')
manifest=json.loads((b/'harness/baseline-sources.json').read_text());files={r/name for name in manifest['sources']};assert manifest['baseline']=='0477523'
for name,entry in manifest['sources'].items():
 p=r/name;data=subprocess.check_output(['git','show','0477523:'+name],cwd=r);assert sha(data)==entry['sha256'];target=b/'harness/before'/name;text=data.decode()
 def relocate(m):
  directive,path=m.groups()
  if path.startswith(('dart:','package:')):return m.group(0)
  resolved=(p.parent/path).resolve()
  if resolved in files:return m.group(0)
  if str(resolved).startswith(str(r/'lib')):return directive+"'package:bonde/"+str(resolved.relative_to(r/'lib'))+"'"
  return m.group(0)
 text=re.sub(r"((?:import|export)\s+)'([^']+)'",relocate,text)
 for q in files:
  qr=q.relative_to(r);oldImport='package:bonde/'+str(qr).removeprefix('lib/')
  text=text.replace("'"+oldImport+"'","'"+os.path.relpath(b/'harness/before'/qr,target.parent)+"'")
 assert text==target.read_text(),name
 assert sha(target.read_bytes())==entry['archive_sha256'],name
assert len(files)==9
print('PASS9 archived0477523 sources;exact bodies with import relocation only')
review=json.loads((b/'review.json').read_text())
for name,digest in review['source_sha256'].items():assert sha((r/name).read_bytes())==digest,name
records=json.loads((b/'capture-manifest.json').read_text())['records'];assert len(records)==review['capture_count']==825
assert Counter(x['phase'] for x in records)=={'before':407,'after':418}
for item in records:
 f=b/item['path'];assert sha(f.read_bytes())==item['sha256'];im=Image.open(f);assert list(im.size)==[item['width'],item['height']]
 match=re.match(r'(\d+)x(\d+)',f.name);assert list(im.size)==[int(match[1]),int(match[2])]
assert len({re.match(r'[^-]+-[^-]+-[^-]+',Path(x['path']).name)[0] for x in records})==11
print('PASS825 full-resolution screenshots;11 configurations;dimensions,image hashes and current app source hashes')
assert subprocess.check_output(['git','branch','--show-current'],cwd=r,text=True).strip()=='feat/mobile-figma-ui-remediation'
assert subprocess.check_output(['git','rev-parse','main'],cwd=r,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
print('PASSsame feature branch;main unchanged')
