#!/usr/bin/env python3
"""sweep.py REGISTRY_CLONE REF OUT_JSON [--max-n N]

A sweep of the known ways to make a long sum-free colouring out of shorter ones, over the colourings that the
registry Leaps in Bounds holds at commit REF of the clone (read with `git show`, nothing is checked out).

1. Reads every lower-bound certificate of the families schur and weak-schur that carries a colouring, and checks
   each colouring itself (no class holds x, y and x + y; for weak-schur, with x and y different).
2. Looks in every Schur colouring of at most N numbers (default 100,000) for templates. A template of width a is the
   colouring's first a numbers when every colour but the colour of a itself is free of sums around the circle of
   length a: no x, y, z of the colour with x + y = z or x + y = z + a. The colour of a is the special colour. With n
   other colours and b = (smallest special number) - 1 it gives, from any sum-free colouring of 1 … p with k colours,
   a sum-free colouring of 1 … a*p + b with n + k colours: the number a*q + u (u from 1 to a) takes the colour of u
   when that is not special, and the colour n + B(q + 1) when it is.
3. Takes the records as they stand (the larger of the registry's table and its certificates), and all the
   inequalities: the templates found, Schur's 3S + 1, the two rules 10S + 2 and 380S + 148 that the registry's
   certificates name, Abbott and Hanson's 2ST + S + T, and for the weak numbers 4S + 2, 13S + 8 and 42S + 24 over
   the Schur numbers. Repeats until nothing grows, and writes where the rules give
   more than the record, and by which rule.

Reads the clone through git; writes OUT_JSON and nothing else."""
import json, re, subprocess, sys, yaml

args = sys.argv[1:]
max_n = 100000
if "--max-n" in args:
    i = args.index("--max-n"); max_n = int(args[i + 1]); del args[i:i + 2]
clone, ref, out = args
git = lambda *a: subprocess.run(["git", "-C", clone] + list(a), capture_output=True, check=True).stdout
DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"


def classes(word):
    k = max(DIGITS.index(ch) for ch in word) + 1; ms = [0] * k
    for i, ch in enumerate(word): ms[DIGITS.index(ch)] |= 1 << (i + 1)
    return ms


def first_partner(m, n, weak):
    """The smallest x of the class with a partner y (x + y in the class, x + y <= n), or None."""
    x = 1; half = n // 2
    while x <= half:
        if (m >> x) & 1:
            other = m & ~(1 << x) if weak else m
            if (m >> x) & other: return x
        x += 1
    return None


def bad_widths(m, n):
    """Bit a is set when the class has x, y, z with x + y = z + a and z no larger than x or y: then the class
    is not free of sums around the circle of length a."""
    bad = 0; mask = (1 << (n + 1)) - 1
    for d in range(0, n + 1):
        zd = (m >> d) & m
        if zd:
            zmin = (zd & -zd).bit_length() - 1
            bad |= ((m >> zmin) << zmin) << d
    return bad & mask


rows, templates = [], []
for family, weak in (("schur", False), ("weak-schur", True)):
    names = git("ls-tree", "--name-only", ref, "certificates/%s/" % family).decode().split("\n")
    for name in sorted(n for n in names if re.fullmatch(r"certificates/%s/%s-\d+-lower-\d+\.yml" % (family, family), n)):
        meta = yaml.safe_load(git("show", "%s:%s" % (ref, name)).decode("utf-8"))
        w = meta.get("witness") or {}
        row = {"family": family, "k": int(re.search(r"-(\d+)-lower-", name).group(1)), "value": int(meta["value"]), "certificate": name.split("/")[-1],
               "format": w.get("format"), "checked": None}
        rows.append(row)
        if w.get("format") != "coloring" or not (w.get("file") or w.get("data")): continue
        row["checked"] = "not read"
        if row["value"] > max_n: row["checked"] = "left out: longer than %d" % max_n; continue
        # the colouring is in a file beside the certificate, or written into it; some files break the word into lines
        word = "".join((git("show", "%s:certificates/%s/%s" % (ref, family, w["file"])).decode("ascii") if w.get("file") else str(w["data"])).split())
        assert len(word) == row["value"], (name, len(word))
        ms = classes(word)
        assert len(ms) <= row["k"], name
        fails = [first_partner(m, row["value"], weak) for m in ms]
        assert all(f is None for f in fails), ("the registry's colouring fails my check", name, fails)
        row["checked"] = "holds"
        if weak: continue
        n = row["value"]; bads = [bad_widths(m, n) for m in ms]
        colour_of = [None] + [DIGITS.index(ch) for ch in word]
        seen = set(); found = []
        for a in range(1, n + 1):
            seen.add(colour_of[a]); c = colour_of[a]
            if any((bads[i] >> a) & 1 for i in range(len(ms)) if i != c): continue
            b = (ms[c] & -ms[c]).bit_length() - 2            # the smallest special number, less one
            found.append({"a": a, "b": b, "ordinary": len(seen) - 1, "special": c})
        row["templates"] = len(found)
        # of the templates with the same number of ordinary colours, keep those no other one beats in both a and b
        for t in found:
            if not any(o["ordinary"] <= t["ordinary"] and o["a"] >= t["a"] and o["b"] >= t["b"] and o != t for o in found):
                templates.append(dict(t, source=row["certificate"]))
        print("%-28s %6d numbers: holds; %d widths give a template" % (row["certificate"], n, len(found)), flush=True)

# the records as they stand: the table and the certificates
record = {"schur": {0: 0}, "weak-schur": {0: 0}}
for family in ("schur", "weak-schur"):
    for line in git("show", "%s:literature/bounds/%s.csv" % (ref, family)).decode("utf-8").split("\n")[1:]:
        f = line.split(",")
        m = re.fullmatch(r"%s-(\d+)" % family, f[0]) if f and f[0] else None
        if m and len(f) > 1 and f[1].strip().isdigit(): record[family][int(m.group(1))] = max(record[family].get(int(m.group(1)), 0), int(f[1]))
    for r in rows:
        if r["family"] == family: record[family][r["k"]] = max(record[family].get(r["k"], 0), r["value"])
top = max(record["schur"])
best = dict(record["schur"]); how = {}
# two rules that the registry's certificates name and whose colourings are not among those read above: they are
# used here as inequalities only
NAMED = [{"a": 10, "b": 2, "ordinary": 2, "source": "10S + 2, as the certificate schur-8-lower-5382 describes it"},
         {"a": 380, "b": 148, "ordinary": 5, "source": "380S + 148, Rowley's template as the certificate schur-13-lower-2221248 uses it"}]
rules = [{"a": 3, "b": 1, "ordinary": 1, "source": "Schur's 3S + 1"}] + NAMED + templates
grew = True
while grew:
    grew = False
    for m in range(1, top + 1):
        for t in rules:
            k = m - t["ordinary"]
            if k >= 0 and k in best and t["a"] * best[k] + t["b"] > best.get(m, 0):
                best[m] = t["a"] * best[k] + t["b"]; how[m] = "%d * S(%d) + %d, template from %s" % (t["a"], k, t["b"], t["source"]); grew = True
        for i in range(1, m):
            if i in best and m - i in best and 2 * best[i] * best[m - i] + best[i] + best[m - i] > best.get(m, 0):
                best[m] = 2 * best[i] * best[m - i] + best[i] + best[m - i]; how[m] = "Abbott and Hanson from S(%d) and S(%d)" % (i, m - i); grew = True
bestw = dict(record["weak-schur"]); howw = {}
for m in range(1, max(record["weak-schur"]) + 1):
    # 42S + 24 is used from one colour on: with no colour to start from it would give 24 for the weak number of
    # three colours, which is known to be exactly 23
    for a, b, n in ((4, 2, 1), (13, 8, 2), (42, 24, 3)):
        if a == 42 and m - n < 1: continue
        if m - n in best and a * best[m - n] + b > bestw.get(m, 0):
            bestw[m] = a * best[m - n] + b; howw[m] = "%d * S(%d) + %d" % (a, m - n, b)
gains = [{"constant": "schur-%d" % m, "record": record["schur"].get(m), "sweep": best[m], "how": how[m]} for m in sorted(best) if best[m] > record["schur"].get(m, 0)]
gains += [{"constant": "weak-schur-%d" % m, "record": record["weak-schur"].get(m), "sweep": bestw[m], "how": howw[m]} for m in sorted(bestw) if bestw[m] > record["weak-schur"].get(m, 0)]
# for each record, what the rules give when the record itself is set aside: how far the record is above every rule
def without(family, m):
    cands = []
    if family == "schur":
        for t in rules:
            k = m - t["ordinary"]
            if t["ordinary"] >= 1 and k >= 0 and k in record["schur"]: cands.append((t["a"] * record["schur"][k] + t["b"], "%d * S(%d) + %d" % (t["a"], k, t["b"]), t["source"]))
        for i in range(1, m):
            s1, s2 = record["schur"][i], record["schur"][m - i]; cands.append((2 * s1 * s2 + s1 + s2, "2 * S(%d) * S(%d) + S(%d) + S(%d)" % (i, m - i, i, m - i), "Abbott and Hanson"))
    else:
        for a, b, n in ((4, 2, 1), (13, 8, 2), (42, 24, 3)):
            if (a != 42 or m - n >= 1) and m - n in record["schur"]: cands.append((a * record["schur"][m - n] + b, "%d * S(%d) + %d" % (a, m - n, b), "the weak rule"))
    # a template read from the record's own certificate says nothing new about that record
    own = "%s-%d-lower-%d.yml" % (family, m, record[family][m])
    cands = [c for c in cands if c[2] != own]
    return max(cands) if cands else None
margins = []
for family in ("schur", "weak-schur"):
    for m in sorted(record[family]):
        if m == 0: continue
        w = without(family, m)
        margins.append({"constant": "%s-%d" % (family, m), "record": record[family][m], "best_rule": w[0] if w else None, "rule": w[1] if w else None, "rule_source": w[2] if w else None})
json.dump({"registry_commit": git("rev-parse", ref).decode().strip(), "max_n": max_n, "certificates": rows, "templates": templates, "record": record,
           "best_schur": best, "best_weak": bestw, "gains": gains, "margins": margins}, open(out, "w", encoding="utf-8"), indent=1)
for g in margins: print("  %-14s record %8d   best rule from the other records %8s  (%s; %s)" % (g["constant"], g["record"], g["best_rule"], g["rule"], g["rule_source"]))
print("templates kept: %d" % len(templates))
for t in sorted(templates, key=lambda t: (t["ordinary"], -t["a"]))[:60]: print("  +%d colours: %d * S + %d   (%s, special colour %d)   rate %.4f" % (t["ordinary"], t["a"], t["b"], t["source"], t["special"], t["a"] ** (1.0 / t["ordinary"]) if t["ordinary"] else 0))
print("GAINS: %d" % len(gains))
for g in gains: print("  %s: record %s, the rules give %d by %s" % (g["constant"], g["record"], g["sweep"], g["how"]))
