"""Verify read-only review coverage, original screenshots and local navigation."""
import hashlib
import json
import re
import subprocess
from pathlib import Path
from urllib.parse import unquote
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[5]
review = json.loads((HERE / 'review.json').read_text())
groups = review['groups']
assert [a['id'] for a in groups] == [f'APP-{i:03}' for i in range(1, 15)]
assert len([p for a in groups for p in a['screens']]) == 43
assert all(a['status'] == 'awaiting_user_visual_confirmation' for a in groups)
assert review['approval_recorded'] is False
assert review['application_changes'] is False
assert review['signing'] == review['deployment'] == 'deferred'
for p, digest in json.loads((HERE / 'source-images.json').read_text()).items():
    assert hashlib.sha256((ROOT / p).read_bytes()).hexdigest() == digest, p
page = (HERE / 'index.html').read_text()
for a in groups:
    assert f'id="{a["id"]}"' in page
    assert a['figma'].startswith('https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=')
for target in re.findall(r'(?:src|href)="([^"]+)"', page):
    if target.startswith(('https://', '#')):
        continue
    assert (HERE / unquote(target.split('#')[0])).is_file(), target
checklist = (ROOT / 'docs/ui-audit/mobile/remaining-mobile-checklist.md').read_text()
assert len(re.findall(r'^- \[ \] \*\*APP-', checklist, re.M)) == 14
assert 'compactScale=0.9' in checklist
assert not subprocess.check_output(['git', 'diff', '7841f768', '--', 'lib', 'test', 'android', 'ios'], cwd=ROOT)
print('Verified: 14 unapproved groups, 43 current screens, original reference/image hashes, local links, explicit density decision and no application/native changes.')
