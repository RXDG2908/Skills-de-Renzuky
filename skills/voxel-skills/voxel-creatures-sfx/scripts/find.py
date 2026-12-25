"""Search the Creator Store for sounds from the licensed libraries only.

    python find.py "lion roar" "ice crack" ...        prints id, listed seconds, name
    python find.py --json out.json --limit 120 "..."  also writes them

ProSoundEffects, APMOfficial and Roblox are studio recordings cleared for use in any Roblox game. Uploads by players are
left out on purpose: many are ripped from other games and get taken down. No key, no login.
"""
import argparse
import json
import sys
import time
import urllib.parse
import urllib.request

BASE = "https://apis.roblox.com/toolbox-service/v1/"
OFFICIAL = {"ProSoundEffects", "APMOfficial", "Roblox"}


def get(path, **params):
    url = BASE + path + "?" + urllib.parse.urlencode(params)
    for attempt in range(4):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(request, timeout=30) as r:
                return json.load(r)
        except Exception as e:  # network hiccup or rate limit: wait and try again
            last = e
            time.sleep(2 * (attempt + 1))
    sys.exit(f"search failed: {last}")


def search(query, limit):
    ids, cursor = [], ""
    while len(ids) < limit:
        page = get("marketplace/3", limit=30, keyword=query, sortType=3, **({"cursor": cursor} if cursor else {}))
        ids += [int(row["id"]) for row in page.get("data") or []]
        cursor = page.get("nextPageCursor")
        if not cursor:
            break
    found = []
    for i in range(0, len(ids), 30):
        for row in get("items/details", assetIds=",".join(map(str, ids[i:i + 30]))).get("data") or []:
            a, who = row.get("asset") or {}, (row.get("creator") or {}).get("name")
            if who in OFFICIAL and (row.get("fiatProduct") or {}).get("isFree", True):
                found.append({"id": a["id"], "name": a.get("name", ""), "listed": a.get("duration"), "by": who})
    return found


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("queries", nargs="+")
    ap.add_argument("--limit", type=int, default=60)
    ap.add_argument("--show", type=int, default=14)
    ap.add_argument("--json")
    args = ap.parse_args()
    out = {}
    for q in args.queries:
        out[q] = search(q, args.limit)
        print(f"## {q}  ({len(out[q])} official)")
        for r in out[q][:args.show]:
            print(f"{r['id']:>16} {str(r['listed']):>4}s  {r['name']}")
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(out, f, indent=1, ensure_ascii=False)
