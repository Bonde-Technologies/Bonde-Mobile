from native_os_helpers import *
import queue,threading,statistics
MENU='APPROVED EMULATOR NATIVE OS TEST'
REASON='Confirm biometric sign-in on Bonde using your device prompt.'
def logs():return adb('logcat','-d','-v','brief','-s','flutter')
def trace():
 result=[]
 for line in logs().splitlines():
  m=re.search(r'NATIVE_OS_AUDIT (\d+) seq=(\d+) scenario=(\S+) event=(\S+) elapsedMs=(-?\d+)',line)
  if m:result.append(dict(epoch_ms=int(m[1]),seq=int(m[2]),scenario=m[3],event=m[4],elapsed_ms=int(m[5])))
 return result
class WindowEvents:
 def __init__(self):
  self.lines=[];self.q=queue.Queue();self.p=subprocess.Popen(BASE+['shell','uiautomator','events'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,bufsize=1)
  def read():
   for line in self.p.stdout:self.lines.append(line.rstrip());self.q.put(line.rstrip())
  self.t=threading.Thread(target=read,daemon=True);self.t.start()
  # Connection supplies the current window event before the test tap.
  self.q.get(timeout=25)
 def native_window(self,timeout=25):
  end=time.monotonic()+timeout
  while time.monotonic()<end:
   line=self.q.get(timeout=max(.1,end-time.monotonic()))
   if 'TYPE_WINDOW_STATE_CHANGED' in line and 'PackageName: com.android.systemui;' in line and ('Authentication required' in line or 'BiometricPrompt' in line):
    return line
  raise AssertionError(('No SystemUI window event',self.lines))
 def stop(self):
  self.p.terminate()
  try:self.p.wait(timeout=5)
  except subprocess.TimeoutExpired:self.p.kill();self.p.wait()
  self.t.join(timeout=2)
  time.sleep(.5)
def clock_offset():
 # One shell session; /proc/uptime resolution is10ms. Device stays awake.
 values=adb('shell','date +%s%3N\ncat /proc/uptime').splitlines()
 return int(values[0])-round(float(values[1].split()[0])*1000)
def capture_prompt(nodes,label,name):
 adb('logcat','-c');observer=WindowEvents()
 try:
  tap(nodes,label);window=observer.native_window();offset=clock_offset()
 finally:observer.stop()
 windows=adb('shell','dumpsys','window','windows')
 block=re.search(r'Window #\d+ Window\{[^\n]*BiometricPrompt\}:[\s\S]*?(?=\n  Window #|\Z)',windows)
 assert block and 'package=com.android.systemui' in block[0] and 'isOnScreen=true' in block[0],windows[-2000:]
 (OUT/f'{name}-events.txt').write_text('\n'.join(observer.lines)+'\n')
 (OUT/f'{name}-window.txt').write_text(block[0])
 records=trace();start=next(x for x in records if x['event']=='continue');request=next(x for x in records if x['event']=='native_authenticate');t=int(re.search(r'EventTime: (\d+)',window)[1]);delay=offset+t-start['epoch_ms']
 assert delay>=request['elapsed_ms']-30,(delay,request)
 data={'scenario':request['scenario'],'request_delay_ms':request['elapsed_ms'],'systemui_window_event_delay_ms':delay,'systemui_event':window,'clock_offset_epoch_ms':offset,'clock_resolution_ms':10,'trace':records,'secure_capture': 'SECURE' in block[0]}
 print(json.dumps({k:v for k,v in data.items()if k not in ['trace','ui_labels','systemui_event']}),flush=True)
 return None,data

def window_present():
 windows=adb('shell','dumpsys','window','windows')
 block=re.search(r'Window #\d+ Window\{[^\n]*BiometricPrompt\}:[\s\S]*?(?=\n  Window #|\Z)',windows)
 return bool(block and 'package=com.android.systemui' in block[0] and 'isOnScreen=true' in block[0] and 'Surface: shown=true' in block[0])
def wait_window(present,timeout=15):
 end=time.monotonic()+timeout
 while time.monotonic()<end:
  if window_present()==present:return
  time.sleep(.2)
 raise AssertionError(('Native window visibility',present,trace()))
def no_effects(records):
 assert not any(r['event'] in ['mock_metadata_report','in_memory_preference'] for r in records),records
 assert not any(r['event']=='native_result_success'for r in records),records
def return_menu():
 for _ in range(6):
  nodes=dump();ls=labels(nodes)
  if MENU in ls:return nodes
  if 'Close result'in ls:tap(nodes,'Close result')
  elif 'Return to scan'in ls:tap(nodes,'Return to scan')
  elif 'Back'in ls:tap(nodes,'Back')
  elif 'Return to preview'in ls:tap(nodes,'Return to preview')
  else:raise AssertionError(ls)
 raise AssertionError('Did not return to test menu')
def cancel_with_back(name):
 adb('shell','input','keyevent','KEYCODE_BACK');wait_window(False)
 nodes=dump('Verification Canceled');shot(f'{name}-canceled.png');save_ui(f'{name}-canceled.xml')
 records=trace();no_effects(records);assert any(r['event']=='native_result_canceled'for r in records),records
 return nodes,records

def run_checks():
 results=[];timings=[]
 for run in range(1,4):
  for phase in ['before','after']:
   nodes=return_menu();_,trial=capture_prompt(nodes,f'Start {phase} native',f'timing-{phase}-{run}')
   assert trial['request_delay_ms'] >=2700 if phase=='before'else trial['request_delay_ms']<2500,trial
   _,records=cancel_with_back(f'timing-{phase}-{run}');trial['after_cancel_trace']=records;timings.append(trial)
   results.append({'check':f'{phase} native timing and OS Back cancellation run{run}','result':'passed','request_delay_ms':trial['request_delay_ms'],'systemui_window_event_delay_ms':trial['systemui_window_event_delay_ms'],'no_enrollment_effects':True});print(results[-1],flush=True)
  (OUT/'timing-progress.json').write_text(json.dumps(timings,indent=2)+'\n')
 # Real negative button, followed by an explicit retry of the same scan.
 _,_=capture_prompt(return_menu(),'Start after native','negative-cancel')
 native=dump('Cancel');tap(native,'Cancel');wait_window(False);nodes=dump('Verification Canceled');shot('after-negative-cancel.png');save_ui('after-negative-cancel.xml');no_effects(trace())
 tap(nodes,'Try Again');wait_window(True);records=trace();assert len([r for r in records if r['event']=='native_authenticate'])==2,records
 cancel_with_back('after-explicit-retry');results.append({'check':'native Cancel button and explicit retry open exactly one new prompt','result':'passed'});print(results[-1],flush=True)
 # A genuine Home/background transition must not resurrect the native window.
 capture_prompt(return_menu(),'Start after native','background-open')
 adb('shell','input','keyevent','KEYCODE_HOME');wait_window(False)
 adb('shell','am','start','-W','-n','com.bonde.dev/com.bonde.MainActivity')
 nodes=dump('Try Again');time.sleep(2);assert not window_present();records=trace();no_effects(records);assert len([r for r in records if r['event']=='native_authenticate'])==1,records
 shot('after-background-return.png');save_ui('after-background-return.xml')
 tap(nodes,'Try Again');wait_window(True);records=trace();assert len([r for r in records if r['event']=='native_authenticate'])==2,records
 cancel_with_back('after-background-retry');results.append({'check':'native background cancellation, no auto-resume prompt, explicit retry works','result':'passed'});print(results[-1],flush=True)
 # Harness timers replace/cover the route while the real OS prompt owns input.
 for mode,title in [('after-exit',MENU),('after-cover','CONTROLLED COVER ROUTE')]:
  capture_prompt(return_menu(),f'Start {mode} native',mode)
  wait_window(False,timeout=16);nodes=dump(title);records=trace();no_effects(records)
  assert len([r for r in records if r['event']=='native_stop'])==1,records
  assert len([r for r in records if r['event']=='native_authenticate'])==1,records
  shot(f'{mode}-closed.png');save_ui(f'{mode}-closed.xml')
  if mode=='after-cover':
   tap(nodes,'Return to scan');nodes=dump('Try Again');time.sleep(1);assert not window_present();no_effects(trace());shot('after-cover-return.png');save_ui('after-cover-return.xml')
  results.append({'check':f'{mode} cancels the owned native prompt once and never enrolls','result':'passed'});print(results[-1],flush=True)
 # An unmatched virtual sensor input cannot produce app success/reporting.
 capture_prompt(return_menu(),'Start after native','unmatched-fingerprint')
 adb('emu','finger','touch','2');time.sleep(.7);adb('emu','finger','remove');assert window_present();no_effects(trace());cancel_with_back('unmatched-fingerprint')
 results.append({'check':'unmatched virtual fingerprint does not grant app success or enrollment','result':'passed'});print(results[-1],flush=True)
 # Only a matched virtual fingerprint may reach the mocked commit boundary.
 capture_prompt(return_menu(),'Start after native','matched-fingerprint')
 adb('emu','finger','touch','1');time.sleep(.3);adb('emu','finger','remove');wait_window(False)
 nodes=dump('Biometrics Enabled');records=trace();events=[r['event']for r in records]
 assert events.count('native_result_success')==1 and events.count('mock_metadata_report')==1 and events.count('in_memory_preference')==1,records
 assert events.index('native_result_success')<events.index('mock_metadata_report')<events.index('in_memory_preference'),events
 shot('after-matched-success.png');save_ui('after-matched-success.xml')
 results.append({'check':'matched virtual fingerprint reaches one mocked report/preference only after genuine OS success','result':'passed'});print(results[-1],flush=True)
 summary={phase:{'request_delay_ms':[t['request_delay_ms']for t in timings if t['scenario']==phase],'systemui_window_event_delay_ms':[t['systemui_window_event_delay_ms']for t in timings if t['scenario']==phase]}for phase in ['before','after']}
 for phase in summary:
  for key,values in list(summary[phase].items()):summary[phase]['median_'+key]=statistics.median(values)
 data={'platform':'Android17 Pixel_7 x86_64 disposable -read-only -no-snapshot emulator','authorization':'User approved dummy PIN and virtual fingerprint in this emulator only.','baseline_source':'5f17341 archived scan/service; fixed current production source (source hashes in review record)','scope':'Genuine local_auth/SystemUI biometric prompts; dummy virtual fingerprint. No real account/API/persistent app preference writes.','capture_protection':'SystemUI BiometricPrompt has SECURE flag. Native dialog captures are black and are not reconstructed; post-cancellation/success app screenshots and OS window metadata are supplied.','timing_method':'Dart request logs and SystemUI accessibility window-state events. EventTime aligned with emulator epoch and /proc/uptime (10ms resolution); emulator stayed awake. Window event is a visibility signal, not a physical-display benchmark.','timing_summary':summary,'timing_trials':timings,'checks':results,'success_trace':records,'limitations':['Virtual fingerprint and emulator only; physical Android and iOS remain unverified.','App enrollment effects mocked; BIO-034 server/local persistence recovery remains separate.']}
 (OUT/'checks.json').write_text(json.dumps(data,indent=2)+'\n');print('ALL APPROVED NATIVE OS CHECKS PASSED',flush=True)

if __name__=='__main__':
 run_checks()
