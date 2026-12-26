from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json,hashlib,html
base=Path(__file__).resolve().parents[1]
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def pair(scene,label):
 canvas=Image.new('RGB',(816,940),'#141313');d=ImageDraw.Draw(canvas)
 d.text((12,10),label,font=ImageFont.truetype(font,20),fill='white')
 for phase,x in [('before',12),('after',414)]:
  d.text((x,42),phase.title(),font=ImageFont.truetype(font,16),fill='#FF6B00')
  im=Image.open(base/phase/f'{scene}-top-390x844.png').convert('RGB');canvas.paste(im,(x,70))
 canvas.save(base/f'comparison-{scene}.png')
for scene,label in [('generic','Device capability: before and after'),('not-enrolled','No device enrollment: before and after'),('canceled','Canceled verification: before and after'),('locked-out','Device lockout: before and after')]: pair(scene,label)
sizes=['390x844','320x568','360x640-text150','414x896','430x932-text200','568x320-landscape','600x960-foldable','320x568-text200','844x390-notched','844x390-notched-text200']
states=['generic','face','fingerprint','no-hardware','not-enrolled','not-ready','unavailable','canceled','temporary-lockout','locked-out']
manifest=[]
for phase in ['before','after']:
 for state in states:
  for size in sizes:
   for position in ['top','action']:
    p=base/phase/f'{state}-{position}-{size}.png';assert p.is_file(),p
    with Image.open(p)as im: assert im.width==int(size.split('x')[0])
    manifest.append({'path':str(p.relative_to(base)),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()})
(base/'capture-manifest.json').write_text(json.dumps({'font_families':['Geist','Inter','MaterialIcons'],'scenarios':states,'configurations':sizes,'cases_per_phase':100,'png_per_phase':200,'captures':manifest},indent=2)+'\n')
options=lambda values:''.join(f'<option>{html.escape(v)}</option>'for v in values)
page='''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Biometrics capability/error review</title>
<style>body{background:#141313;color:#eee;font:16px/1.5 system-ui;margin:24px auto;padding:0 16px;max-width:1100px}a{color:#ff8b51}select{font:inherit;background:#232225;color:white;padding:8px;max-width:100%}label{display:inline-block;margin:8px}.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}.pair img{max-width:100%;height:auto}h1,h2{line-height:1.2}.summary{width:100%;max-width:816px}figure{margin:12px 0}code{overflow-wrap:anywhere}@media(max-width:540px){.pair{grid-template-columns:1fr}}</style>
<h1>Native Biometrics capability and error states</h1><p>Same branch: <code>feat/mobile-figma-ui-remediation</code>. Before source: <code>dc2ac31</code>. Implementation complete; visual approval pending.</p>
<p>Typed capability/authentication outcomes; available choices and generic device verification; enrollment/settings guidance; neutral cancellation; meaningful retry/return actions; truthful DEVICE metadata. Existing session/passcode gates remain in place.</p>
<p>These capability/error variants extend the previously reviewed Figma card/sheet styling. They need visual review. Widget captures use real Geist/Inter fonts and assets, synthetic services and a mock API; OS system bars are absent. Native Android images below include system UI. No real account, enrollment or authentication prompt was used. Physical Android/iOS authentication remains unverified.</p>
<h2>Before and after</h2>'''
for scene in ['generic','not-enrolled','canceled','locked-out']:page+=f'<p><img class="summary" loading="lazy" src="comparison-{scene}.png" alt="Before and after: {scene}"></p>'
page+='<h2>Responsive comparison</h2><p>100 cases per phase, 200 PNGs per phase. Top and action positions show scroll reachability; large-text action images can naturally crop earlier content above the viewport. No layout exceptions were accepted.</p>'
page+=f'<label>State <select id="state">{options(states)}</select></label><label>Screen <select id="size">{options(sizes)}</select></label><label>Scroll position <select id="position">{options(["top","action"])}</select></label><div class="pair">'
for phase in ['before','after']:page+=f'<figure><figcaption>{phase.title()}</figcaption><img id="{phase}" alt="{phase} responsive app capture"></figure>'
page+='</div><script>function update(){for(const p of ["before","after"])document.getElementById(p).src=`${p}/${document.getElementById("state").value}-${document.getElementById("position").value}-${document.getElementById("size").value}.png`;}for(const s of document.querySelectorAll("select"))s.onchange=update;update();</script>'
page+='<h2>Android preview</h2><p>Synthetic UI/state checks on a read-only Pixel_7 emulator. The separate real-capability route only queries the actual plugin; it does not request biometric authentication.</p>'
for scene in ['generic','not-enrolled','locked-out']:
 page+=f'<h3>{html.escape(scene)}</h3><div class="pair">'
 for phase in ['before','after']:page+=f'<figure><figcaption>{phase.title()}</figcaption><img loading="lazy" src="native/{phase}-{scene}.png" alt="Android {phase} {scene}"></figure>'
 page+='</div>'
page+='<p><a href="native/checks.json">Android checks and real capability result</a> · <a href="review.json">Review record</a> · <a href="capture-manifest.json">Capture hashes</a> · <a href="../../next-fix-biometrics-prompt.md">Detailed next fix</a></p><h2>Next: prompt sequence and cancellation</h2><p>BIO-020/021: remove/reconcile the 2800ms preparation before OS authentication, compare the conflicting Figma permission variant, and explicitly own/cancel abandoned native prompts. Verify Back, background/resume and duplicate/late responses before proceeding. BIO-034 enrollment consistency and BIO-025 platform wording/hardware remain later parts.</p>'
(base/'review.html').write_text(page)
print('Verified 400 captures, wrote four comparisons and responsive gallery.')
