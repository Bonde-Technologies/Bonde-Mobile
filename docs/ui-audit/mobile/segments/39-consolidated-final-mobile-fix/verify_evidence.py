"""Verify the final mobile review's immutable baseline and generated evidence."""
from pathlib import Path
import hashlib,json,re,subprocess
ROOT=Path(__file__).resolve().parents[5]
OUT=Path(__file__).resolve().parent

def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def canonical(value):return json.dumps(value,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()
def main():
 report=json.loads((OUT/'review.json').read_text())
 assert subprocess.check_output(['git','branch','--show-current'],cwd=ROOT,text=True).strip()=='feat/mobile-figma-ui-remediation'
 assert subprocess.check_output(['git','rev-parse','main'],cwd=ROOT,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
 old=json.loads(subprocess.check_output(['git','show','269cf1d:docs/ui-audit/mobile/audit.json'],cwd=ROOT))['findings']
 current=json.loads((ROOT/'docs/ui-audit/mobile/audit.json').read_text())['findings']
 assert len(current)==499 and len(old)==492 and current[:492]==old
 assert hashlib.sha256(canonical(old)).hexdigest()==report['preserved_492_canonical_sha256']
 for relative,expected in report['artifact_sha256'].items():
  path=ROOT/relative;assert path.is_file(),relative;assert digest(path)==expected,relative
 for relative,expected in report['final_source_sha256'].items():assert digest(ROOT/relative)==expected,relative
 # Raw archives remain exact. Render archives change import/export locations only.
 strip=lambda s:re.sub(r"(?m)^(?:import|export)\s+[^;]+;\s*",'',s)
 for p in (OUT/'before-source').glob('*.dart'):
  original_path='lib/core/theme/app_theme.dart' if p.name=='app_theme.dart' else 'lib/features/profile/presentation/'+p.name
  baseline=subprocess.check_output(['git','show','269cf1d:'+original_path],cwd=ROOT)
  assert p.read_bytes()==baseline,p.name
  assert strip(p.read_text())==strip((OUT/'before-widgets'/p.name).read_text()),p.name
 for check in report['checks']:
  text=(OUT/check['log']).read_text()
  if check['kind']=='flutter_test':
   assert 'All tests passed!' in text,check['log'];assert not re.search(r'^.*\[E\]$',text,re.M),check['log']
  if check['kind']=='analysis':assert not re.search(r'^\s*(error|warning) •',text,re.M)
 web=ROOT.parent/'Bonde-Web'
 assert subprocess.check_output(['git','rev-parse','HEAD'],cwd=web,text=True).strip()==report['website_head']
 assert not subprocess.check_output(['git','status','--porcelain'],cwd=web,text=True).strip()
 apk=ROOT/report['debug_apk']['path']
 if apk.exists():assert digest(apk)==report['debug_apk']['sha256'],'debug APK'
 assert report['release_signing']=='deferred' and report['deployment']=='deferred'
 print('Verified:499 findings;492 canonical objects preserved;raw/import-only archives;current source and artifact hashes;positive final checks;branch/main and deferred release boundaries.')
if __name__=='__main__':main()
