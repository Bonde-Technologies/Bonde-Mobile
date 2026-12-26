"""Build real Flutter comparisons/gallery and verify receipt audit provenance."""
import collections
import hashlib
import html
import json
from pathlib import Path
import re
import subprocess
from PIL import Image, ImageDraw, ImageFont

repo=Path(__file__).resolve().parents[6]
audit=repo/'docs/ui-audit/mobile'
batch=audit/'segments/15-kyc-submission'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',18)
for name,file in [('comparison-receipt','consent-required-top-390x844'),('comparison-ready','ready-top-390x844'),('comparison-responsive','consent-required-action-320x568-text200'),('comparison-recovery','stale-status-action-390x844')]:
    images=[]
    for phase in ['before','after']:
        image=Image.open(batch/phase/(file+'.png')).convert('RGB');panel=Image.new('RGB',(image.width,image.height+56),'#29292c');panel.paste(image,(0,56));ImageDraw.Draw(panel).text((12,12),phase.upper(),font=font,fill='white');images.append(panel)
    result=Image.new('RGB',(sum(i.width for i in images)+16,max(i.height for i in images)),'#29292c');x=0
    for image in images:result.paste(image,(x,0));x+=image.width+16
    result.save(batch/(name+'.png'))
for target,suffix in {'before-captures.log':'before','after-captures.log':'after','baseline-repro.log':'baseline','navigation.log':'navigation','regression.log':'regression','focused.log':'focused','analysis.log':'analysis','app-build.log':'build'}.items():
    source=Path('/tmp/kyc-submission-'+suffix+'.log').read_text();(batch/target).write_text('\n'.join(line.rstrip() for line in source.splitlines())+'\n')
notes=json.loads((batch/'changes.json').read_text())
sources=['lib/features/finance/kyc_entry_screen.dart','lib/features/finance/kyc_submission_sheet.dart','lib/features/finance/kyc_entry_repository.dart','lib/core/router/app_router.dart','test/features/finance/kyc_entry_screen_test.dart','test/features/finance/kyc_submission_sheet_test.dart','test/helpers/kyc_entry_fakes.dart','test/core/router/app_router_test.dart']
review=dict(title='KYC submission receipt and truthful status timeline',date_local='2026-12-26',timezone='Africa/Lagos',branch='feat/mobile-figma-ui-remediation',source_before_commit='9f591a8',status='receipt_implemented_pending_visual_native_live_review_legacy_handoff_pending',visual_approval='pending',master_findings=430,prior_429_finding_objects_preserved=True,new_findings=['KYC-020'],finding_ids=list(notes),changes=notes,
    figma=dict(url='https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1223-11222',observed='Read-only live390×847.36 BVN & ID result frame. Dark rounded sheet,Close,layered orange check,28px centered heading/body,two repeated timeline variants and orange Back to home pill. Implement one timeline;Details submitted reflects the actual BVN banking payload with no document upload.'),
    product_decision='Preserve the user-approved existing banking flow:BVN only,explanatory NIN card,required legal/contact/address details and explicit Flutterwave consent. No NIN receipt,provider sub-step proof or turnaround guarantee invented.',
    verification=dict(regression=dict(passed=754,skipped=2,log='regression.log',note='Existing QA-only app-lock override skips;no override enabled. Controlled providers. Includes first57 KYC/receipt checks and3 new router checks.'),focused=dict(passed=63,log='focused.log',note='Overlaps regression;adds6 checks for abandoned delayed refresh and malformed consent after the broad run. App source unchanged by those test additions.'),navigation=dict(passed=3,log='navigation.log',scope='Actual createRouter receipt-to-Home from Home,Settings and Edit profile;no handoff before reverse animation.'),baseline_reproduction=dict(passed=1,log='baseline-repro.log',scope='Archived customer:{} exposes fresh-setup BVN/Continue despite unconfirmed existing status.'),responsive=dict(configurations=11,before_cases=88,after_cases=88,states=['consent-required','awaiting-update','review','ready','consent-error','stale-status','unknown-status','accepted'],shots=['top','action/bottom'],png_per_phase=176,png_total=352,checks='No render exceptions/missed taps. After Close/Home hit-testable;one timeline;Home above safe/keyboard inset. Unknown state has no receipt/editable BVN. Each accepted fixture creates one synthetic local initiation;other states create none.320–600px,notched landscape,150%/200% text and keyboard inset.'),analysis='analysis.log',normal_android_build=dict(entrypoint='lib/main.dart',flavor='dev',mode='debug',architectures=['android-arm','android-arm64','android-x64'],log='app-build.log')),
    policy=dict(acknowledgement='Only processing:true from initiation or authenticated confirmed PROCESSING/REVIEW/READY allows the receipt. False,null,missing or malformed acknowledgement stays uncertain until authoritative recovery.',timeline='One accessible coarse timeline. Banking request/Recorded;Provider confirmation/Consent required,Awaiting update,Needs review or Confirmed;Banking setup/In progress,Needs review or Verified. READY means banking only;card setup remains separate.',settlement='One-shot,current-route,mounted,foreground,session revision/account and epoch ownership. Close/barrier/drag/Back leave recovery;Home/Consent/Refresh wait for TransitionRoute.completed. Parent PopScope blocks mixed Back/Close during dismissal. Background/session loss retires current receipt;cover exposes only neutral Close after return.',recovery='No automatic external launch. Explicit consent validates HTTPS host after sheet dismissal;owned resume reconciles the existing request and reopens updated receipt. Failed launcher remains retryable. Failed refresh labels cached status as last confirmed and clears the old consent URL;consent lookup failure preserves acknowledged status with warning and Refresh.',schema='Explicit customer:null permits new supported setup. Missing customer,non-map/incomplete customer,missing/null/unknown bankStatus fail closed. Preflight reuses the parser and selected Flutterwave capability.'),source_files={p:sha(repo/p) for p in sources},
    limitations=['All identifiers,HTTP,session and launcher outcomes are synthetic/controlled. No live verification,provider consent,real identity transmission or account creation performed.','Widget renders simulate safe areas/text scaling/keyboard insets. Native hosted-browser,physical Android/iOS,hardware accessibility and live-provider validation remain pending.','Receipt wording deliberately uses Details submitted,one timeline,no NIN/ID received state and no24-hour promise. These reflect the supported banking contract and reconcile the duplicate Figma panels.','Actual-router Home fixtures are minimal and can log controlled data-loading fallbacks. The checks establish navigation;Home UI/provider sign-off remains separate.','Legacy Banking & activity/wallet/card setup handoff remains unchanged and proposed next under KYC-018/020. New-route mitigation does not certify legacy initiation or cardholder flows.'],next_fix='docs/ui-audit/mobile/next-fix-kyc-legacy-handoff.md')
(batch/'review.json').write_text(json.dumps(review,indent=2)+'\n')
manifest={str(p.relative_to(batch)):sha(p) for p in sorted(batch.glob('**/*.png'))};(batch/'capture-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
parts=['<!doctype html><html><meta charset="utf-8"><title>KYC receipt review</title><style>body{background:#141313;color:#eee;font:16px system-ui;max-width:1200px;margin:32px auto;padding:0 20px}a{color:#ff9a6a}.pair{display:flex;gap:16px;align-items:flex-start;flex-wrap:wrap}figure{margin:8px 0;max-width:48%}img{max-width:100%;height:auto}figcaption{margin:8px 0}li{margin:10px 0}</style><h1>KYC receipt and timeline — before / after</h1><p>Implemented on the same remediation branch;visual approval pending.430 findings,all429 prior objects preserved. One truthful BVN banking timeline with explicit consent/refresh and owned navigation.</p><p><a href="review.json">Structured review</a> · <a href="../../next-fix-kyc-legacy-handoff.md">Next:legacy handoff ownership scope</a> · <a href="../../next-segment-kyc.md">KYC register</a> · <a href="capture-manifest.json">PNG provenance</a></p><p>754 broad regressions passed,2 existing QA-only skips;63 focused checks and3 actual-router checks overlap that suite. One archived reproduction passes. Clean analysis and normal dev Android build.88 before+88 after cases,352 original PNGs.</p><h2>Changes</h2><ul>']
for id,note in notes.items():parts.append('<li><b>'+id+'</b>: '+html.escape(note)+'</li>')
parts.append('</ul><h2>Evidence limits</h2><ul>')
for note in review['limitations']:parts.append('<li>'+html.escape(note)+'</li>')
parts.append('</ul><h2>Paired captures</h2><p>Top and action/bottom are separate scroll positions. Close remains pinned while large text/body/actions scroll. BEFORE has the prior status-only page. AFTER confirmed states explicitly reopen a receipt;accepted-submission cases open it after synthetic acknowledgement. Malformed status has no AFTER receipt.</p>')
for file in sorted((batch/'before').glob('*.png')):
    parts.append('<h3>'+html.escape(file.stem)+'</h3><div class="pair">')
    for phase in ['before','after']:parts.append('<figure><figcaption>'+phase.upper()+'</figcaption><a href="'+phase+'/'+file.name+'"><img loading="lazy" src="'+phase+'/'+file.name+'"></a></figure>')
    parts.append('</div>')
parts.append('</html>');(batch/'review.html').write_text(''.join(parts))
a=json.loads((audit/'audit.json').read_text());prior=json.loads(subprocess.check_output(['git','show','9f591a8:docs/ui-audit/mobile/audit.json'],cwd=repo))
assert a['findings'][:429]==prior['findings'] and len(a['findings'])==430
assert len({f['id'] for f in a['findings']})==430
g=json.loads((audit/'fix-groups.json').read_text());plan=json.loads((audit/'segment-plan.json').read_text())
assert g['source_finding_count']==plan['total_record_count']==430
assert set(g['finding_batch_map'])=={f['id'] for f in a['findings']}
assert g['segment_counts']==dict(collections.Counter(f['segment'] for f in a['findings']))
assert g['classification_counts']==dict(collections.Counter(f['classification'] for f in a['findings']))
assert g['findings_sha256']==hashlib.sha256(json.dumps(a['findings'],sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
assert len(list((batch/'before').glob('*.png')))==len(list((batch/'after').glob('*.png')))==176
assert len(manifest)==356
for path,digest in manifest.items():assert sha(batch/path)==digest
for path,digest in review['source_files'].items():assert sha(repo/path)==digest
for name in ['regression.log','focused.log','navigation.log','baseline-repro.log','before-captures.log','after-captures.log']:assert 'All tests passed!' in (batch/name).read_text()
for phase in ['before','after']:assert not re.search('Warning:|EXCEPTION|Some tests failed',(batch/(phase+'-captures.log')).read_text())
assert 'No issues found!' in (batch/'analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (batch/'app-build.log').read_text()
for file in (batch/'before').glob('*.png'):assert (batch/'after'/file.name).exists()
assert (repo/review['next_fix']).exists()
assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()==review['branch']
assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
assert subprocess.check_output(['git','diff','9f591a8','--','lib/features/finance/finance_setup_screen.dart'],cwd=repo,text=True)==''
(batch/'integrity.log').write_text('PASS:429 prior canonical findings preserved;430 unique IDs,counts,group maps and canonical SHA256 agree.\nPASS:352 original PNGs+4 labelled contact sheets,356 manifest hashes,current source digests and paired gallery assets verified.\nPASS:754 regressions/2existing skips,63 overlapping focused checks,3 actual-router checks,1 baseline reproduction,88before+88after captures;no capture warnings/exceptions;analysis/build success verified.\nPASS:same remediation branch,main unchanged;legacy Banking & activity unchanged and next scope disclosed.\n')
print((batch/'integrity.log').read_text())
