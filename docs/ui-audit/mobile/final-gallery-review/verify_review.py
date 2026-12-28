"""Read-only validation of this additive review and its preserved baseline."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
DOCS = HERE.parent
BASELINE = "b412266"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


report = json.loads((HERE / "verification.json").read_text())
review = json.loads((HERE / "review.json").read_text())
coverage = json.loads((HERE / "coverage.json").read_text())
assert git("branch", "--show-current") == report["branch"]
assert git("rev-parse", "main") == report["main"]
assert git("-C", "../Bonde-Web", "rev-parse", "HEAD") == report["website_head"]
assert not git("-C", "../Bonde-Web", "status", "--porcelain")
for relative, expected in report["artifact_sha256"].items():
    assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == expected, relative

baseline = json.loads(git("show", f"{BASELINE}:docs/ui-audit/mobile/audit.json"))
current = json.loads((DOCS / "audit.json").read_text())
assert current["findings"] == baseline["findings"]
assert len(current["findings"]) == 499
changed = git("diff", "--name-only", BASELINE, "--").splitlines()
assert all(p.startswith("docs/ui-audit/mobile/final-gallery-review/") or
           p == "docs/ui-audit/mobile/remaining-mobile-checklist.md" for p in changed), changed

ids = [x["id"] for x in review["items"]]
assert len(ids) == len(set(ids)) == 31
expected_counts = {"fix_or_evidence_repair": 8, "approval": 14, "validation": 6, "deferred": 3}
for kind, count in expected_counts.items():
    assert sum(x["kind"] == kind for x in review["items"]) == count
checklist = DOCS / "remaining-mobile-checklist.md"
assert re.findall(r"^- \[ \] \*\*([A-Z]+-\d+)", checklist.read_text(), re.M) == ids
for document in [checklist, HERE / "README.md"]:
    for target in re.findall(r"\]\(([^)]+)\)", document.read_text()):
        if "://" not in target:
            assert (document.parent / target).is_file(), (document, target)
for item in review["items"]:
    for target in item.get("evidence", []):
        assert (DOCS / target).is_file(), target
assert len(coverage["families"]) == 30
assert len(coverage["widgets"]) == 105
assert {x["historical_id"] for x in coverage["historical_finding_trace"]} == {
    x["id"] for x in current["findings"]
}
old = DOCS / "segments/39-consolidated-final-mobile-fix"
for family in coverage["families"]:
    assert set(family["checklist_ids"]) <= set(ids)
    for target in family["prior_gallery_images"]:
        assert (old / target).is_file(), target
assert report["signing"] == report["deployment"] == "deferred"
print("Verified: 31 checklist groups, 499 unchanged findings, 30 gallery groups, "
      "105 widget declarations, evidence hashes and links, unchanged implementation "
      "and website; signing/deployment deferred.")
