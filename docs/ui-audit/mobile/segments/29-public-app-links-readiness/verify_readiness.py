from pathlib import Path
import hashlib,json,re,subprocess,xml.etree.ElementTree as ET,plistlib
r=Path(__file__).resolve().parents[5];b=Path(__file__).resolve().parent;d=b.parents[1];w=r.parent/'Bonde-Web'
sha=lambda data:hashlib.sha256(data).hexdigest()
review=json.loads((b/'review.json').read_text());assert review['mobile_baseline']=='edfd6bbb797d1ea9eb66350539d9ba3cb0b8e41a'
a=json.loads((d/'audit.json').read_text());g=json.loads((d/'fix-groups.json').read_text());s=json.loads((d/'segment-plan.json').read_text());old=json.loads(subprocess.check_output(['git','show',review['mobile_baseline']+':docs/ui-audit/mobile/audit.json'],cwd=r))
assert a['findings']==old['findings'] and len(a['findings'])==471
assert g['source_finding_count']==s['total_record_count']==471
assert g['current_finding_progress']['INT-009']==a['segment_remediation']['finding_progress']['INT-009']
assert g['current_finding_progress']['INT-009']['note']==old['segment_remediation']['finding_progress']['INT-009']['note']
assert len(review['readiness_items'])==8
assert all(x['id'].startswith('INT-009-') for x in review['readiness_items'])
for x in review['checked_files']:
 root=r if x['repo']=='mobile' else w
 assert sha((root/x['path']).read_bytes())==x['sha256'],x['path']
assert sha((b/'public-http-evidence.json').read_bytes())==review['http_evidence_sha256']
http=json.loads((b/'public-http-evidence.json').read_text());assert len(http['records'])==12
assert {x['url']:x.get('status') for x in http['records']}=={f'https://{h}{p}':(308 if h=='usebonde.com' else 200 if h=='www.usebonde.com' and p=='/' else 404) for h in ['www.usebonde.com','usebonde.com','staging.usebonde.com'] for p in ['/','/.well-known/assetlinks.json','/.well-known/apple-app-site-association','/app/home']}
manifest=ET.parse(r/'android/app/src/main/AndroidManifest.xml');ns='{http://schemas.android.com/apk/res/android}'
assert not any(e.attrib.get(ns+'name')=='android.intent.action.VIEW' for e in manifest.findall('.//action'))
assert 'com.apple.developer.associated-domains' not in plistlib.loads((r/'ios/Runner/Runner.entitlements').read_bytes())
assert 'DEVELOPMENT_TEAM' not in (r/'ios/Runner.xcodeproj/project.pbxproj').read_text()
assert 'signingConfig = signingConfigs.getByName("debug")' in (r/'android/app/build.gradle.kts').read_text()
assert not subprocess.check_output(['git','diff',review['mobile_baseline'],'--name-only','--','lib','test','android','ios','.github','bonde.sh'],cwd=r,text=True).strip()
assert not subprocess.check_output(['git','status','--porcelain'],cwd=w,text=True).strip()
assert subprocess.check_output(['git','rev-parse','HEAD'],cwd=w,text=True).strip()==review['website_commit']
assert subprocess.check_output(['git','branch','--show-current'],cwd=r,text=True).strip()==review['mobile_branch']
assert subprocess.check_output(['git','rev-parse','main'],cwd=r,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
for path in [b/'identity-discovery.md',b/'README.md',d/'audit-review.md',d/'next-segment-mobile-release-gates.md',d/'screen-segments.md']:
 for link in re.findall(r'\]\(([^)]+)\)',path.read_text()):
  if not link.startswith(('https:','http:','#')):assert (path.parent/link.split('#')[0]).exists(),link
subprocess.check_call(['git','diff','--check'],cwd=r)
print('PASS471 canonical objects preserved;8 INT-009 readiness items;consistent audit metadata')
print('PASS12 public HTTP observations and checked source hashes;Android/iOS configuration assertions')
print('PASSno mobile runtime/build/signing or website changes;same branch;main unchanged;report links and whitespace')

policy=json.loads((b/'approved-link-scope.json').read_text());identity=json.loads((b/'identity-discovery.json').read_text());certs=json.loads((b/'local-debug-certificates.json').read_text())['records']
assert policy['canonical_host']=='www.usebonde.com' and policy['scheme']=='https'
assert policy['path_scope']=='read_only' and policy['fallback']=='website'
assert g['current_finding_progress']['INT-009']['approved_link_scope']==policy
assert identity['android']['production_app_signing_sha256'] is None
assert identity['apple']['team_id'] is None and identity['apple']['application_identifier_prefix'] is None
assert len(certs)==2 and len({x['certificate_sha256'] for x in certs})==1
assert all(x['classification']=='local_debug_only' and x['approved_for_production_association'] is False for x in certs)
assert all(re.fullmatch(r'(?:[0-9A-F]{2}:){31}[0-9A-F]{2}',x['certificate_sha256']) for x in certs)
print('PASSapproved www-only HTTPS/read-only/website fallback;debug certificates explicitly excluded;production identities remain unverified')

assert policy['release_stage']=='pre_release_no_Apple_or_Google_store_deployment'
assert policy['console_sign_in_required_now'] is False
assert identity['status']=='release_identity_lookup_deferred_pre_release_preparation_can_proceed'
print('PASSpre-release scope;store-console authentication deferred;identity values remain unresolved for later native validation')
