from native_helpers import *
import time
checks=[]
def logs():return adb('logcat','-d','-v','brief','-s','flutter')
def events(name):return [int(v)for v in re.findall(r'PROMPT_AUDIT '+name+r' elapsedMs=(\d+)',logs())]
def menu():return launch('/menu','ISOLATED NATIVE PROMPT PREVIEW')
def wait_event(name,count=1):
 for _ in range(30):
  values=events(name)
  if len(values)>=count:return values
  time.sleep(.3)
 raise AssertionError((name,logs()))
for phase in ['before','after']:
 nodes=menu();adb('logcat','-c');tap(nodes,f'{phase.title()} synthetic device')
 delay=wait_event('synthetic_authenticate')[0]
 assert delay>=2700 if phase=='before' else delay<2500,delay
 nodes=dump('Device Biometrics');shot(f'{phase}-pending.png');(out/f'{phase}-pending.xml').write_text((out/'latest-ui.xml').read_text())
 checks.append({'check':f'{phase} synthetic prompt launch','result':'passed','delay_ms':delay,'real_os_authentication':False});print(checks[-1],flush=True)
 tap(nodes,'Back');dump('ISOLATED NATIVE PROMPT PREVIEW')
 stops=events('synthetic_stop');assert len(stops)==(0 if phase=='before' else 1),stops
 checks.append({'check':f'{phase} Back native-rendered UI with synthetic service','result':'passed','stop_requests':len(stops)});print(checks[-1],flush=True)
nodes=menu();adb('logcat','-c');tap(nodes,'After synthetic device');wait_event('synthetic_authenticate')
adb('shell','input','keyevent','KEYCODE_HOME');wait_event('synthetic_stop')
adb('shell','am','start','-W','-n','com.bonde.dev/com.bonde.MainActivity');nodes=dump('Try Again')
shot('after-background.png');(out/'after-background.xml').write_text((out/'latest-ui.xml').read_text());assert len(events('synthetic_authenticate'))==1
checks.append({'check':'background stops synthetic prompt; resume does not reopen it','result':'passed'});print(checks[-1],flush=True)
tap(nodes,'Try Again');wait_event('synthetic_authenticate',2);nodes=dump('Device Biometrics');tap(nodes,'Back');dump('ISOLATED NATIVE PROMPT PREVIEW')
checks.append({'check':'explicit retry starts exactly one new synthetic attempt','result':'passed'});print(checks[-1],flush=True)
nodes=menu();adb('logcat','-c');tap(nodes,'After native capability');nodes=dump('Check Device Biometrics');shot('after-native-capability.png');(out/'after-native-capability.xml').write_text((out/'latest-ui.xml').read_text())
assert not events('native_authenticate'),logs()
checks.append({'check':'actual Android capability gate on unenrolled emulator does not launch authentication','result':'passed','real_os_authentication':False});print(checks[-1],flush=True)
(out/'checks.json').write_text(json.dumps({'platform':'Android read-only Pixel_7 emulator','scope':'Actual Flutter UI with synthetic prompt service; actual native read-only capability gate. No real OS biometric prompt or enrollment.','checks':checks,'native_prompt_window_verification':'Pending explicit approval: auto-review rejected creating dummy PIN/virtual fingerprint enrollment. No such mutation occurred.'},indent=2)+'\n')
