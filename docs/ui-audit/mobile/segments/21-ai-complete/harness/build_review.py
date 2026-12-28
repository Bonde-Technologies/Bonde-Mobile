from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import json,hashlib,subprocess,html,re,shutil
r=Path(__file__).resolve().parents[6];b=r/'docs/ui-audit/mobile/segments/21-ai-complete';p=r/'docs/ui-audit/mobile'
assert (r/'pubspec.yaml').exists(),r
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';regular=ImageFont.truetype(font,16);bold=ImageFont.truetype(font,19)
def pair(name,one,two,title,labels=('Before','After')):
 paths=[b/'before'/one,b/'after'/two]
 if not all(v.exists() for v in paths):return
 ims=[Image.open(v).convert('RGB') for v in paths];w=sum(v.width for v in ims)+48;h=max(v.height for v in ims)+100
 canvas=Image.new('RGB',(w,h),'#ececec');d=ImageDraw.Draw(canvas);d.text((16,12),title,font=bold,fill='#171719');x=16
 for label,im in zip(labels,ims):d.text((x,44),label,font=regular,fill='#333333');canvas.paste(im,(x,78));x+=im.width+16
 canvas.save(b/name)
base='390x844-1.0-k0-'
pair('comparison-full.png',base+'ai-welcome.png',base+'ai-welcome.png','AI welcome — full screen')
pair('comparison-review.png',base+'ai-retail-actions.png',base+'ai-retail-actions.png','Retail review — full screen')
pair('comparison-checkout.png',base+'ai-payment-confirmed.png',base+'ai-card-selected.png','Assisted checkout — full screen',('Before: delivery confirmed','After: card selected'))
pair('comparison-results.png',base+'ai-service-succeeded.png',base+'ai-service-succeeded.png','Provider-confirmed bill result')
pair('comparison-credits.png',base+'ai-credits-20.png',base+'ai-credit-panel-20.png','Credit usage — new panel',('Before: credit strip','After: usage panel open'))
pair('comparison-history.png',base+'ai-history.png',base+'ai-history.png','Chat history — full screen')
pair('comparison-responsive.png','320x568-2.0-k0-ai-welcome.png','320x568-2.0-k0-ai-welcome.png','Compact phone · 200% text')
pair('comparison-landscape.png','844x390-2.0-k0-ai-typing.png','844x390-2.0-k0-ai-typing.png','Notched landscape · 200% text')
# Full-resolution source images remain unmodified; no mockup artwork is generated.
records=[]
for phase in ['before','after']:
 for f in sorted((b/phase).glob('*.png')):
  size=Image.open(f).size
  records.append({'path':str(f.relative_to(b)),'phase':phase,'width':size[0],'height':size[1],'sha256':hashlib.sha256(f.read_bytes()).hexdigest()})
(b/'capture-manifest.json').write_text(json.dumps({'renderer':'Flutter widgets;controlled fixtures;bundled fonts/assets','system_ui':'OS status/navigation bars and actual keyboard omitted;safe areas/viewInsets simulated','records':records},indent=2)+'\n')
changes=json.loads((b/'changes.json').read_text())
configs=['390x844-1.0-k0','320x568-1.0-k0','360x640-1.5-k0','414x896-1.0-k0','430x932-2.0-k0','568x320-1.0-k0','600x960-1.5-k0','320x568-2.0-k0','844x390-1.0-k0','844x390-2.0-k0','390x844-1.0-k300']
sections=[]
for cfg in configs:
 files={phase:{v.stem.removeprefix(cfg+'-'):v for v in (b/phase).glob(cfg+'-*.png')} for phase in ['before','after']}
 scenes=sorted(set(files['before'])|set(files['after']))
 cards=[]
 for scene in scenes:
  cols=[]
  for phase in ['before','after']:
   f=files[phase].get(scene)
   cols.append(f'<div><h4>{phase.title()}</h4>'+ (f'<a href="{f.relative_to(b)}"><img loading="lazy" src="{f.relative_to(b)}" alt="{phase}: {html.escape(scene)} at {cfg}"></a>' if f else '<p>No matching baseline state: new supported UI or additional after-state capture.</p>')+'</div>')
  cards.append(f'<article><h3>{html.escape(scene)}</h3><div class="pair">'+''.join(cols)+'</div></article>')
 sections.append(f'<details><summary>{cfg}: {len(scenes)} complete-screen states</summary>'+''.join(cards)+'</details>')
links=[('1223-16500','Welcome'),('1223-16544','Typing'),('1223-16567','Thinking'),('1223-16455','History'),('1249-17275','Review'),('1269-20030','Preparing payment'),('1812-29250','Saved cards'),('1951-18370','Address chooser'),('1855-43109','Credits')]
refs=' · '.join(f'<a href="https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id={n}">{label}</a>' for n,label in links)
rows=''.join(f'<tr><th>{id}</th><td>{html.escape(detail)}</td></tr>' for id,detail in changes.items())
(b/'review.html').write_text('''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>AI: complete segment review</title><style>body{margin:24px auto;max-width:1180px;padding:0 16px;font:16px/1.6 system-ui;background:#f4f4f4;color:#1b1b1b}a{color:#a32f00}h1,h2,h3{line-height:1.25}.pair{display:grid;grid-template-columns:1fr 1fr;gap:16px}.pair img{max-width:100%;max-height:920px;object-fit:contain;object-position:top;background:#141313}article{padding:18px;background:white;margin:20px 0;border:1px solid #ccc;border-radius:12px}summary{padding:16px;background:#e9ded7;cursor:pointer;margin:12px 0}th,td{padding:10px;border:1px solid #ccc;vertical-align:top;text-align:left}table{border-collapse:collapse;width:100%}.hero{width:100%;max-width:828px}@media(max-width:600px){.pair{grid-template-columns:1fr}}</style><h1>AI — complete screen and related flows</h1><p>2026-12-27 · feat/mobile-figma-ui-remediation · supported implementation complete;visual/native/live approval pending.</p><p>Approved scope: assisted merchant checkout;bundled Inter Medium welcome heading. All438 earlier finding objects are preserved;AI-036–039 bring the audit to442.</p><p><a href="review.json">Verification and limitations</a> · <a href="changes.json">All39 updates</a> · <a href="capture-manifest.json">Image provenance</a> · <a href="../../next-segment-agent-cards.md">Next: Agent Cards37 (not started)</a></p><h2>Figma references</h2><p>'''+refs+'''</p><h2>Before / after</h2><img class="hero" src="comparison-full.png" alt="Full-screen welcome before and after"><p>All source screenshots below render actual archived/current Flutter widgets. Changes in visible scroll position or modal state are labelled by scene. OS bars/actual keyboard are omitted. Native WebView and financial/provider behavior are not signed off by these images.</p><h2>Documented integration exceptions</h2><p>Automatic retail checkout,merchant-account linking/consent,generic retail execution/receipt outcomes and verified retail checkout URLs are absent upstream. The interface uses manual checkout and distinguishes approval from completion. History status and absent fare/refund metadata are not fabricated. Inter is the user-approved font fallback.</p><h2>Complete responsive gallery</h2>'''+''.join(sections)+'<h2>Finding-by-finding implementation notes</h2><table>'+rows+'</table>')
print('Gallery source images:',len(records),'before',sum(v['phase']=='before' for v in records),'after',sum(v['phase']=='after' for v in records))
