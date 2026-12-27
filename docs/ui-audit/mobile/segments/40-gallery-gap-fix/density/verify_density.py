"""Read-only verification of the final density correction and recorded UI approval."""
import hashlib
import json
import re
import subprocess
from pathlib import Path
from urllib.parse import unquote
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[5]
BASELINE = '9426d4f2'

def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT, text=True).strip()

def read(name):
    return json.loads((HERE / name).read_text())

proof = read('verification.json')
assert git('branch', '--show-current') == 'feat/mobile-figma-ui-remediation'
assert git('rev-parse', 'main') == proof['main']
assert git('-C', '../Bonde-Web', 'rev-parse', 'HEAD') == proof['website_head']
assert not git('-C', '../Bonde-Web', 'status', '--porcelain')
assert not git('diff', BASELINE, '--', 'android', 'ios')
assert not git('diff', BASELINE, '--',
               'docs/ui-audit/mobile/segments/39-consolidated-final-mobile-fix',
               'docs/ui-audit/mobile/final-gallery-review',
               'docs/ui-audit/mobile/segments/40-gallery-gap-fix/harness',
               'docs/ui-audit/mobile/segments/40-gallery-gap-fix/sweep',
               'docs/ui-audit/mobile/segments/40-gallery-gap-fix/billing',
               'docs/ui-audit/mobile/segments/40-gallery-gap-fix/adapted-review')
for relative, expected in proof['artifact_sha256'].items():
    assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == expected, relative
for relative, expected in proof['baseline_image_sha256'].items():
    assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == expected, relative
for relative, expected in read('current-source.json').items():
    assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == expected, relative
before = json.loads(git('show', BASELINE + ':docs/ui-audit/mobile/audit.json'))
now = json.loads((ROOT / 'docs/ui-audit/mobile/audit.json').read_text())
assert now['findings'] == before['findings'] and len(now['findings']) == 499
for name in ['responsive.dart', 'app_theme.dart']:
    p = 'lib/core/' + ('utils/' if name == 'responsive.dart' else 'theme/') + name
    assert (HERE / 'before-source' / (name + '.txt')).read_text().strip() == git('show', BASELINE + ':' + p)
checklist = ROOT / 'docs/ui-audit/mobile/remaining-mobile-checklist.md'
text = checklist.read_text()
assert len(re.findall(r'^- \[x\] \*\*APP-', text, re.M)) == 14
assert len(re.findall(r'^- \[x\] \*\*FGR-', text, re.M)) == 8
assert '- [x] **DENS-001' in text
assert len(re.findall(r'^- \[ \] \*\*VAL-', text, re.M)) == 6
assert len(re.findall(r'^- \[ \] \*\*DEF-', text, re.M)) == 3
assert read('approval.json')['user_message'] == 'I approve all that needs approval'
assert proof['signing'] == proof['deployment'] == 'deferred'
assert 'compactScale' not in (ROOT / 'lib/core/utils/responsive.dart').read_text()
assert 'fontSizeFactor' not in (ROOT / 'lib/core/theme/app_theme.dart').read_text()
assert all(r['exit_code'] == 0 for r in read('checks/sweep-results.json'))
assert len(read('checks/sweep-results.json')) == 8
assert read('checks/full-suite-final-result.json')['framework_complete'] is True
assert 'All tests passed!' in (HERE / 'checks/full-suite-final.log').read_text()
for name in ['billing-return-header-final']:
    assert (HERE / 'checks' / (name + '.exit')).read_text().strip() == '0'
    assert 'All tests passed!' in (HERE / 'checks' / (name + '.log')).read_text()
metrics = read('component-measurements.json')
assert metrics['auth_390_1x']['headingFont'] == 30
assert metrics['auth_390_1x']['subtitleFont'] == 14
assert metrics['home_390_1x'] == {'balanceFont': 34.0, 'cardHeight': 144.0}
assert metrics['packs_390_1.0x']['dsW16'] == 16
assert metrics['packs_390_1.0x']['dsSp24'] == 24
assert metrics['packs_390_1.0x']['pageHeaderFontBeforeOSTextScaling'] == 16
assert metrics['packs_390_1.0x']['pageHeaderWeight'] == 500
assert metrics['packs_320_2.0x']['renderedContinueHeight'] == 72
rows = read('gallery.json')
assert len({r['family'] for r in rows if r['after'].startswith('sweep/')}) == 29
for row in rows:
    assert (HERE / row['after']).is_file()
    if row['before']:
        assert (HERE / row['before']).is_file()
previous = json.loads((HERE.parent / 'gallery.json').read_text())
assert not {r['after'] for r in previous} - {r['after'] for r in rows}, 'Missing current state/viewport images'
for p in [checklist, HERE / 'README.md', HERE / 'index.html']:
    contents = p.read_text()
    targets = re.findall(r'\]\(([^)]+)\)', contents) if p.suffix == '.md' else re.findall(r'(?:src|href)="([^"]+)"', contents)
    for target in targets:
        if target.startswith(('http:', 'https:', '#')):
            continue
        assert (p.parent / unquote(target.split('#')[0])).is_file(), (p, target)
print(f'Verified: reference density, responsive reflow checks, {len(rows)} current renders, 29 screen families, eight prior fixes and fourteen UI approvals; 499 findings preserved, native/provider acceptance and release deferred.')
