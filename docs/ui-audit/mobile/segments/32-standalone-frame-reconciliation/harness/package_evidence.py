from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import hashlib,json,html
b=Path(__file__).resolve().parents[1];r=b.parents[4];d=b.parents[1]
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
records=[]
for phase in ['before','after']:
 for f in sorted((b/phase).glob('*.png')):records.append({'path':str(f.relative_to(b)),'phase':phase,'sha256':sha(f),'dimensions':list(Image.open(f).size)})
(b/'capture-manifest.json').write_text(json.dumps({'baseline':'db0d279','pixel_ratio':1,'configuration_count':11,'records':records},indent=2)+'\n')
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
def pair(name,file,title):
 im1=Image.open(b/'before'/file).convert('RGB');im2=Image.open(b/'after'/file).convert('RGB');w,h=im1.size
 sheet=Image.new('RGB',(w*2+48,h+80),'#eeeeee');draw=ImageDraw.Draw(sheet);draw.text((16,8),title,font=font,fill='#111111');draw.text((16,38),'Before · db0d279',font=font,fill='#111111');draw.text((w+32,38),'After · current source',font=font,fill='#111111');sheet.paste(im1,(16,68));sheet.paste(im2,(w+32,68));sheet.save(b/(name+'.png'))
pair('comparison-streaming','390x844-1.0-k0-streaming-review-top.png','Streaming purchase: review header and attributes')
pair('comparison-ai-review','390x844-1.0-k0-ai-selected-review.png','AI selected product: review presentation')
pair('comparison-ai-list','390x844-1.0-k0-discovery-list.png','AI discovery: separated results and readable Naira')
pair('comparison-home','budgeted-top-390x844.png','Home filled: reconciled; no additional UI change')
pair('comparison-responsive','320x568-2.0-k0-streaming-review-top.png','320px / 200% text: readable stacked review header')
rows=[]
for f in sorted((b/'after').glob('*.png')):
 old=b/'before'/f.name
 before=f'<a href="before/{html.escape(f.name)}"><img loading="lazy" src="before/{html.escape(f.name)}" alt="Before {html.escape(f.stem)}"></a>' if old.exists() else '<p>New selected-item handoff. Previously this compact-row action opened the merchant browser directly. No native WebView was opened for evidence.</p>'
 rows.append(f'<article><h3>{html.escape(f.stem)}</h3><div class="pair"><section><h4>Before</h4>{before}</section><section><h4>After</h4><a href="after/{html.escape(f.name)}"><img loading="lazy" src="after/{html.escape(f.name)}" alt="After {html.escape(f.stem)}"></a></section></div></article>')
refs=json.loads((b/'review.json').read_text())['references'];refhtml=''.join(f'<section><h3>{html.escape(x["name"])} · {x["node"]}</h3><a href="{x["url"]}">Figma node</a><a href="reference/{x["reference"]}"><img src="reference/{x["reference"]}" alt="Original Figma export"></a><p>{html.escape(x["conclusion"])}</p></section>' for x in refs)
(b/'review.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Standalone mobile frame reconciliation</title><style>body{margin:24px;font:16px system-ui;background:#f5f5f5;color:#151515}main{max-width:1250px;margin:auto}.pair,.refs{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:24px}section{min-width:0}img{display:block;width:100%;max-width:430px;height:auto;margin:12px 0}article{border-top:1px solid #aaa;padding:20px 0}h3{overflow-wrap:anywhere}a{color:#9c3300}@media(max-width:650px){.pair,.refs{grid-template-columns:1fr}}</style><main><h1>Home, Streaming Purchase and AI</h1><p>2026-12-27 · feat/mobile-figma-ui-remediation · baseline db0d279. Full viewport renders from actual archived/current Flutter screen bodies with identical synthetic data/fonts. Native status bars/keyboards and live merchant/provider actions are not captured. Click an image for its original size.</p><p><a href="README.md">Audit notes</a> · <a href="review.json">Checks/provenance</a> · <a href="capture-manifest.json">Capture hashes</a></p><h2>Exact Figma references</h2><div class="refs">'''+refhtml+'''</div><h2>Before / after</h2><p>Home is unchanged in this pass. Reviewable products retain actual approvals and consent; discoveries remain factual item details. Do not compare Figma sample amounts/images against synthetic test data as defects. Mixed-currency reference samples were not copied.</p>'''+''.join(rows)+'</main></html>')
review=json.loads((b/'review.json').read_text());review['captures']={'before':sum(x['phase']=='before' for x in records),'after':sum(x['phase']=='after' for x in records),'configurations':11,'manifest':'capture-manifest.json','gallery':'review.html'}
files=['lib/features/chats/presentation/widgets/'+x+'.dart' for x in ['chat_product_card','chat_discovery_card','payment_preview_details']]+['lib/features/home/presentation/home_screen.dart','test/features/chats/chat_discovery_card_test.dart','test/features/chats/payment_preview_test.dart']
review['source_sha256']={f:sha(r/f) for f in files};review['checks']={}
for name in ['baseline-reproduction','after-captures','after-ai-final','affected-tests','analysis','android-build']:
 f=b/'checks'/(name+'.log');review['checks'][name]={'log':str(f.relative_to(b)),'last_line':f.read_text().splitlines()[-1] if f.exists() else 'pending'}
review['reference_sha256']={f.name:sha(f) for f in sorted((b/'reference').glob('*.png'))}
apk=r/'build/app/outputs/flutter-apk/app-dev-debug.apk';review['development_apk']={'path':str(apk),'sha256':sha(apk),'bytes':apk.stat().st_size}
(b/'review.json').write_text(json.dumps(review,indent=2,ensure_ascii=False)+'\n')
print('Packaged',review['captures'])
