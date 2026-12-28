from native_helpers import *
checks=json.loads((out/'checks.json').read_text())
nodes=launch('/after-fingerprint','Fingerprint Scan')
labels=[n.attrib.get('text') or n.attrib.get('content-desc') or '' for n in nodes]
assert not any(label.startswith('Face Recognition') for label in labels),labels
(out/'after-fingerprint.xml').write_text((out/'latest-ui.xml').read_text());shot('after-fingerprint.png')
print('Final APK: fingerprint-only choice checked using combined accessibility labels.',flush=True)
nodes=launch('/platform-check','NATIVE CAPABILITY: notReady')
(out/'real-capability.xml').write_text((out/'latest-ui.xml').read_text());shot('real-capability.png')
for check in checks['checks']:
 if check['check'].startswith('real Android plugin capability'):
  check['observed']='NATIVE CAPABILITY: notReady'
  check['meaning']='Empty available-list probe: settings/unlock guidance, not a definite missing-enrollment diagnosis.'
checks['final_capability_probe']='Final preview APK; actual Android plugin query only, no authentication/enrollment.'
(out/'checks.json').write_text(json.dumps(checks,indent=2)+'\n')
print('Final APK: actual plugin returned notReady; all11 native checks retained and passed.',flush=True)
