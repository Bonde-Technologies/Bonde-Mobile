from native_helpers import *
checks=[]
scenes=[('generic','Device Biometrics'),('not-enrolled','Set Up Device Biometrics'),('locked-out','Biometrics Locked')]
for scenario,title in scenes:
 for phase in ['before','after']:
  expected=title if phase=='after' else ('Biometrics Failed' if scenario=='locked-out' else 'Face Recognition')
  nodes=launch(f'/{phase}-{scenario}',expected)
  shot(f'{phase}-{scenario}.png')
  (out/f'{phase}-{scenario}.xml').write_text((out/'latest-ui.xml').read_text())
  checks.append({'check':f'{phase}-{scenario}','result':'passed','expected':expected});print(checks[-1],flush=True)
nodes=launch('/after-fingerprint','Fingerprint Scan');shot('after-fingerprint.png')
(out/'after-fingerprint.xml').write_text((out/'latest-ui.xml').read_text())
assert not any((n.attrib.get('text') or n.attrib.get('content-desc') or '').startswith('Face Recognition') for n in nodes)
checks.append({'check':'fingerprint-only omits unsupported face choice','result':'passed'});print(checks[-1],flush=True)
nodes=launch('/after-not-enrolled','Set Up Device Biometrics');tap(nodes,'Check Again');nodes=dump('Set Up Device Biometrics')
tap(nodes,'Not Right Now');dump('HOME DESTINATION')
checks.append({'check':'not-enrolled refresh and explicit decline','result':'passed'});print(checks[-1],flush=True)
nodes=launch('/after-locked-out','Biometrics Locked');tap(nodes,'Back to Setup');dump('SETUP DESTINATION')
checks.append({'check':'lockout returns to setup without retry loop','result':'passed'});print(checks[-1],flush=True)
nodes=launch('/after-generic','Device Biometrics');tap(nodes,'Continue');nodes=dump('Verification Canceled');tap(nodes,'Try Again');dump('Verification Canceled')
checks.append({'check':'generic Continue and explicit canceled retry','result':'passed'});print(checks[-1],flush=True)
adb('shell','am','force-stop','com.bonde.dev');adb('shell','am','start','-W','-n','com.bonde.dev/com.bonde.MainActivity','--es','route',shlex.quote('/platform-check'))
for _ in range(6):
 adb('shell','uiautomator','dump','/sdcard/verification_window.xml');raw=adb('exec-out','cat','/sdcard/verification_window.xml');nodes=list(E.fromstring(raw).iter('node'));labels=[n.attrib.get('text')or n.attrib.get('content-desc')for n in nodes]
 found=next((x for x in labels if x and x.startswith('NATIVE CAPABILITY:')),None)
 if found:break
assert found,labels
(out/'real-capability.xml').write_text(raw);shot('real-capability.png')
checks.append({'check':'real Android plugin capability probe, no authentication or enrollment','result':'passed','observed':found});print(checks[-1],flush=True)
(out/'checks.json').write_text(json.dumps({'platform':'Android read-only Pixel_7 emulator','preview':'synthetic service and mock API except read-only capability route','checks':checks,'physical_ios_authentication':'not tested'},indent=2)+'\n')
