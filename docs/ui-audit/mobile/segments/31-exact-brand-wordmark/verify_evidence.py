from pathlib import Path
from PIL import Image
from collections import Counter
import hashlib,json,re,subprocess,zipfile,xml.etree.ElementTree as ET
r=Path(__file__).resolve().parents[5];b=Path(__file__).resolve().parent;d=b.parents[1]
sha=lambda data:hashlib.sha256(data).hexdigest();canon=lambda v:sha(json.dumps(v,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
a=json.loads((d/'audit.json').read_text());g=json.loads((d/'fix-groups.json').read_text());s=json.loads((d/'segment-plan.json').read_text());old=json.loads(subprocess.check_output(['git','show','b0ea8ab:docs/ui-audit/mobile/audit.json'],cwd=r,text=True))
assert a['findings']==old['findings'] and len(a['findings'])==len({x['id'] for x in a['findings']})==471
assert g['findings_sha256']==canon(a['findings']) and g['source_finding_count']==s['total_record_count']==471
assert g['segment_counts']==dict(Counter(x['segment'] for x in a['findings']))
changes=json.loads((b/'changes.json').read_text());assert set(changes)=={'TXN-019','PRF-035'}
for id,note in changes.items():
 assert g['current_finding_progress'][id]['note']==note
 assert g['current_finding_progress'][id]==a['segment_remediation']['finding_progress'][id]
 assert g['current_finding_progress'][id]['status']=='implemented_exact_figma_asset_pending_visual_native_review'
for id,progress in old['segment_remediation']['finding_progress'].items():
 if id not in changes:assert a['segment_remediation']['finding_progress'][id]==progress,id
assert s['next_segment_review']=='docs/ui-audit/mobile/remaining-pre-release-gaps.md'
manifest=json.loads((b/'harness/baseline-sources.json').read_text());assert len(manifest['sources'])==2 and manifest['baseline']=='b0ea8ab'
for name,item in manifest['sources'].items():
 data=subprocess.check_output(['git','show','b0ea8ab:'+name],cwd=r);assert sha(data)==item['source_sha256'];p=r/name
 def relocate(m):
  directive,path=m.groups()
  if path.startswith(('dart:','package:')):return m[0]
  return directive+"'package:bonde/"+str((p.parent/path).resolve().relative_to(r/'lib'))+"'"
 target=b/'harness/before'/name;assert target.read_text()==re.sub(r"((?:import|export)\s+)'([^']+)'",relocate,data.decode());assert sha(target.read_bytes())==item['archive_sha256']
refs=json.loads((b/'reference/exports.json').read_text())['references']
for name,x in refs.items():
 svg=r/f'assets/logo/{name}-wordmark.svg';assert svg.read_bytes()==(b/x['source']).read_bytes();assert sha(svg.read_bytes())==x['svg_sha256'];assert sha(svg.with_suffix('.svg.vec').read_bytes())==x['compiled_sha256']
 tree=ET.fromstring(svg.read_bytes());assert all(e.tag.split('}')[-1] in ['svg','path'] for e in tree.iter());assert len(tree)==1 and tree[0].attrib['fill'].upper()=='#FF4B00'
review=json.loads((b/'review.json').read_text())
for name,digest in review['source_sha256'].items():assert sha((r/name).read_bytes())==digest,name
captures=json.loads((b/'capture-manifest.json').read_text())['records'];assert len(captures)==88 and Counter(x['phase'] for x in captures)=={'before':44,'after':44}
assert {x.name for x in (b/'before').glob('*.png')}=={x.name for x in (b/'after').glob('*.png')}
for item in captures:
 p=b/item['path'];assert sha(p.read_bytes())==item['sha256'] and list(Image.open(p).size)==item['dimensions']
for name,n in [('affected-tests.log',178),('captures.log',44),('capture-after-final.log',22)]:assert f'+{n}: All tests passed!' in (b/'checks'/name).read_text()
assert 'No issues found!' in (b/'checks/analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (b/'checks/android-build.log').read_text()
assert 'PASSoriginal SVG compile matches receipt' in (b/'checks/vector-compile.log').read_text() and 'PASSoriginal SVG compile matches about' in (b/'checks/vector-compile.log').read_text()
apk=Path(review['apk']['path']);assert sha(apk.read_bytes())==review['apk']['sha256'] and apk.stat().st_size==review['apk']['bytes']
with zipfile.ZipFile(apk) as bundle:
 for name in ['receipt','about']:
  for suffix in ['svg','svg.vec']:
   asset=f'assets/logo/{name}-wordmark.{suffix}';assert bundle.read('assets/flutter_assets/'+asset)==(r/asset).read_bytes()
# Only the renderer/codec are added to the app's dependency resolution.
lock=(r/'pubspec.lock').read_text();old_lock=subprocess.check_output(['git','show','b0ea8ab:pubspec.lock'],cwd=r,text=True)
blocks=lambda value:dict(re.findall(r'^  ([a-z0-9_]+):\n(.*?)(?=^  [a-z0-9_]+:|^sdks:)',value,re.M|re.S))
old_packages=blocks(old_lock);packages=blocks(lock);assert set(packages)-set(old_packages)=={'vector_graphics','vector_graphics_codec'}
assert all(packages[k]==v for k,v in old_packages.items())
for repo,main in [(r,'3c33f75735a644d705025d977ffd6fc90c59d38a'),(r.parent/'Bonde-Web','1f95676917ce7ddb4ab2cca786e771571a756757')]:
 assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()=='feat/mobile-figma-ui-remediation'
 assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()==main
assert not subprocess.check_output(['git','diff','b0ea8ab','--name-only','--','android','ios','.github'],cwd=r,text=True).strip()
assert not subprocess.check_output(['git','status','--porcelain'],cwd=r.parent/'Bonde-Web',text=True).strip()
for url in re.findall(r'(?:href|src)="([^"]+)"',(b/'review.html').read_text()):assert (b/url).exists(),url
subprocess.check_call(['git','diff','b0ea8ab','--check'],cwd=r)
print('PASS471 exact canonical objects;two existing finding updates;all other progress preserved;remaining gaps grouped')
print('PASStwo exact baseline bodies;two unmodified original SVGs/compiled hashes;only two new renderer dependencies')
print('PASS178 regressions;88 full-screen captures;11 configurations;compiler reproduction;analysis;dev APK')
print('PASSsame branch;both main refs unchanged;website clean;native/signing/deployment untouched;review links')
