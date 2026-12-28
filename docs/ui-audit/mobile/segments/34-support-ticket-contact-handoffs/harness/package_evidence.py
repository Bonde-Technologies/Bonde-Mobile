from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from collections import Counter
import hashlib,json,html
b=Path(__file__).resolve().parents[1];r=b.parents[4]
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
records=[]
for phase in ['before','after']:
 for f in sorted((b/phase).glob('*.png')):records.append({'phase':phase,'path':str(f.relative_to(b)),'sha256':sha(f),'dimensions':list(Image.open(f).size)})
(b/'capture-manifest.json').write_text(json.dumps({'baseline_commit':'93ee141','configuration_count':11,'pixel_ratio':1,'records':records},indent=2)+'\n')
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
pairs=[('comparison-ticket','390-ticket-open-top.png','Support request: source identity, dates and conversation'),('comparison-contact','390-contact-sent-top.png','After Send request: Help to the returned ticket'),('comparison-reply-error','390-reply-error-lower.png','Reply failure: persistent feedback and preserved draft'),('comparison-history-error','390-history-error-top.png','History outage: keep FAQ and contact available'),('comparison-responsive','320200-contact-form-lower.png','320px / 200% text: contact validation and send action')]
for name,file,title in pairs:
 one=Image.open(b/'before'/file).convert('RGB');two=Image.open(b/'after'/file).convert('RGB');w,h=one.size;assert two.size==(w,h)
 im=Image.new('RGB',(w*2+48,h+80),'#eeeeee');draw=ImageDraw.Draw(im);draw.text((16,8),title,font=font,fill='#111111');draw.text((16,38),'Before · 93ee141',font=font,fill='#111111');draw.text((w+32,38),'After · current source',font=font,fill='#111111');im.paste(one,(16,68));im.paste(two,(w+32,68));im.save(b/(name+'.png'))
review=json.loads((b/'review.json').read_text());review['captures']={'before':sum(x['phase']=='before' for x in records),'after':sum(x['phase']=='after' for x in records),'configurations':11,'manifest':'capture-manifest.json','gallery':'review.html','includes':'Help,requests,open/pending/resolved/empty conversation,contact form/create handoff,reply error/read recovery and initial read states. Current send controls must be hit-testable.'}
files=['lib/features/profile/presentation/'+x+'.dart' for x in ['support_screens','profile_widgets','support_widgets']]+['test/features/profile/support_handoff_test.dart']
review['source_sha256']={f:sha(r/f) for f in files};review['reference_sha256']={p.name:sha(p) for p in sorted((b/'reference').iterdir()) if p.is_file()}
checks=['baseline-regressions','new-regressions','existing-regressions','before-captures','after-captures','affected-tests','analysis','android-build','missing-before-final','missing-after-final']
review['checks']={n:{'log':'checks/'+n+'.log','last_line':(b/'checks'/(n+'.log')).read_text().splitlines()[-1]} for n in checks}
review['checks']['baseline-regressions']['expected']='Four assertion failures reproduce baseline gaps;no compile/load failure. Current equivalents pass in the affected suite.'
review['checks']['affected-tests']['includes']='All17 new Support regressions plus Profile,routing and notification tests. Suites overlap;do not sum counts.'
review['reproduction_commands']={'baseline':'flutter test docs/ui-audit/mobile/segments/34-support-ticket-contact-handoffs/harness/baseline_regressions_test.dart --name "history outage keeps FAQ|created request opens the returned ticket|reply failure remains visible|same-account revision retires" --reporter expanded','before':'flutter test docs/ui-audit/mobile/segments/34-support-ticket-contact-handoffs/harness/capture_before_test.dart','after':'flutter test docs/ui-audit/mobile/segments/34-support-ticket-contact-handoffs/harness/capture_current_test.dart --dart-define=PHASE=after','tests':'flutter test test/features/profile test/core/router test/features/notifications','analysis':'flutter analyze lib test/features/profile','development_build':'flutter build apk --debug --flavor dev'}
apk=r/'build/app/outputs/flutter-apk/app-dev-debug.apk';review['development_apk']={'path':str(apk),'sha256':sha(apk),'bytes':apk.stat().st_size}
(b/'review.json').write_text(json.dumps(review,indent=2,ensure_ascii=False)+'\n')
featured=''.join(f'<section><h3>{html.escape(title)}</h3><a href="{name}.png"><img class="compare" src="{name}.png" alt="Before left,after right: {html.escape(title)}"></a></section>' for name,_,title in pairs)
sections=[]
configs=['390','320','360150','414','430200','landscape','foldable','320200','notched','notched200','keyboard']
for cfg in configs:
 rows=[]
 for file in sorted((b/'after').glob(cfg+'-*.png')):
  name=html.escape(file.name);old=b/'before'/file.name
  previous=f'<a href="before/{name}"><img loading="lazy" src="before/{name}" alt="Before {name}"></a>' if old.exists() else '<p>New Support state. See audit notes for the owning flow.</p>'
  rows.append(f'<article><h4>{html.escape(file.stem)}</h4><div class="pair"><section><h5>Before</h5>{previous}</section><section><h5>After</h5><a href="after/{name}"><img loading="lazy" src="after/{name}" alt="After {name}"></a></section></div></article>')
 sections.append(f'<details><summary>{cfg}: all complete viewports</summary>'+''.join(rows)+'</details>')
refs=''.join(f'<section><h3>{html.escape(x["name"])} · {x["node"]}</h3><a href="{x["url"]}">Figma source</a><a href="{x["evidence"]}"><img loading="lazy" src="{x["evidence"]}" alt="Help Figma reference"></a><p>{html.escape(x["scope"])}</p></section>' for x in review['references'])
(b/'review.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Support ticket details and contact handoffs</title><style>body{margin:24px;font:16px system-ui;background:#f5f5f5;color:#151515}main{max-width:1250px;margin:auto}.pair,.refs{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:24px}section{min-width:0}img{display:block;width:100%;max-width:430px;height:auto;margin:12px 0}.compare{max-width:828px}article{border-top:1px solid #aaa;padding:20px 0}h4{overflow-wrap:anywhere}summary{font-size:20px;font-weight:600;padding:16px;cursor:pointer}details{border-top:1px solid #ccc}a{color:#9c3300}@media(max-width:650px){.pair,.refs{grid-template-columns:1fr}}</style><main><h1>Support ticket details and contact handoffs</h1><p>2026-12-27 · feat/mobile-figma-ui-remediation · baseline 93ee141. Full viewport renders from actual archived/current Flutter widgets with synthetic data and bundled fonts. Native status bars/keyboards,physical devices and real support delivery are not captured.</p><p><a href="README.md">Audit notes</a> · <a href="review.json">Checks/provenance</a> · <a href="capture-manifest.json">Capture hashes</a> · <a href="../../remaining-pre-release-gaps.md">Remaining gaps</a></p><h2>Featured before / after</h2><p>Before is left;after is right. Help Figma references guide these app-only extensions;dedicated-frame parity and user visual/native/provider acceptance remain open. Reminders never authorize payments and assisted subscriptions remain unpriced/unactivated until merchant confirmation. Click any image for the full file.</p>'''+featured+'''<h2>Figma Help reference</h2><div class="refs">'''+refs+'''</div><h2>All11 configurations</h2><p>Includes safe areas,side notches,100–200% text,keyboard insets and complete top/lower/dialog viewports. Lower capture means scrolled to the bottom;scrolled-off content is not clipped layout. Send controls remain reachable on compact screens and with large text.</p>'''+''.join(sections)+'</main></html>')
print('Packaged',review['captures'])
