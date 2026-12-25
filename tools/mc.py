#!/usr/bin/env python3
"""Run strategy_probe in parallel and summarise. Usage: tools/mc.py [seasons]"""
import json, subprocess, sys, statistics as st
n = int(sys.argv[1]) if len(sys.argv) > 1 else 80
k = 4
ps = [subprocess.Popen(["godot", "--headless", "-s", "tests/strategy_probe.gd", "--", str(1 + i * (n // k)), str(n // k)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for i in range(k)]
tot, types, busts, exp = {}, {}, 0, 0
for p in ps:
    try: out = p.communicate(timeout=100)[0]
    except subprocess.TimeoutExpired: p.kill(); print("timeout"); continue
    ok = False
    for line in out.splitlines():
        if line.startswith("DATA "):
            d = json.loads(line[5:]); ok = True
            for a, b in ((tot, d["tot"]), (types, d["types"])):
                for key, v in b.items(): a.setdefault(key, []).extend(v)
            busts += d["busts"]; exp += d["exposed"]
    if not ok: print(out[:1500])
q = lambda v, p: sorted(v)[int(p * (len(v) - 1))]
print(f"3-year total returns over {n} seasons; busts {busts}, frauds exposed {exp}")
for name, d in (("strategies", tot), ("personalities", types)):
    print(name)
    for key, v in d.items():
        print(f"  {key:11s} mean {st.mean(v)*100:6.1f}%  p10 {q(v,.1)*100:6.1f}%  median {q(v,.5)*100:6.1f}%  p90 {q(v,.9)*100:6.1f}%")
if "evidence" in tot:
    f = tot["fund"]
    for b in ("evidence", "low_pe", "hot", "random"):
        print(f"  {b} beats the fund in {sum(x>y for x,y in zip(tot[b],f))/len(f)*100:.0f}% of seasons")
