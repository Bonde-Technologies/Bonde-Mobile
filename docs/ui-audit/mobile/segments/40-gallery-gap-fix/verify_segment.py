"""Read-only checks for the consolidated UI segment and its evidence."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
DOCS = HERE.parents[1]
ROOT = HERE.parents[4]
BASELINE = "65df6903"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def read(name):
    return json.loads((HERE / name).read_text())


proof = read("verification.json")
review = read("review.json")
gallery = read("gallery.json")
assert git("branch", "--show-current") == "feat/mobile-figma-ui-remediation"
assert git("rev-parse", "main") == proof["main"]
assert git("-C", "../Bonde-Web", "rev-parse", "HEAD") == proof["website_head"]
assert not git("-C", "../Bonde-Web", "status", "--porcelain")
for relative, expected in proof["artifact_sha256"].items():
    assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == expected, relative
for relative, expected in read("current-source.json")["source_sha256"].items():
    assert hashlib.sha256((ROOT / relative).read_bytes()).hexdigest() == expected, relative

baseline = json.loads(git("show", f"{BASELINE}:docs/ui-audit/mobile/audit.json"))
current = json.loads((DOCS / "audit.json").read_text())
assert current["findings"] == baseline["findings"]
assert len(current["findings"]) == 499
assert not git("diff", "--name-only", BASELINE, "--",
               "android", "ios", "docs/ui-audit/mobile/final-gallery-review",
               "docs/ui-audit/mobile/segments/39-consolidated-final-mobile-fix")
prior_list = git("show", f"{BASELINE}:docs/ui-audit/mobile/remaining-mobile-checklist.md")
assert (HERE / "before-source/remaining-mobile-checklist.md").read_text().strip() == prior_list
old = DOCS / "segments/39-consolidated-final-mobile-fix"
for folder in ["sweep/after", "billing/after"]:
    for path in (old / folder).rglob("*.png"):
        assert (HERE / path.relative_to(old)).is_file(), path
for item in gallery:
    assert (HERE / item["after"]).is_file(), item
    if item["before"]:
        assert (HERE / item["before"]).is_file(), item
assert len(gallery) == review["counts"]["gallery_images"]
assert len({r["family"] for r in gallery if r["after"].startswith("sweep/")}) == 29
assert len(review["items"]) == 31
assert sum(x["status"] == "implemented_pending_user_visual_confirmation" for x in review["items"]) == 8
assert sum(x["status"] == "ready_for_user_visual_confirmation" for x in review["items"]) == 14
assert sum(x["status"] == "deferred_by_user_ui_only" for x in review["items"]) == 6
checklist = DOCS / "remaining-mobile-checklist.md"
assert len(re.findall(r"^- \[x\] \*\*FGR-", checklist.read_text(), re.M)) == 8
assert len(re.findall(r"^- \[ \] \*\*APP-", checklist.read_text(), re.M)) == 14
for document in [checklist, HERE / "README.md"]:
    for target in re.findall(r"\]\(([^)]+)\)", document.read_text()):
        if "://" not in target:
            assert (document.parent / target.split("#", 1)[0]).is_file(), (document, target)
assert all(x.get("passed", x["exit_code"] == 0) for x in read("checks/sweep-results.json"))
assert len(read("checks/sweep-results.json")) == 8
assert proof["checks"]["full_regression"] == "passed"
assert proof["checks"]["debug_build"] == "passed"
assert proof["signing"] == proof["deployment"] == "deferred"
assert review["signing"] == review["deployment"] == "deferred"
print(f"Verified: {len(gallery)} current renders, 29 families plus billing/return, "
      "8 implemented fixes, 14 visual-review groups, 499 preserved historical "
      "findings, source/evidence hashes and local checks; provider acceptance, "
      "signing and deployment deferred.")
