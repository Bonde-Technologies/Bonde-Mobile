from native_helpers import *
checks=[]
def record(text):checks.append(text);print(text,flush=True)
def choice(nodes,title):return next(x for x in nodes if (x.attrib.get('text')or x.attrib.get('content-desc','')).startswith(title))
def choose(nodes,title):
 n=choice(nodes,title);v=list(map(int,re.findall(r'\d+',n.attrib['bounds'])));adb('shell','input','tap',str((v[0]+v[2])//2),str((v[1]+v[3])//2));return dump('Enable Biometrics')
for phase,route in [('before','/before-setup'),('after','/biometrics')]:
 n=launch(route,'Enable Biometrics');shot(phase+'-face-android.png');(out/(phase+'-face-ui.xml')).write_text((out/'latest-ui.xml').read_text())
 n=choose(n,'Fingerprint Scan');shot(phase+'-fingerprint-android.png');(out/(phase+'-fingerprint-ui.xml')).write_text((out/'latest-ui.xml').read_text())
 if phase=='after':assert choice(n,'Fingerprint Scan').attrib['checked']=='true';assert choice(n,'Face Recognition').attrib['checked']=='false'
 record(phase.title()+' face/fingerprint selections captured with actual Android fonts and safe areas')
tap(n,'Continue');dump('FINGERPRINT SCAN DESTINATION');adb('shell','input','keyevent','4');n=dump('Enable Biometrics');assert choice(n,'Fingerprint Scan').attrib['checked']=='true';assert next(x for x in n if x.attrib.get('content-desc')=='Continue').attrib['enabled']=='true';record('Fingerprint Continue opens its inert destination; Android Back preserves selection and re-enables Continue')
n=choose(n,'Face Recognition');tap(n,'Continue');dump('FACE SCAN DESTINATION');record('Changing to Face opens the corresponding inert destination')
adb('shell','input','keyevent','4');n=dump('Enable Biometrics');tap(n,'Not Right Now');dump('HOME DESTINATION');record('Not Right Now reaches Home without authenticating or enrolling')
n=launch('/biometrics','Enable Biometrics');adb('shell','input','keyevent','4');dump('HOME DESTINATION');record('Android system Back from setup declines the optional offer and reaches Home')
result={'platform':'Pixel_7 read-only emulator Android17/API37','passed':len(checks),'checks':checks,'scope':'Isolated setup preview; scan destinations are inert labels. No biometric service, OS prompt, API client, account, real authentication or enrollment is created.','ios_runtime':'unavailable_on_Linux','physical_device':False,'emulator_cleanup':'pending'}
(out/'checks.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2),flush=True)
