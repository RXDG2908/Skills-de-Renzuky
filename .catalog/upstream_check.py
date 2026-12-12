"""Compare each skills-upstream.tsv entry against its GitHub repo (LF-normalized blob SHAs).
Writes report.json: per entry, changed files and new files (candidate adds)."""
import hashlib, json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = "D:/Skills/skills"
OUT = sys.argv[1]
SUBSET = {"ecc-affaan-skills", "ecc-video-editing", "talking-head-rough-cut", "archify",
          "VoiceStudio", "Agent-Reach", "fabricjs"}

def gh(path):
    r = subprocess.run(["gh", "api", path], capture_output=True, text=True, encoding="utf-8")
    if r.returncode:
        raise RuntimeError(r.stderr.strip()[:200])
    return json.loads(r.stdout)

def blob_sha(data):
    data = data.replace(b"\r\n", b"\n")
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()

def raw_sha(data):
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()

def local_sha(p):
    try:
        with open(p, "rb") as f:
            d = f.read()
        return (raw_sha(d), blob_sha(d))
    except OSError:
        return None

def check(entry):
    folder, repo, sub = entry
    res = {"folder": folder, "repo": repo, "sub": sub}
    try:
        info = gh(f"repos/{repo}")
        br = info["default_branch"]
        head = gh(f"repos/{repo}/commits/{br}")["sha"]
        res["head"] = head
        ref = f"{head}:{sub}" if sub else head
        tree = gh(f"repos/{repo}/git/trees/{ref}?recursive=1")
        res["truncated"] = tree.get("truncated", False)
        blobs = [(t["path"], t["sha"]) for t in tree["tree"] if t["type"] == "blob"]
        prefix = (sub.strip("/") + "/") if sub else ""
        base = os.path.join(ROOT, folder)
        # full upstream path = prefix + path; try stripping k leading components
        best = None
        for k in range(0, len(prefix.split("/")) + 3):
            m = 0
            for p, _ in blobs:
                parts = (prefix + p).split("/")
                if len(parts) <= k:
                    continue
                rel = "/".join(parts[k:])
                if rel == "README.md":
                    rel = "UPSTREAM-README.md"
                if os.path.isfile(os.path.join(base, rel)):
                    m += 1
            if best is None or m > best[1]:
                best = (k, m)
        k, m = best
        res["strip"], res["matched"], res["upstream_files"] = k, m, len(blobs)
        changed, new = [], []
        updirs = {}
        for p, sha in blobs:
            parts = (prefix + p).split("/")
            if len(parts) <= k:
                continue
            rel = "/".join(parts[k:])
            if rel == "README.md":
                rel = "UPSTREAM-README.md"
            lp = os.path.join(base, rel)
            ls = local_sha(lp)
            src = prefix + p
            if ls is None:
                new.append([src, rel])
            elif sha not in ls:
                changed.append([src, rel])
        res["changed"], res["new"] = changed, new
    except Exception as e:
        res["error"] = str(e)
    return res

entries = []
with open("D:/Skills/skills-upstream.tsv", encoding="utf-8") as f:
    for line in f:
        if line.startswith("#") or not line.strip():
            continue
        c = line.rstrip("\n").split("\t")
        entries.append((c[0], c[1], c[2] if len(c) > 2 else ""))

with ThreadPoolExecutor(8) as ex:
    results = list(ex.map(check, entries))
json.dump(results, open(OUT, "w", encoding="utf-8"), indent=1)
for r in results:
    if "error" in r:
        print(f"ERR {r['folder']}: {r['error']}")
    else:
        print(f"{r['folder']:40} strip={r['strip']} match={r['matched']}/{r['upstream_files']} "
              f"changed={len(r['changed'])} new={len(r['new'])}{' TRUNC' if r['truncated'] else ''}")
