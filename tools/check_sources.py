#!/usr/bin/env python3
"""check_sources.py [--registry-schur FILE] [--registry-weak FILE] [--tree FILE]

Has a record moved? Each problem `schur_<k>_ge_<n>` or `weak_<k>_ge_<n>` of this goal says that n - 1 is the
largest n for which a colouring of 1 … n with k colours is known that has no x, y and x + y in one colour (x and
y different, for the weak number). This script reads the keeper of those records again, the registry Leaps in
Bounds, in the two places where it keeps a bound:

  * literature/bounds/schur.csv and weak-schur.csv at the head of its main branch: the bounds from the
    literature, lower and upper;
  * its certificates, which are colourings that anybody can check, and which can hold a larger one than the
    tables have yet (the larger of the two counts);

and compares. It prints one line for each number. It exits 0 when nothing has changed; 1 when the registry has a
lower bound as large as a problem asks for (the question has been answered with yes, and the maintainer has to add
its successor and say so), or an upper bound that has come down to the record (answered with no); and 2 when the
registry could not be read or understood, which is not a clean bill.

With the options it reads saved copies instead of fetching, which is how it is tested.
Standard library only. What is fetched is read as text; nothing in it is run."""
import csv, glob, io, json, os, re, sys, urllib.request

REGISTRY = "https://raw.githubusercontent.com/daniel-munro/leaps-in-bounds/main/literature/bounds/%s.csv"
HERE = os.path.dirname(os.path.abspath(__file__))
FAMILY = {"schur": "schur", "weak": "weak-schur"}


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (compatible; generic-client)"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read().decode("utf-8", errors="replace")


def fetch_tree():
    """The list of every file of the registry's repository at the head of its main branch, from GitHub's API. The
    registry's certificates are files named <constant>-<lower|upper>-<value>.yml."""
    headers = {"User-Agent": "generic-client", "Accept": "application/vnd.github+json"}
    if os.environ.get("GITHUB_TOKEN"): headers["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    req = urllib.request.Request("https://api.github.com/repos/daniel-munro/leaps-in-bounds/git/trees/main?recursive=1", headers=headers)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode("utf-8"))


def certificates(tree, family, side):
    """The registry's certificates of one family and one side, by constant: every value a certificate claims."""
    out = {}
    for e in tree.get("tree", []):
        m = re.fullmatch(r"certificates/%s/(.+)-%s-(\d+)\.yml" % (re.escape(family), side), e.get("path", ""))
        if m: out.setdefault(m.group(1), []).append(int(m.group(2)))
    return out


def arg(name):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else None


def table(text, family):
    """By number of colours: the largest lower bound and the smallest upper bound in the registry's table."""
    low, up = {}, {}
    for row in csv.DictReader(io.StringIO(text)):
        m = re.fullmatch(r"%s-(\d+)" % re.escape(family), row.get("constant", ""))
        if not m: continue
        k = int(m.group(1))
        if row.get("lower_bound", "").strip().isdigit(): low[k] = max(low.get(k, 0), int(row["lower_bound"]))
        if row.get("upper_bound", "").strip().isdigit(): up[k] = min(up.get(k, 10 ** 30), int(row["upper_bound"]))
    return low, up


def main():
    asked = {}
    for path in sorted(glob.glob(os.path.join(HERE, "..", "proving-ground", "problems", "*_ge_*.toml"))):
        m = re.fullmatch(r"(schur|weak)_(\d+)_ge_(\d+)\.toml", os.path.basename(path))
        # the largest number this goal asks for is the one that counts: a successor supersedes its predecessor
        if m: asked[(m.group(1), int(m.group(2)))] = max(asked.get((m.group(1), int(m.group(2))), 0), int(m.group(3)))
    if not asked:
        print("no record problem found: nothing was compared"); return 2
    try:
        tables = {kind: table(open(arg("--registry-" + kind), encoding="utf-8").read() if arg("--registry-" + kind) else fetch(REGISTRY % family), family)
                  for kind, family in FAMILY.items()}
    except Exception as e:
        print("the registry's table could not be read: %s" % e); return 2
    try:
        tree = json.loads(open(arg("--tree"), encoding="utf-8").read()) if arg("--tree") else fetch_tree()
    except Exception as e:
        print("the registry's list of files could not be read: %s" % e); return 2
    certs = {kind: certificates(tree, family, "lower") for kind, family in FAMILY.items()}
    if tree.get("truncated") or min(len(certs["schur"]), len(certs["weak"])) < 6 or min(len(tables["schur"][0]), len(tables["weak"][0])) < 6:
        print("the registry was read but not understood: %d and %d numbers with a certificate, %d and %d in the tables, truncated %s" % (
            len(certs["schur"]), len(certs["weak"]), len(tables["schur"][0]), len(tables["weak"][0]), tree.get("truncated"))); return 2
    moved = 0
    for (kind, k), n in sorted(asked.items()):
        constant = "%s-%d" % (FAMILY[kind], k)
        t, c, u = tables[kind][0].get(k), max(certs[kind].get(constant, [0])), tables[kind][1].get(k)
        best = max(t or 0, c)
        state = "as stated"
        if best >= n: state = "MOVED: the registry has a colouring this long"; moved += 1
        elif u is not None and u < n: state = "MOVED: the registry's upper bound has come down to the record"; moved += 1
        elif best < n - 1: state = "the registry has less than this goal says is known"
        print("%s, %d colours: this goal asks for %d, so says %d is known; the registry's table has %s, its certificates %s, and no more than %s: %s" % (
            "weak Schur" if kind == "weak" else "Schur", k, n, n - 1, t if t is not None else "no row", c if c else "none", u if u is not None else "?", state))
    print("%d of %d records moved" % (moved, len(asked)))
    return 1 if moved else 0


if __name__ == "__main__":
    sys.exit(main())
