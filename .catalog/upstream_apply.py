"""Plan + apply upstream refresh from report.json. Usage: apply.py report.json [--go]"""
import json, os, subprocess, sys, urllib.parse, urllib.request
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor

ROOT = "D:/Skills/skills"
SUBSET = {"ecc-affaan-skills", "ecc-video-editing", "talking-head-rough-cut", "archify",
          "VoiceStudio", "Agent-Reach", "fabricjs"}
PROTECT = {("superfuture-design-review", "design-review/SKILL.md")}
GO = "--go" in sys.argv
rep = json.load(open(sys.argv[1], encoding="utf-8"))

def isdir(folder, rel):
    return os.path.isdir(os.path.join(ROOT, folder, rel))

plan = []  # (folder, repo, head, src, rel, kind)
held = []
for r in rep:
    if "error" in r:
        continue
    f = r["folder"]
    for src, rel in r["changed"]:
        if any(f == a and rel.endswith(b) for a, b in PROTECT):
            held.append((f, rel)); continue
        plan.append((f, r["repo"], r["head"], src, rel, "upd"))
    if f in SUBSET:
        continue
    news = r["new"]
    newrels = {rel for _, rel in news}
    # new skill dirs: dirs D with SKILL.md whose parent exists locally, D itself missing
    skilldirs = set()
    for _, rel in news:
        if rel.endswith("SKILL.md") and "/" in rel:
            d = rel.rsplit("/", 1)[0]
            parent = d.rsplit("/", 1)[0] if "/" in d else ""
            if not isdir(f, d) and (parent == "" or isdir(f, parent)):
                skilldirs.add(d)
    for src, rel in news:
        if "/" not in rel:
            continue  # root-level new files: skip
        parent = rel.rsplit("/", 1)[0]
        ok = isdir(f, parent) or any(rel.startswith(d + "/") for d in skilldirs)
        if ok:
            plan.append((f, r["repo"], r["head"], src, rel, "new"))

SKIPSEG = {"demo", "demos", ".cursor", ".opencode", "releases"}
seen = set(); plan2 = []
for p in plan:
    key = (p[0], p[4])
    if key in seen or SKIPSEG & set(p[4].split("/")[:-1]):
        continue
    seen.add(key); plan2.append(p)
plan = plan2
# drop gitignored targets
paths = [os.path.relpath(os.path.join(ROOT, p[0], p[4]), "D:/Skills").replace("\\", "/") for p in plan]
ci = subprocess.run(["git", "-C", "D:/Skills", "check-ignore", "--no-index", "--stdin"],
                    input="\n".join(paths), capture_output=True, text=True, encoding="utf-8")
ignored = set(ci.stdout.split("\n"))
plan = [p for p, q in zip(plan, paths) if q not in ignored]

cnt = defaultdict(lambda: [0, 0])
for p in plan:
    cnt[p[0]][0 if p[5] == "upd" else 1] += 1
for f, (u, n) in sorted(cnt.items()):
    print(f"{f:45} upd={u:4} new={n:4}")
print("TOTAL", sum(c[0] for c in cnt.values()), "upd,", sum(c[1] for c in cnt.values()), "new; held:", held)
json.dump(plan, open("plan.json", "w"), indent=0)

if GO:
    def fetch(p):
        f, repo, head, src, rel, kind = p
        url = f"https://raw.githubusercontent.com/{repo}/{head}/" + urllib.parse.quote(src)
        try:
            with urllib.request.urlopen(url, timeout=60) as resp:
                data = resp.read()
            dst = os.path.join(ROOT, f, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with open(dst, "wb") as fh:
                fh.write(data)
            return None
        except Exception as e:
            return f"{f}/{rel}: {e}"
    with ThreadPoolExecutor(16) as ex:
        errs = [e for e in ex.map(fetch, plan) if e]
    print("errors:", len(errs))
    for e in errs:
        print(" ", e)
