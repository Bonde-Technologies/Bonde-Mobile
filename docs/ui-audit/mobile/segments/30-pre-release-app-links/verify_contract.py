from pathlib import Path
import json,re,plistlib,subprocess,xml.etree.ElementTree as ET
r=Path(__file__).resolve().parents[5];b=Path(__file__).resolve().parent;w=r.parent/'Bonde-Web'
c=json.loads((w/'src/config/public-app-links.json').read_text());paths=set(c['paths'])
assert len(paths)==8 and c['origin']=='https://www.usebonde.com'
assert set(re.findall(r"'(/app/[^']+)'",(r/'lib/core/router/public_app_links.dart').read_text()))==paths
ns='{http://schemas.android.com/apk/res/android}';root=ET.parse(r/'android/app/src/main/AndroidManifest.xml')
filters=[f for f in root.findall('.//intent-filter') if any(e.attrib.get(ns+'name')=='android.intent.action.VIEW' for e in f.findall('action'))];assert len(filters)==1
f=filters[0];assert f.attrib[ns+'autoVerify']=='true'
data=f.findall('data');assert {x.attrib[ns+'path'] for x in data if ns+'path' in x.attrib}==paths
assert [x.attrib[ns+'host'] for x in data if ns+'host' in x.attrib]==['www.usebonde.com']
assert [x.attrib[ns+'scheme'] for x in data if ns+'scheme' in x.attrib]==['https']
assert not any(any(k in x.attrib for k in [ns+'pathPrefix',ns+'pathPattern']) for x in data)
ent=plistlib.loads((r/'ios/Runner/Runner.entitlements').read_bytes());assert ent['com.apple.developer.associated-domains']==['applinks:www.usebonde.com'];assert ent['aps-environment']=='development'
a=json.loads((b/'association-templates/apple-app-site-association.template').read_text())['applinks']['details'];assert len(a)==1 and {x['/'] for x in a[0]['components']}==paths;assert a[0]['appIDs']==['__VERIFIED_APP_ID_PREFIX__.com.bonde']
assert not (w/'public/.well-known/assetlinks.json').exists() and not (w/'public/.well-known/apple-app-site-association').exists()
assert 'signingConfig = signingConfigs.getByName("debug")' in (r/'android/app/build.gradle.kts').read_text()
assert 'DEVELOPMENT_TEAM' not in (r/'ios/Runner.xcodeproj/project.pbxproj').read_text()
for repo in [r,w]:
 assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()=='feat/mobile-figma-ui-remediation'
 subprocess.check_call(['git','diff','--check'],cwd=repo)
print('PASSeight exact read-only paths agree across Flutter,website,Android and future AASA')
print('PASSwww-only HTTPS;no wildcard/action scope;templates unserved;signing/team untouched;both feature branches')
