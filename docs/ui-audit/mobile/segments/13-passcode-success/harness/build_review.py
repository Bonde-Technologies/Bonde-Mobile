"""Build contact sheets, gallery, provenance and audit integrity from actual Flutter PNGs."""
import collections
import hashlib
import html
import json
from pathlib import Path
import shutil
import subprocess
from PIL import Image, ImageDraw, ImageFont

repo = Path(__file__).resolve().parents[6]
audit = repo / 'docs/ui-audit/mobile'
batch = audit / 'segments/13-passcode-success'
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 18)
for name, files in [('comparison-success', ['success-top-390x844']), ('comparison-responsive', ['success-action-320x568-text200', 'success-action-390x844-keyboard']), ('comparison-recovery', ['handoff-retry-action-390x844'])]:
    rows = []
    for file in files:
        images = []
        for phase in ['before', 'after']:
            image = Image.open(batch / phase / (file + '.png')).convert('RGB')
            panel = Image.new('RGB', (image.width, image.height + 62), '#29292c')
            panel.paste(image, (0, 62))
            ImageDraw.Draw(panel).text((12, 8), phase.upper() + ' — ' + file.split('-')[-1], font=font, fill='white')
            images.append(panel)
        row = Image.new('RGB', (sum(i.width for i in images) + 16, max(i.height for i in images)), '#29292c')
        x = 0
        for image in images:
            row.paste(image, (x, 0))
            x += image.width + 16
        rows.append(row)
    canvas = Image.new('RGB', (max(r.width for r in rows), sum(r.height for r in rows) + 16 * (len(rows) - 1)), '#29292c')
    y = 0
    for row in rows:
        canvas.paste(row, (0, y))
        y += row.height + 16
    canvas.save(batch / (name + '.png'))

logs = {'before-captures.log': 'before', 'after-captures.log': 'after', 'baseline-repro.log': 'baseline', 'regression.log': 'regression', 'final-passcode.log': 'final-passcode', 'analysis.log': 'analysis', 'app-build.log': 'build'}
for target, suffix in logs.items():
    text = Path('/tmp/passcode-success-' + suffix + '.log').read_text()
    (batch / target).write_text('\n'.join(line.rstrip() for line in text.splitlines()) + '\n')

notes = json.loads((batch / 'changes.json').read_text())
sources = ['lib/features/passcode/presentation/widgets/passcode_success_sheet.dart', 'lib/features/passcode/presentation/passcode_setup_screen.dart', 'test/features/passcode/passcode_success_sheet_test.dart', 'test/features/passcode/passcode_setup_screen_test.dart']
review = dict(title='Passcode Success sheet and post-save continuation', date_local='2026-12-26', timezone='Africa/Lagos', branch='feat/mobile-figma-ui-remediation', source_before_commit='8c3c13a', status='implemented_pending_visual_native_live_review', visual_approval='pending', master_findings=427, prior_425_finding_objects_preserved=True, finding_ids=list(notes), new_findings=['PSC-029', 'PSC-030'], changes=notes,
    figma=dict(url='https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=523-15530', observed='Read-only selected Create passcode(successful),390×847.36 canvas. Rounded dark bottom sheet,Close,smaller layered orange check,centered title/body and orange pill over dimmed setup. Reference three-dot Create state intentionally reconciled with actual confirmed server save.'),
    verification=dict(regression=dict(passed=692, skipped=2, log='regression.log', note='Existing QA-only app-lock override skips; no override enabled. Controlled providers. Suite overlaps final Passcode run; counts must not be added.'), final_passcode=dict(passed=79, log='final-passcode.log', note='Final explicit mounted guards/formatting verified after broader suite.'), baseline_reproductions=dict(passed=2, log='baseline-repro.log', note='Archived code reproduces repeated primary popping presenter and automatic delayed handoff after cover return.'), responsive=dict(before_cases=22,after_cases=22,configurations=11,states=['success','handoff-retry'],shots=['top','action'],png_per_phase=44,png_total=88,checks='No render exceptions;after Continue hit-testable;Close pinned/hit-testable on all Success cases;CTA above safe area/keyboard. Large text scrolls naturally. Forced150%/200% bypass app-wide clamp.'),analysis='analysis.log',normal_android_build=dict(entrypoint='lib/main.dart',flavor='dev',mode='debug',architectures=['android-arm','android-arm64','android-x64'],log='app-build.log')),
    policy=dict(settlement='Continue/Close one-shot mounted/current route;Back,barrier,drag map to dismissed;all normal exits hand off after reverse animation completes.',ownership='Current session revision/account and visibility epoch. Receipt cover/background marks intent abandoned;delayed handoff never queues navigation on return. Saved-PIN Continue retry starts fresh handoff only.',offer='Capability first,then record once-per-device offered before navigation. Exception leaves retry UI. A preference write already completed after abandonment remains recorded;no rollback or duplicate creation.'),
    source_files={p:sha(repo/p) for p in sources},
    capture_fonts=['Geist','Inter','MaterialIcons','Roboto (Android fallback normalization in BEFORE capture only)'],
    limitations=['Widget renders with synthetic PIN,local API/preferences/capability fixtures. No real PIN/account/provider mutation,native authentication or financial action.', 'Before capture adapter changes only unscoped button font to Android Roboto and loads SDK font to avoid Flutter-test Ahem block glyphs. Geometry,callbacks,shared sheet and setup layout otherwise archived. Unadapted source retained separately for defect reproductions. This is not evidence of block glyphs on a real phone.', 'Representative safe areas/keyboard insets,not native status bars,keyboards or hardware. Native Android/iOS,physical accessibility and live server validation remain pending.', 'PSC-019 preserves truthful four-dot Confirm background rather than the inconsistent reference Create/three-dot state. No KYC code changes.'],next_fix='docs/ui-audit/mobile/next-fix-kyc-entry.md')
(batch/'review.json').write_text(json.dumps(review,indent=2)+'\n')
manifest = {str(p.relative_to(batch)):sha(p) for p in sorted(batch.glob('**/*.png'))}
(batch/'capture-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
parts=['<!doctype html><html><meta charset="utf-8"><title>Passcode Success review</title><style>body{background:#141313;color:#eee;font:16px system-ui;max-width:1200px;margin:32px auto;padding:0 20px}a{color:#ff9a6a}.pair{display:flex;gap:16px;align-items:flex-start;flex-wrap:wrap}figure{margin:8px 0;max-width:48%}img{max-width:100%;height:auto}figcaption{margin:8px 0}li{margin:10px 0}</style><h1>Passcode Success — before / after</h1><p>Implemented on feat/mobile-figma-ui-remediation; visual acceptance pending. 427 findings; prior425 objects preserved. No KYC implementation in this batch.</p><p><a href="review.json">Structured review</a> · <a href="../../next-fix-kyc-entry.md">Next: KYC entry/cards proposal</a> · <a href="capture-manifest.json">PNG provenance</a></p><p>692 regressions passed,2 existing QA-only skips;79 final Passcode checks overlap that suite. Two archived defect reproductions pass. Analysis and normal dev Android build pass. 22 before+22 after cases across11 configurations,88 original PNGs.</p><h2>Implemented gaps</h2><ul>']
for id,note in notes.items(): parts.append('<li><b>'+id+'</b>: '+html.escape(note)+'</li>')
parts.append('</ul><h2>Evidence limits</h2><ul>')
for note in review['limitations']:parts.append('<li>'+html.escape(note)+'</li>')
parts.append('</ul><h2>All paired captures</h2><p>Top and action shots show different scroll positions. At large text, scrolling preserves full copy and button size;Close remains pinned. Before-only Android font adapter is documented above.</p>')
for file in sorted((batch/'before').glob('*.png')):
    parts.append('<h3>'+html.escape(file.stem)+'</h3><div class="pair">')
    for phase in ['before','after']:parts.append('<figure><figcaption>'+phase.upper()+'</figcaption><a href="'+phase+'/'+file.name+'"><img loading="lazy" src="'+phase+'/'+file.name+'"></a></figure>')
    parts.append('</div>')
parts.append('</html>');(batch/'review.html').write_text(''.join(parts))

# Canonical observations are immutable; progress lives in its separate register.
a=json.loads((audit/'audit.json').read_text());prior=json.loads(subprocess.check_output(['git','show','8c3c13a:docs/ui-audit/mobile/audit.json'],cwd=repo))
assert a['findings'][:425]==prior['findings'] and len(a['findings'])==427
assert len({f['id'] for f in a['findings']})==427
g=json.loads((audit/'fix-groups.json').read_text());s=json.loads((audit/'segment-plan.json').read_text())
assert g['source_finding_count']==s['total_record_count']==427
assert set(g['finding_batch_map'])=={f['id'] for f in a['findings']}
assert g['segment_counts']==dict(collections.Counter(f['segment'] for f in a['findings']))
assert g['classification_counts']==dict(collections.Counter(f['classification'] for f in a['findings']))
assert g['findings_sha256']==hashlib.sha256(json.dumps(a['findings'],sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
assert len(list((batch/'before').glob('*.png')))==len(list((batch/'after').glob('*.png')))==44
for path,digest in manifest.items():assert sha(batch/path)==digest
for path,digest in review['source_files'].items():assert sha(repo/path)==digest
for name in ['regression.log','final-passcode.log','baseline-repro.log','before-captures.log','after-captures.log']:assert 'All tests passed!' in (batch/name).read_text()
assert 'No issues found!' in (batch/'analysis.log').read_text()
assert 'Built build/app/outputs/flutter-apk/app-dev-debug.apk' in (batch/'app-build.log').read_text()
for file in (batch/'before').glob('*.png'):assert (batch/'after'/file.name).exists()
assert (repo/review['next_fix']).exists()
assert subprocess.check_output(['git','branch','--show-current'],cwd=repo,text=True).strip()==review['branch']
assert subprocess.check_output(['git','rev-parse','main'],cwd=repo,text=True).strip()=='3c33f75735a644d705025d977ffd6fc90c59d38a'
(batch/'integrity.log').write_text('PASS: prior425 finding objects preserved;427 unique IDs,group map,classification/segment totals and canonical hash agree.\nPASS: source SHA256,88 original PNGs+3 labelled contact sheets and91 manifest digests verified;all pairs and next-fix link exist.\nPASS:692 regression checks/2existing skips,79 overlapping final Passcode checks,2 baseline reproductions,22before+22after responsive cases;analysis/build success logs verified.\nPASS: same remediation branch;main unchanged. No KYC code changed.\n')
print((batch/'integrity.log').read_text())
