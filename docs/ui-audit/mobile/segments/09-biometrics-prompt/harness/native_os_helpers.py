import json,os,pathlib,re,subprocess,time,xml.etree.ElementTree as E
BASE=[os.environ.get('ADB','/home/pappy-coder/Android/Sdk/platform-tools/adb'),'-s',os.environ.get('ANDROID_SERIAL','emulator-5554')]
OUT=pathlib.Path(__file__).resolve().parents[1]/'native-os'
OUT.mkdir(parents=True,exist_ok=True)
def adb(*args):return subprocess.check_output(BASE+list(args),text=True,timeout=45)
def labels(nodes):return [n.attrib.get('text')or n.attrib.get('content-desc')or ''for n in nodes]
def dump(expected=None,attempts=30):
 last=[]
 for _ in range(attempts):
  try:r=adb('shell','uiautomator','dump','--compressed','/sdcard/native-os.xml')
  except (subprocess.CalledProcessError,subprocess.TimeoutExpired):time.sleep(.5);continue
  if 'dumped'not in r.lower():time.sleep(.3);continue
  raw=adb('exec-out','cat','/sdcard/native-os.xml')
  try:nodes=list(E.fromstring(raw).iter('node'))
  except E.ParseError:continue
  last=labels(nodes)
  if "System UI isn't responding" in last and 'Wait' in last:tap(nodes,'Wait');continue
  if expected is None or any(v==expected or v.startswith(expected+'.')for v in last):
   (OUT/'latest-ui.xml').write_text(raw);return nodes
  time.sleep(.3)
 raise AssertionError((expected,last))
def tap(nodes,label):
 n=next(n for n in nodes if label in[n.attrib.get('text'),n.attrib.get('content-desc')]);tap_node(n)
def tap_node(n):
 x1,y1,x2,y2=map(int,re.findall(r'\d+',n.attrib['bounds']));adb('shell','input','tap',str((x1+x2)//2),str((y1+y2)//2))
def shot(name):
 with (OUT/name).open('wb')as f:subprocess.run(BASE+['exec-out','screencap','-p'],stdout=f,check=True,timeout=45)
def save_ui(name): (OUT/name).write_text((OUT/'latest-ui.xml').read_text())
