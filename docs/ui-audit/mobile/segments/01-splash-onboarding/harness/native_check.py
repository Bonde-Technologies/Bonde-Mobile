import subprocess,json,re,pathlib,xml.etree.ElementTree as ET
base=['adb','-s','emulator-5554']; out=pathlib.Path('/home/pappy-coder/Projects/bonde/outputs/ui-audit/mobile/segments/01-splash-onboarding/native'); checks=[]
def adb(*args):return subprocess.check_output(base+list(args),text=True)
def dump(expected):
 for attempt in range(3):
  adb('shell','uiautomator','dump','/sdcard/entry_window.xml')
  data=adb('exec-out','cat','/sdcard/entry_window.xml'); nodes=list(ET.fromstring(data).iter('node'))
  labels=[n.attrib.get('text')or n.attrib.get('content-desc')for n in nodes]
  if expected in labels:
   (out/'latest-ui.xml').write_text(data);return nodes
 raise AssertionError((expected,labels))
def tap(nodes,label):
 node=next(n for n in nodes if label in [n.attrib.get('text'),n.attrib.get('content-desc')]);v=list(map(int,re.findall(r'\d+',node.attrib['bounds'])));adb('shell','input','tap',str((v[0]+v[2])//2),str((v[1]+v[3])//2))
def screen(name):
 with open(out/name,'wb')as f:subprocess.run(base+['exec-out','screencap','-p'],stdout=f,check=True)
def launch(route,expected):
 adb('shell','am','force-stop','com.bonde.dev');adb('shell','am','start','-W','-n','com.bonde.dev/com.bonde.MainActivity','--es','route',route);return dump(expected)
n=launch('/splash-preview','AI-POWERED WALLET');screen('splash-android.png');n=launch('/onboarding','Your AI Wallet');screen('onboarding-01-android.png');tap(n,'Next');n=dump('Spend your way');screen('onboarding-02-android.png');tap(n,'Next');n=dump("You're In Control");screen('onboarding-03-android.png');checks.append('Next advances through all three pages; final slide has Sign UP and Login')
assert not any('Skip' in [x.attrib.get('text'),x.attrib.get('content-desc')]for x in n)
adb('shell','input','keyevent','4');n=dump('Spend your way');screen('onboarding-02-after-system-back.png');adb('shell','input','keyevent','4');n=dump('Your AI Wallet');checks.append('Android system Back returns3→2→1 without exiting')
tap(n,'Skip');dump('LOGIN DESTINATION');checks.append('Skip reaches isolated Login destination')
n=launch('/','Your AI Wallet');checks.append('Cold-start native launch→Flutter Splash→Onboarding succeeds')
pid=adb('shell','pidof','com.bonde.dev').strip();logs=adb('logcat','-d','--pid='+pid,'-s','flutter:I');assert logs.count('ENTRY_SPLASH_COMPLETED')==1;checks.append('One Splash completion callback in the cold-start process')
for label,expected in [('Sign UP','REGISTER DESTINATION'),('Login','LOGIN DESTINATION')]:
 n=launch('/onboarding','Your AI Wallet')
 for title in ['Spend your way',"You're In Control"]:tap(n,'Next');n=dump(title)
 tap(n,label);dump(expected);checks.append('Final '+label+' reaches isolated '+expected)
result={'platform':'Android emulator, Pixel_7 / API'+adb('shell','getprop','ro.build.version.sdk').strip(),'scope':'Isolated native preview compiled with current entry screens and actual Android launch resources; no auth/backend/account actions','passed':len(checks),'checks':checks,'physical_device':False,'ios_runtime':'not_available_on_Linux','screenshots':sorted(p.name for p in out.glob('*.png'))};(out/'checks.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
