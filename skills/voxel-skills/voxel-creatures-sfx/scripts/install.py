"""Turn a sound bank into a Studio script.

    python install.py banks/dragon_ice.json --model Glaciar --height 25.2 --out out/Glaciar_sfx_setup.luau
    python install.py banks/dragon_ice.json --check

--height  of the model in studs: how far it is heard
--size    1 = as designed, 1.3 = bigger and deeper, 0.7 = small and high (changes the pitch of everything)
Run the result in Studio in Edit mode. Running it again replaces the old sound.
"""
import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KNOWN = {"id", "ids", "rms", "level", "at", "from", "len", "fin", "fout", "pitch", "vary", "loop", "on", "voice", "note"}


def lua(v):
    """Luau table, one layer per line so it can be tuned by hand in Studio too."""
    if isinstance(v, dict):
        return "{ " + ", ".join("%s = %s" % (k, lua(x)) for k, x in v.items() if k != "note") + " }"
    if isinstance(v, list):
        if v and isinstance(v[0], dict):
            return "{\n\t" + "\n\t".join(lua(x) + "," for x in v) + "\n}"
        return "{ " + ", ".join(lua(x) for x in v) + " }"
    if isinstance(v, bool):
        return str(v).lower()
    return json.dumps(v)


def check(bank):
    bad = []
    for event, layers in bank["events"].items():
        for i, d in enumerate(layers):
            where = f"{event}[{i}]"
            if set(d) - KNOWN:
                bad.append(f"{where}: unknown {set(d) - KNOWN}")
            if not (d.get("id") or d.get("ids")) or "level" not in d or not d.get("rms"):
                bad.append(f"{where}: needs id, rms (from measure) and level")
                continue
            volume = 10 ** (d["level"] / 20) / d["rms"]
            if volume > 3:
                bad.append(f"{where}: too quiet a file, would need volume {volume:.1f} (the maximum is 3)")
    return bad


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("bank")
    ap.add_argument("--model", default="")
    ap.add_argument("--height", type=float)
    ap.add_argument("--size", type=float, default=1)
    ap.add_argument("--out")
    ap.add_argument("--store", action="store_true", help="--model is a folder of ReplicatedStorage: leave the script there, disabled, for another script to hand out")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    bank = json.load(open(a.bank, encoding="utf-8"))
    problems = check(bank)
    print("\n".join(problems) or "bank ok: " + ", ".join(f"{k} {len(v)}" for k, v in bank["events"].items()))
    if a.check or problems:
        sys.exit(1 if problems else 0)
    if not (a.model and a.height and a.out):
        sys.exit("--model, --height and --out are needed")
    bank.update(height=a.height, size=a.size)
    src = open(os.path.join(HERE, "VoxelSFX.client.luau"), encoding="utf-8").read().replace("--@BANK@", "local BANK = " + lua(bank))
    place = "game.ReplicatedStorage" if a.store else "workspace"
    setup = f"""local model = {place}:FindFirstChild("{a.model}")
assert(model, "{a.model} is not in {place}")
local old = model:FindFirstChild("VoxelSFX")
if old then
	old:Destroy()
end
local s = Instance.new("Script")
s.Name = "VoxelSFX"
s.RunContext = Enum.RunContext.Client
s.Enabled = {str(not a.store).lower()}
s.Source = [==[
{src}]==]
s.Parent = model
print("VoxelSFX installed in {a.model}")
"""
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    open(a.out, "w", encoding="utf-8").write(setup)
    print("wrote", a.out, len(setup), "characters")
