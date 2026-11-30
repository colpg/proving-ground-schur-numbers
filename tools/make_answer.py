#!/usr/bin/env python3
"""make_answer.py COLOURING_FILE PROBLEM [--piece P] [--plain NAME]

Writes, to standard output, a Lean answer for one record problem of this goal from a colouring.

COLOURING_FILE holds one character for each number, the first for 1: the colour of that number, as 0 to 9 and then
a to z. This is how the registry Leaps in Bounds writes a colouring. Line breaks and spaces are ignored.
PROBLEM is the problem's id: `schur_6_ge_539` asks for a colouring of 1 … 539 with 6 colours in which no colour
holds x, y and x + y, and `weak_7_ge_2155` for one of 1 … 2155 with 7 colours in which no colour holds two
different numbers and their sum. The colouring may be longer than the problem asks; its first numbers are used.
The two small problems are taken by their names: `small_schur` (1 … 4 with 2 colours) and `small_weak` (1 … 8 with
2 colours, the weak form).

Before it writes anything the script checks the colouring itself, with a few lines that share nothing with Lean,
and stops if a colour is out of range or a class has a partner, saying where.

The answer has the classes as numbers, one theorem that they are exactly 1 … N, and for each class a row of
theorems, each checking `--piece` numbers (default 2000) by one kernel evaluation. The lemmas of `Sums/Lemmas.lean`
put the pieces together, and the bridge turns the check into the registry's statement. Pieces matter because some
of the six checkers give each theorem a limited amount of work: the README says how large a piece they took when
it was measured.

With `--plain NAME` the answer does not use the bridge and does not import the statements: it proves
`∃ ms, ms.length = k ∧ Sums.ok weak ms N = true` as the theorem `Sums.NAME`. That is for measuring the check alone.

Standard library only."""
import re, sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
opt = lambda name, default=None: sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default
if "--piece" in sys.argv: args.remove(opt("--piece"))
if "--plain" in sys.argv: args.remove(opt("--plain"))
if len(args) != 2: sys.exit(__doc__)
path, problem = args
piece, plain = int(opt("--piece", "2000")), opt("--plain")
SMALL = {"small_schur": (False, 2, 4), "small_weak": (True, 2, 8)}
m = re.fullmatch(r"(schur|weak)_(\d+)_ge_(\d+)", problem)
if problem in SMALL: weak, k, N = SMALL[problem]
elif m: weak, k, N = m.group(1) == "weak", int(m.group(2)), int(m.group(3))
else: sys.exit("the problem's id is not small_schur, small_weak, schur_<k>_ge_<n> or weak_<k>_ge_<n>: " + problem)
text = "".join(open(path, encoding="ascii").read().split())
if len(text) < N: sys.exit("the colouring has %d numbers and the problem asks for %d" % (len(text), N))
digits = "0123456789abcdefghijklmnopqrstuvwxyz"
col = [None] + [digits.index(ch) if ch in digits else -1 for ch in text[:N].lower()]
bad = [x for x in range(1, N + 1) if not 0 <= col[x] < k]
if bad: sys.exit("the number %d has the colour %r, which is not one of the %d colours 0 … %s" % (bad[0], text[bad[0] - 1], k, digits[k - 1]))
classes = [sum(1 << x for x in range(1, N + 1) if col[x] == c) for c in range(k)]
for c, s in enumerate(classes):
    for x in range(1, N // 2 + 1):
        if (s >> x) & 1:
            hit = (s >> x) & (s & ~(1 << x) if weak else s)
            if hit:
                y = (hit & -hit).bit_length() - 1
                sys.exit("colour %s holds %d, %d and %d" % (digits[c], x, y, x + y))
half, w = N // 2, "true" if weak else "false"
names = ["c%d" % (c + 1) for c in range(k)]
out = []
if plain: out += ["import Sums", ""]
# the lines Proving Ground gives with a place on the problem come first, in its order, and the lemmas after them
else: out += ["import Sums.Statements", "import Proofs.bridge_%s" % ("weak" if weak else "schur"), "import Sums.Lemmas", ""]
out += ["/-! Written by tools/make_answer.py from a colouring of 1 … %d with %d colours: its classes, the check of each class in pieces" % (N, k),
        "of at most %d number%s, and the pieces put together. -/" % (piece, "" if piece == 1 else "s"), "", "namespace Answer", ""]
for name, s in zip(names, classes): out.append("def %s : Nat := 0x%x" % (name, s))
out += ["", "theorem whole : Nat.beq (Sums.union [%s]) (Nat.sub (Nat.pow 2 (Nat.add %d 1)) 2) = true := by decide +kernel" % (", ".join(names), N), ""]
for name in names:
    if half == 0:
        out += ["theorem %s_all : Sums.free %s %s 0 0 = true := Sums.free_zero %s %s 0" % (name, w, name, w, name), ""]; continue
    # a stretch is named by its top number and how many numbers it has; the pieces go from N / 2 downwards
    done, parts = 0, []
    while done < half:
        count = min(piece, half - done); parts.append((half - done, count)); done += count
    for i, (top, count) in enumerate(parts):
        out.append("theorem %s_%d : Sums.free %s %s %d %d = true := by decide +kernel" % (name, i + 1, w, name, top, count))
    if len(parts) == 1:
        out += ["theorem %s_all : Sums.free %s %s %d %d = true := %s_1" % (name, w, name, half, half, name), ""]; continue
    # the pieces joined from the top: after piece i the stretch from N / 2 has that many numbers
    prev, covered = "%s_1" % name, parts[0][1]
    for i, (top, count) in enumerate(parts[1:], start=2):
        covered += count
        this = "%s_all" % name if i == len(parts) else "%s_to_%d" % (name, i)
        out.append("theorem %s : Sums.free %s %s %d %d = true := Sums.join rfl rfl %s %s_%d" % (this, w, name, half, covered, prev, name, i))
        prev = this
    out.append("")
term = "Sums.classes_nil %s %d" % (w, N)
for i in range(k - 1, -1, -1):
    term = "Sums.classes_cons rfl %s_all\n    (%s)" % (names[i], term)
out += ["theorem classes : Sums.classes %s %d [%s] = true :=\n  %s" % (w, N, ", ".join(names), term), "",
        # Lean's elaborator works out 2 ^ (N + 1) when it compares `whole` with what `ok_intro` asks for, and by default
        # it refuses an exponent above 256.
        "%stheorem ok : Sums.ok %s [%s] %d = true :=\n  Sums.ok_intro whole classes" % (
            "set_option exponentiation.threshold %d in\n" % (N + 2) if N + 1 > 256 else "", w, ", ".join(names), N), "",
        "end Answer", ""]
full = ", ".join("Answer." + n for n in names)
if plain:
    out += ["theorem Sums.%s : ∃ ms : List Nat, ms.length = %d ∧ Sums.ok %s ms %d = true :=\n  ⟨[%s], rfl, Answer.ok⟩" % (plain, k, w, N, full), ""]
else:
    out += ["theorem Sums.%s : Sums.%s.Statement :=\n  Sums.bridge_%s %d [%s] %d rfl Answer.ok" % (problem, problem, "weak" if weak else "schur", k, full, N), ""]
sys.stdout.write("\n".join(out))
