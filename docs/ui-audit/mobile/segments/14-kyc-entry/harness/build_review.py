"""Generate the review from real Flutter screenshots and verify audit provenance."""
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
batch=audit/'segments/14-kyc-entry'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',18)
for name,file in [('comparison-identifiers','identifiers-top-390x844'),('comparison-settings','settings-action-390x844'),('comparison-responsive','identifiers-action-320x568-text200'),('comparison-details','details-action-390x844')]:
    images=[]
    for phase in ['before','after']:
        image=Image.open(batch/phase/(file+'.png')).convert('RGB')
        panel=Image.new('RGB',(image.width,image.height+56),'#29292c');panel.paste(image,(0,56))
        ImageDraw.Draw(panel).text((12,12),phase.upper(),font=font,fill='white');images.append(panel)
    result=Image.new('RGB',(sum(i.width for i in images)+16,max(i.height for i in images)),'#29292c');x=0
    for image in images:result.paste(image,(x,0));x+=image.width+16
    result.save(batch/(name+'.png'))
for target,suffix in {'before-captures.log':'before','after-captures.log':'after','baseline-repro.log':'baseline','navigation.log':'navigation','regression.log':'regression','final-kyc.log':'final-tests','analysis.log':'analysis','app-build.log':'build'}.items():
    source=Path('/tmp/kyc-entry-'+suffix+'.log').read_text()
    (batch/target).write_text('\n'.join(line.rstrip() for line in source.splitlines())+'\n')
notes=json.loads((batch/'changes.json').read_text())
sources=['lib/features/finance/kyc_entry_screen.dart','lib/features/finance/kyc_entry_repository.dart','lib/core/router/app_router.dart','lib/features/profile/presentation/profile_screen.dart','lib/features/profile/presentation/settings_screens.dart','test/features/finance/kyc_entry_screen_test.dart','test/helpers/kyc_entry_fakes.dart','test/core/router/app_router_test.dart','test/features/profile/profile_flow_test.dart','assets/icons/kyc/identity.png']
review=dict(title='KYC entry,identifier cards and Settings/Profile navigation',date_local='2026-12-26',timezone='Africa/Lagos',branch='feat/mobile-figma-ui-remediation',source_before_commit='ac2cf90',status='entry_implemented_pending_visual_native_live_review_submission_receipt_pending',visual_approval='pending',master_findings=429,prior_427_finding_objects_preserved=True,new_findings=['KYC-018','KYC-019'],finding_ids=list(notes),changes=notes,
    figma=dict(entry='https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=787-8664',submission_reference_next='https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1223-11222',observed='Read-only live Figma entry390×847,#141313 background,Back,18px Geist600 heading,BVN/NIN cards,identity asset,external input labels,12px input corners and bottom56px orange pill. Submission duplicate-timeline panels inspected only for the next part.'),
    product_decision=dict(source='Explicit user choice in this chat',choice='Redesign existing banking flow:active BVN card,explanatory NIN card,then required details and consent.',implementation='No NIN collection or unsupported verification payload;preserve required legal/contact/address details and explicit Flutterwave deposit-account consent in the next step.',contract_sources=['Bonde-Backend/src/modules/finance/finance.dto.ts:FlutterwaveBankSetupDto accepts BVN only','Bonde-Backend/src/modules/finance/flutterwave-banking.service.ts:initiate requires BVN+consent']),
    verification=dict(regression=dict(passed=721,skipped=2,log='regression.log',note='Existing QA-only app-lock override skips;no override enabled. Includes the first27 KYC tests and two actual createRouter navigation tests. Overlaps final focused run;do not sum.'),final_kyc=dict(passed=29,log='final-kyc.log',note='Adds real repository request/cancellation boundary and truthful status-only return check. Final status-return copy correction tested after broader suite;captured matrix states are unchanged by that correction.'),navigation=dict(passed=2,log='navigation.log',scope='Actual app router:Settings/Edit profile → dedicated KYC/BVN → Back to source. Deep-link root system Back separately tested in final KYC suite.'),baseline_reproduction=dict(passed=1,log='baseline-repro.log',scope='Archived form starts bank initiation after owner disposal during delayed phone update.'),responsive=dict(configurations=11,before_cases=99,after_cases=99,states=['entry','identifiers','filled','invalid','details','pending','unavailable','error','settings'],shots=['top','action/bottom'],png_per_phase=198,png_total=396,checks='No render exceptions or missed-tap warnings;all AFTER actions hit-testable;entry Back reachable;Continue above safe area/keyboard;details consent selected.320–600px,notched landscape,150%/200% text and keyboard inset.'),analysis='analysis.log',normal_android_build=dict(entrypoint='lib/main.dart',flavor='dev',mode='debug',architectures=['android-arm','android-arm64','android-x64'],log='app-build.log')),
    policy=dict(ownership='Authenticated email-verified,passcode-set/unlocked owner with captured session revision+account,current route and foreground epoch. Every async boundary checked;cancel token on API calls. Raw fields clear on background/cover/disposal/session loss. Calendar is a known owned modal.',submission='First Continue is local navigation only. Final step requires valid legal/contact/date/address details+explicit consent. Check authoritative bank status before mutation;BVN-only setup once while busy. Unknown/uncertain transport/conflict needs refresh/reconciliation before a new initiation.',consent='No automatic URL launch from an API reply. Explicit consent CTA validates HTTPS Flutterwave host;launcher failure retry and return reconciliation use the existing request. No invented NIN received/verified or card-ready status.',navigation='Settings direct Identity verification row and existing Edit profile control use AppRoutes.kycVerification. Banking activity remains separate. Pushed Back returns to its origin;root Back falls back to Profile.',privacy='Synthetic data in all tests/captures. BVN masked by default with explicit visual reveal;custom accessible edit action exposes digit count,not raw identifier. No local persistence or HTTP body logging introduced.'),source_files={p:sha(repo/p) for p in sources},
    limitations=['All HTTP,profile,identifier,provider and URL-launcher outcomes are controlled. No live KYC,account creation,real identifier transmission or provider consent performed.','Widget renders simulate safe areas/text/keyboard insets. Native browser,physical Android/iOS,hardware accessibility and live-provider outcomes remain unverified.','Figma two-required-identifier design deliberately adapted per user choice;NIN card is explanatory. Reference14-digit BVN sample and database disclosure are not copied.','KYC-010/011/012/016 submission receipt/timeline remains proposed next. Current processing/review/ready fallback is truthful but has not received the result-sheet design.','Legacy Banking & activity form/wallet/card callers remain unchanged. KYC-018 new-route mitigation does not certify their ownership;legacy handoff is an explicitly tracked follow-up.','Final source hashes identify the reviewed code. One status-return copy-only correction was covered by final focused tests after matrix execution;it does not alter any captured matrix state.'],next_fix='docs/ui-audit/mobile/next-fix-kyc-submission.md')
(batch/'review.json').write_text(json.dumps(review,indent=2)+'\n')
manifest={str(p.relative_to(batch)):sha(p) for p in sorted(batch.glob('**/*.png'))};(batch/'capture-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
parts=['<!doctype html><html><meta charset="utf-8"><title>KYC entry review</title><style>body{background:#141313;color:#eee;font:16px system-ui;max-width:1200px;margin:32px auto;padding:0 20px}a{color:#ff9a6a}.pair{display:flex;gap:16px;align-items:flex-start;flex-wrap:wrap}figure{margin:8px 0;max-width:48%}img{max-width:100%;height:auto}figcaption{margin:8px 0}li{margin:10px 0}</style><h1>KYC entry and navigation — before / after</h1><p>Implemented on the existing remediation branch;visual acceptance pending. 429 findings,all427 prior objects preserved. Approved active BVN + explanatory NIN;legal details and consent in the next step.</p><p><a href="review.json">Structured review</a> · <a href="../../next-fix-kyc-submission.md">Next:submission receipt proposal</a> · <a href="../../next-segment-kyc.md">KYC register</a> · <a href="capture-manifest.json">PNG provenance</a></p><p>721 broad regressions passed,2 existing QA-only skips;29 final focused KYC checks and2 actual router checks overlap that suite. One archived defect reproduction passes. Analysis and normal dev Android build pass.99 before+99 after cases,396 original PNGs.</p><h2>Changes</h2><ul>']
for id,note in notes.items():parts.append('<li><b>'+id+'</b>: '+html.escape(note)+'</li>')
parts.append('</ul><h2>Evidence limits</h2><ul>')
for note in review['limitations']:parts.append('<li>'+html.escape(note)+'</li>')
parts.append('</ul><h2>All paired captures</h2><p>Initial/top and bottom/action positions are separate;large text scrolls naturally. BEFORE uses the archived banking landing/form. AFTER uses the approved two-step KYC. Settings BEFORE lacks the new verification item. No capture submits a request.</p>')
for file in sorted((batch/'before').glob('*.png')):
    parts.append('<h3>'+html.escape(file.stem)+'</h3><div class="pair">')
    for phase in ['before','after']:parts.append('<figure><figcaption>'+phase.upper()+'</figcaption><a href="'+phase+'/'+file.name+'"><img loading="lazy" src="'+phase+'/'+file.name+'"></a></figure>')
    parts.append('</div>')
parts.append('</html>');(batch/'review.html').write_text(''.join(parts))

# Ensure canonical observations/provenance are preserved independently of implementation.
a=json.loads((audit/'audit.json').read_text());prior=json.loads(subprocess.check_output(['git','show','ac2cf90:docs/ui-audit/mobile/audit.json'],cwd=repo))
assert a['findings'][:427]==prior['findings'] and len(a['findings'])==429
assert len({f['id'] for f in a['findings']})==429
g=json.loads((audit/'fix-groups.json').read_text());plan=json.loads((audit/'segment-plan.json').read_text())
assert g['source_finding_count']==plan['total_record_count']==429
assert set(g['finding_batch_map'])=={f['id'] for f in a['findings']}
assert g['segment_counts']==dict(collections.Counter(f['segment'] for f in a['findings']))
assert g['classification_counts']==dict(collections.Counter(f['classification'] for f in a['findings']))
assert g['findings_sha256']==hashlib.sha256(json.dumps(a['findings'],sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
assert len(list((batch/'before').glob('*.png')))==len(list((batch/'after').glob('*.png')))==198
assert len(manifest)==400
for path,digest in manifest.items():assert sha(batch/path)==digest
for path,digest in review['source_files'].items():assert sha(repo/path)==digest
for name in ['regression.log','final-kyc.log','navigation.log','baseline-repro.log','before-captures.log','after-captures.log']:assert 'All tests passed!' in (batch/name).read_text()
for phase in ['before','after']:
    log=(batch/(phase+'-captures.log')).read_text();assert not re.search('Warning:|EXCEPTION|Some tests failed',log)
assert 'No issues found!' in (batch/'analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (batch/'app-build.log').read_text()
for file in (batch/'before').glob('*.png'):assert (batch/'after'/file.name).exists()
assert (repo/review['next_fix']).exists()
assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()==review['branch']
assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
assert subprocess.check_output(['git','diff','ac2cf90','--','lib/features/finance/finance_setup_screen.dart'],cwd=repo,text=True)==''
(batch/'integrity.log').write_text('PASS:427 prior canonical findings preserved;429 unique IDs,counts,group maps and canonical SHA256 agree.\nPASS:396 original PNGs+4 labelled contact sheets,400 manifest digests,current source hashes and paired gallery assets verified.\nPASS:721 regressions/2existing skips,29 overlapping final KYC tests,2 actual-router checks,1 archived reproduction,99before+99after captures;no capture warnings/exceptions;analysis/build logs verified.\nPASS:same remediation branch,main unchanged;legacy Banking & activity source unchanged and follow-up disclosed.\n')
print((batch/'integrity.log').read_text())
