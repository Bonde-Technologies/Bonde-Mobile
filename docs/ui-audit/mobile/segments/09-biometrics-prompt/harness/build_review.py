from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json,hashlib,html
base=Path(__file__).resolve().parents[1];font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
for method,scene in [('device','launch'),('device','background'),('face','launch'),('fingerprint','launch')]:
 c=Image.new('RGB',(816,960),'#141313');d=ImageDraw.Draw(c);d.text((12,8),f'{method.title()}: {"300ms after opening" if scene=="launch" else "Late reply after background"}',font=ImageFont.truetype(font,20),fill='white');d.text((12,36),'Controlled service; OS dialog is not shown.',font=ImageFont.truetype(font,14),fill='#bdbdbd')
 for phase,x in [('before',12),('after',414)]:
  d.text((x,60),phase.title(),font=ImageFont.truetype(font,16),fill='#ff6b00');c.paste(Image.open(base/phase/f'{method}-{scene}-top-390x844.png').convert('RGB'),(x,90))
 c.save(base/f'comparison-{method}-{scene}.png')
sizes=['390x844','320x568','360x640-text150','414x896','430x932-text200','568x320-landscape','600x960-foldable','320x568-text200','844x390-notched','844x390-notched-text200'];methods=['device','face','fingerprint'];scenes=['launch','canceled','background'];manifest=[]
for phase in ['before','after']:
 for method in methods:
  for scene in scenes:
   for size in sizes:
    for position in ['top','action']:
     p=base/phase/f'{method}-{scene}-{position}-{size}.png';assert p.exists(),p
     with Image.open(p)as im:assert im.size==(int(size.split('x')[0]),int(size.split('x')[1].split('-')[0]))
     manifest.append({'path':str(p.relative_to(base)),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()})
(base/'capture-manifest.json').write_text(json.dumps({'cases_per_phase':90,'png_per_phase':180,'configurations':sizes,'methods':methods,'scenes':scenes,'fonts':['Geist','Inter','MaterialIcons'],'captures':manifest},indent=2)+'\n')
opts=lambda values:''.join(f'<option>{html.escape(x)}</option>'for x in values)
page='''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Biometrics prompt review</title><style>body{background:#141313;color:#eee;font:16px/1.5 system-ui;margin:24px auto;padding:0 16px;max-width:1100px}a{color:#ff8b51}select{font:inherit;background:#232225;color:white;padding:8px;max-width:100%}label{display:inline-block;margin:8px}.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}.pair img{max-width:100%;height:auto}h1,h2{line-height:1.2}.summary{width:100%;max-width:816px}figure{margin:12px 0}code{overflow-wrap:anywhere}@media(max-width:540px){.pair{grid-template-columns:1fr}}</style>
<h1>Native Biometrics prompt timing and cancellation</h1><p>Branch <code>feat/mobile-figma-ui-remediation</code>. Baseline <code>5f17341</code>. Implementation complete; visual review and genuine OS prompt verification pending.</p>
<p>Removed the 2800ms preparation gate. The first scan frame checks capability and invokes the owned authentication service. Back/dispose/background/cover stop only that attempt; canceled/late replies cannot start enrollment. Resume requires explicit retry. Mere inactive remains valid for native UI. Visibility-scoped retry intent prevents a stale tap from reopening authentication.</p>
<p>Rechecked Figma’s <a href="https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=408-18872">plain setup</a> and <a href="https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=356-10011">system-dialog variant</a>. Retain the reviewed shield/Not Right Now variant and genuine OS-owned permissions. No fake Allow dialog or app camera is drawn. Static frame properties do not certify prototype timing or iOS prompt placement.</p>
<h2>Evidence boundary</h2><p>Widget captures use real fonts/assets and controlled services. System dialogs/bars are absent. Launch captures are300ms after opening. In the background case, a synthetic late successful reply arrives after pausing: the baseline resumes enrollment; the update ignores it and requires Try Again. These images do not claim real biometric authentication.</p>
<p>Automatic approval review rejected setting a dummy PIN/enrolling a virtual fingerprint in the disposable read-only emulator, citing the retained no-enrollment restriction. No such mutation occurred. Actual OS-window prompt timing/cancellation requires explicit approval for that setup. Controlled local_auth/channel tests, synthetic Android UI flows and read-only capability checks are separate evidence. Physical/iOS verification remains pending.</p>
<h2>Before and after</h2>'''
for method,scene in [('device','launch'),('device','background'),('face','launch'),('fingerprint','launch')]:page+=f'<p><img class="summary" src="comparison-{method}-{scene}.png" loading="lazy" alt="{method} {scene} before and after"></p>'
page+='<h2>Responsive comparison</h2><p>90 cases per phase, 180 PNGs per phase. Top/action positions demonstrate scrolling on short, notched/landscape, foldable and large-text screens.</p>'
for id,values in [('method',methods),('scene',scenes),('size',sizes),('position',['top','action'])]:page+=f'<label>{id.title()} <select id="{id}">{opts(values)}</select></label>'
page+='<div class="pair">'
for phase in ['before','after']:page+=f'<figure><figcaption>{phase.title()}</figcaption><img id="{phase}" alt="{phase} app capture"></figure>'
page+='</div><script>function update(){const v=id=>document.getElementById(id).value;for(const p of ["before","after"])document.getElementById(p).src=`${p}/${v("method")}-${v("scene")}-${v("position")}-${v("size")}.png`;}for(const s of document.querySelectorAll("select"))s.onchange=update;update();</script>'
page+='<h2>Android smoke checks</h2><p>Synthetic service on the real Flutter Android renderer, plus a read-only actual capability gate. No OS credential/enrollment mutation or biometric prompt verification.</p><div class="pair">'
for phase in ['before','after']:page+=f'<figure><figcaption>{phase.title()} pending synthetic prompt</figcaption><img loading="lazy" src="native/{phase}-pending.png" alt="Android {phase} synthetic prompt host"></figure>'
page+='</div><p><a href="native/checks.json">Android checks and synthetic delays</a> · <a href="review.json">Review record</a> · <a href="capture-manifest.json">Capture hashes</a> · <a href="../../next-fix-biometrics-enrollment.md">Next fix details</a></p><h2>Next: enrollment consistency and recovery</h2><p>BIO-034: the server metadata report can succeed while the subsequent local preference write fails, or the route/app is interrupted. Define recoverable ordering, acknowledgement, retry/compensation and reconciliation before showing success. Preserve session/passcode gates, DEVICE metadata and genuine OS confirmation. Saving/recovery UI needs its own responsive before/after pass.</p>'
(base/'review.html').write_text(page);print('Verified360 screenshots and generated four comparisons/gallery.')
