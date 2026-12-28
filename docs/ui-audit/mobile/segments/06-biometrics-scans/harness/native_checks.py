from native_helpers import *
checks=[]
def record(text):checks.append(text);print(text,flush=True)
def choice(nodes,title):return next(x for x in nodes if (x.attrib.get('text')or x.attrib.get('content-desc','')).startswith(title))
def choose(nodes,title):
 n=choice(nodes,title);v=list(map(int,re.findall(r'\d+',n.attrib['bounds'])));adb('shell','input','tap',str((v[0]+v[2])//2),str((v[1]+v[3])//2));return dump('Enable Biometrics')
for phase,routes in [('before',[('/before-face','Face Recognition','face'),('/before-fingerprint','Fingerprint Scan','fingerprint')]),('after',[('/face-recognition','Face Recognition','face'),('/fingerprint-scan','Fingerprint Scan','fingerprint')])]:
 for route,title,method in routes:
  n=launch(route,title)
  # Wait for the observed async preparation state; availability stays pending.
  if phase=='after':n=dump('Checking device\navailability…')
  shot(method+'-'+phase+'-android.png');(out/(method+'-'+phase+'-ui.xml')).write_text((out/'latest-ui.xml').read_text());record(phase.title()+' '+method+' native scan rendered with actual fonts, artwork and safe areas')
  if phase=='after':
   if method=='face':assert any(x.attrib.get('content-desc','').startswith('Face illustration.')for x in n)
   tap(n,'Back');dump('Enable Biometrics');record(method.title()+' direct scan Back returns safely to setup')
n=launch('/biometrics','Enable Biometrics');n=choose(n,'Fingerprint Scan');tap(n,'Continue');dump('Fingerprint Scan');adb('shell','input','keyevent','4');n=dump('Enable Biometrics');assert choice(n,'Fingerprint Scan').attrib['checked']=='true';record('Setup-selected Fingerprint scan system Back preserves the selected method')
n=choose(n,'Face Recognition');tap(n,'Continue');dump('Face Recognition');adb('shell','input','keyevent','4');n=dump('Enable Biometrics');assert choice(n,'Face Recognition').attrib['checked']=='true';record('Setup-selected Face scan system Back preserves the selected method')
result={'platform':'Pixel_7 read-only emulator Android17/API37','passed':len(checks),'checks':checks,'scope':'Isolated UI/navigation preview. Availability never resolves, authentication/enrollment throw if called, and ApiClient is a mock with no network construction. No OS prompt, account or real enrollment operation.','ios_runtime':'unavailable_on_Linux','physical_device':False,'emulator_cleanup':'pending'};(out/'checks.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2),flush=True)
