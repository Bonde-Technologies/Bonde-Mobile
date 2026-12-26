from native_helpers import *
import sys
checks=[]
def record(text):checks.append(text);print(text,flush=True)
if '--flows-only' in sys.argv:
 for phase in ['before','after']:
  for method in ['face','fingerprint']:
   for success in [True,False]:
    kind='success' if success else 'failure';prefix=method+'-'+kind+'-'+phase
    assert (out/(prefix+'-android.png')).exists()
    nodes=list(E.fromstring((out/(prefix+'-ui.xml')).read_text()).iter('node'))
    expected='Biometrics Enabled' if success else 'Biometrics Failed'
    assert any((n.attrib.get('text')or n.attrib.get('content-desc'))==expected for n in nodes)
    checks.append(phase.title()+' '+method+' '+kind+' actual Android sheet rendered')
else:
 for phase in ['before','after']:
  for method in ['face','fingerprint']:
   for success in [True,False]:
    kind='success' if success else 'failure';n=launch('/'+phase+'-'+method+'-'+kind,'Biometrics Enabled' if success else 'Biometrics Failed');shot(method+'-'+kind+'-'+phase+'-android.png');(out/(method+'-'+kind+'-'+phase+'-ui.xml')).write_text((out/'latest-ui.xml').read_text());record(phase.title()+' '+method+' '+kind+' actual Android sheet rendered')
for method in ['face','fingerprint']:
 n=launch('/after-'+method+'-success','Biometrics Enabled');tap(n,'Continue');dump('HOME DESTINATION');record(method.title()+' confirmed synthetic success Continue reaches Home')
 n=launch('/after-'+method+'-failure','Biometrics Failed');tap(n,'Close result');n=dump('Verification was not completed. Tap Retry to try again.');assert any((x.attrib.get('text')or x.attrib.get('content-desc'))=='Retry'for x in n);record(method.title()+' failure Close returns to failed scan with accessible Retry')
 tap(n,'Retry');dump('Biometrics Failed');record(method.title()+' dismissed-scan Retry opens a fresh synthetic result')
result={'platform':'Pixel_7 read-only emulator Android17/API37','passed':len(checks),'checks':checks,'scope':'Isolated synthetic service/API and in-memory SharedPreferences. No actual OS biometric prompt, camera, secure-store enable, account, server request or real enrollment occurs.','ios_runtime':'unavailable_on_Linux','physical_device':False,'execution_note':'Native capture and flow checks can be run separately; --flows-only validates the saved eight UIXML/PNG capture pairs before running navigation checks.','emulator_cleanup':'pending'};(out/'checks.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2),flush=True)
