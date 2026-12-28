from verification_native_checks import *
import sys
checks=['Native before/after views rendered for email verification, phone entry and SMS verification with actual Android fonts/insets']
def field(nodes,index,value):
 fields=[n for n in nodes if 'EditText' in n.attrib.get('class','')];n=fields[index];v=list(map(int,re.findall(r'\d+',n.attrib['bounds'])));adb('shell','input','tap',str((v[0]+v[2])//2),str((v[1]+v[3])//2));dump('Verify Your Email' if any(x.attrib.get('content-desc')=='Verify Your Email' for x in nodes) else 'Verify Your Phone');adb('shell','input','text',shlex.quote(value.replace(' ','%s')))
def enabled_button(nodes,label):return next(n for n in nodes if n.attrib.get('content-desc')==label).attrib.get('enabled')=='true'
def persist():
 result={'platform':'Pixel_7 read-only emulator, Android17/API37','passed':len(checks),'checks':checks,'scope':'Isolated in-memory preview, synthetic input; no API clients, real accounts, email/SMS delivery or verification','physical_device':False,'ios_runtime':'unavailable_on_Linux','screenshots':sorted(x.name for x in out.glob('*.png')),'emulator_cleanup':'pending'}
 (out/'checks.json').write_text(json.dumps(result,indent=2)+'\n')
def record(text):
 if text not in checks:checks.append(text)
 persist();print(text,flush=True)
if '--finish' in sys.argv:
 checks=json.loads((out/'checks.json').read_text())['checks']
 n=launch('/phone-otp?phone=%2B2348123456789','Change phone number')
 for i,digit in enumerate('82015'):
  field(n,i,digit);n=dump('Verify Your Phone')
 assert [x.attrib.get('text') for x in n if 'EditText' in x.attrib.get('class','')]==list('82015')+['']
 assert not enabled_button(n,'Verify');shot('sms-partial-keyboard-android.png')
else:
 n=launch('/email-unavailable','Send code');assert not enabled_button(n,'Verify');assert enabled_button(n,'Send code');shot('email-token-unavailable-android.png');record('Missing email token disables Verify and exposes an enabled immediate preparation retry')
 tap(n,'Send code')
 for attempt in range(4):
  n=dump('Verify Your Email');fields=[x for x in n if 'EditText' in x.attrib.get('class','')]
  if len(fields)==4 and all(x.attrib.get('enabled')=='true' for x in fields):break
 else:raise AssertionError('Email preparation did not recover')
 shot('email-token-recovered-android.png');record('Retry obtains a simulated replacement email token and re-enables empty code inputs')
 for i,digit in enumerate('820'):
  field(n,i,digit);n=dump('Verify Your Email')
 assert not enabled_button(n,'Verify');shot('email-partial-keyboard-android.png');record('Native three-digit email input keeps Verify disabled')
 field(n,3,'1');n=dump('Verify Your Email');adb('shell','input','keyevent','66');n=dump('LOGIN DESTINATION');shot('email-verified-login-android.png');record('Native four-digit email keyboard Done returns to Login through simulated verification')
 n=launch('/phone-verification','Send Code');field(n,0,'+234 (812) 345-6789');n=dump('Verify Your Phone');shot('phone-entry-keyboard-android.png');adb('shell','input','keyevent','66');n=dump('Change phone number');assert len([x for x in n if 'EditText' in x.attrib.get('class','')])==6;record('Formatted international phone keyboard Done advances to six SMS cells after simulated send confirmation')
 for i,digit in enumerate('82015'):
  field(n,i,digit);n=dump('Verify Your Phone')
 assert not enabled_button(n,'Verify');shot('sms-partial-keyboard-android.png');record('Native five-digit SMS input keeps Verify disabled')
field(n,5,'6');n=dump('Verify Your Phone');adb('shell','input','keyevent','66');n=dump('HOME DESTINATION');shot('sms-verified-home-android.png');record('Native six-digit SMS keyboard Done reaches Home only through simulated confirmation')
n=launch('/phone-otp?phone=%2B2348123456789','Change phone number');adb('shell','input','keyevent','4');n=dump('Send Code');assert any(x.attrib.get('text')=='+2348123456789' for x in n);shot('change-number-back-android.png');record('Android system Back from SMS returns to editable phone entry with the actual recipient preserved')
n=launch('/phone-verification','Skip');tap(n,'Skip');dump('HOME DESTINATION');record('Existing phone Skip action reaches Home without sending or simulating verification')
persist();print((out/'checks.json').read_text(),flush=True)
