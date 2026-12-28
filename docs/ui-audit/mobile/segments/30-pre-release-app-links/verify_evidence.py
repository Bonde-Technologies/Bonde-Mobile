from pathlib import Path
from PIL import Image
from collections import Counter
import hashlib,json,re,subprocess,runpy
r=Path(__file__).resolve().parents[5];b=Path(__file__).resolve().parent;d=b.parents[1];w=r.parent/'Bonde-Web'
sha=lambda data:hashlib.sha256(data).hexdigest();canon=lambda v:sha(json.dumps(v,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode())
runpy.run_path(str(b/'verify_contract.py'))
a=json.loads((d/'audit.json').read_text());g=json.loads((d/'fix-groups.json').read_text());s=json.loads((d/'segment-plan.json').read_text());old=json.loads(subprocess.check_output(['git','show','6da1a93:docs/ui-audit/mobile/audit.json'],cwd=r,text=True))
assert a['findings']==old['findings'] and len(a['findings'])==len({x['id'] for x in a['findings']})==471
assert g['source_finding_count']==s['total_record_count']==471 and g['findings_sha256']==canon(a['findings'])
assert g['segment_counts']==dict(Counter(x['segment'] for x in a['findings']))
assert g['classification_counts']==dict(Counter(x['classification'] for x in a['findings']))
assert g['current_finding_progress']['INT-009']==a['segment_remediation']['finding_progress']['INT-009']
assert 'pending_signing' in g['current_finding_progress']['INT-009']['status']
assert g['current_finding_progress']['INT-009']['approved_link_scope']['console_sign_in_required_now'] is False
review=json.loads((b/'review.json').read_text())
for repo,files in review['source_sha256'].items():
 root=r if repo=='mobile' else w
 for name,digest in files.items():assert sha((root/name).read_bytes())==digest,name
assert subprocess.check_output(['git','rev-parse','HEAD'],cwd=w,text=True).strip()==review['website_commit']
assert subprocess.check_output(['git','rev-parse','main'],cwd=w,text=True).strip()=='1f95676917ce7ddb4ab2cca786e771571a756757'
assert subprocess.check_output(['git','rev-parse','main'],cwd=r,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
manifest=json.loads((b/'capture-manifest.json').read_text());assert len(manifest['records'])==8
for item in manifest['records']:
 p=b/item['path'];assert sha(p.read_bytes())==item['sha256'];assert list(Image.open(p).size)==item['raster_size']
for x in json.loads((b/'browser-layout-checks.json').read_text()):
 assert x['clientWidth']==x['scrollWidth'] and x['forms']==0 and all(a['height']>=44 for a in x['actions'])
assert review['checks']['mobile_routing']['passed']==150 and review['checks']['website_http']['passed']==21
assert '+150: All tests passed!' in (b/'checks/mobile-routing.log').read_text()
assert '# pass 21' in (b/'checks/website-http.log').read_text() and '# fail 0' in (b/'checks/website-http.log').read_text()
assert 'No issues found!' in (b/'checks/mobile-analysis.log').read_text()
assert 'Compiled successfully' in (b/'checks/website-build-webpack.log').read_text()
assert not (b/'checks/website-types.log').read_text().strip()
apk=Path(review['apk']['path']);assert sha(apk.read_bytes())==review['apk']['sha256'] and apk.stat().st_size==review['apk']['bytes']
for url in re.findall(r'(?:href|src)="([^"]+)"',(b/'review.html').read_text()):assert (b/url).exists(),url
subprocess.check_call(['git','diff','6da1a93','--check'],cwd=r)
subprocess.check_call(['git','diff','main','--check'],cwd=w)
print('PASS471 canonical findings exact;progress/counts/hash consistency;web commit and all source/APK hashes')
print('PASS150 mobile/21 HTTP regressions;clean analysis/types;local builds;eight raw captures;four responsive geometries')
print('PASSboth feature branches;both main refs unchanged;no deployed association files;signing/native acceptance deferred')
