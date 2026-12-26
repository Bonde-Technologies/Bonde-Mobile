import subprocess,json,re,pathlib,os,shlex,xml.etree.ElementTree as E
base=[os.environ.get('ADB','adb'),'-s',os.environ.get('ANDROID_SERIAL','emulator-5554')]
out=pathlib.Path(__file__).resolve().parents[1]/'native'
out.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(base+list(args),text=True)
def dump(expected):
 for attempt in range(5):
  adb('shell','uiautomator','dump','/sdcard/verification_window.xml')
  raw=adb('exec-out','cat','/sdcard/verification_window.xml')
  try:nodes=list(E.fromstring(raw).iter('node'))
  except E.ParseError:continue
  labels=[n.attrib.get('text')or n.attrib.get('content-desc')for n in nodes]
  if "System UI isn't responding" in labels and 'Wait' in labels:
   tap(nodes,'Wait');continue
  if expected in labels:
   (out/'latest-ui.xml').write_text(raw);return nodes
 raise AssertionError((expected,labels))
def tap(nodes,label):
 n=next(n for n in nodes if label in [n.attrib.get('text'),n.attrib.get('content-desc')]);v=list(map(int,re.findall(r'\d+',n.attrib['bounds'])));adb('shell','input','tap',str((v[0]+v[2])//2),str((v[1]+v[3])//2))
def shot(name):
 with open(out/name,'wb')as f:subprocess.run(base+['exec-out','screencap','-p'],stdout=f,check=True)
def launch(route,expected):
 adb('shell','am','force-stop','com.bonde.dev');adb('shell','am','start','-W','-n','com.bonde.dev/com.bonde.MainActivity','--es','route',shlex.quote(route));return dump(expected)
if __name__ == '__main__':
 for phase,routes in [('before',[('/before-email','Verify Your Email','email'),('/before-phone','Verify Your Phone Number','phone'),('/before-sms','Enter Code','sms')]),('after',[('/verify-email?email=audit@example.com&token=synthetic-ticket','Verify Your Email','email'),('/phone-verification','Verify Your Phone','phone'),('/phone-otp?phone=%2B2348123456789','Verify Your Phone','sms')])]:
  for route,title,screen in routes:
   nodes=launch(route,title);shot(screen+'-'+phase+'-android.png');(out/(screen+'-'+phase+'-ui.xml')).write_text((out/'latest-ui.xml').read_text());print('CAPTURED '+screen+' '+phase,flush=True)
 print('All six native verification before/after screens captured.',flush=True)
