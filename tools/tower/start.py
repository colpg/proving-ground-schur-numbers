#!/usr/bin/env python3
"""start.py LEVEL_FILE U R OUT_FILE [--split S] [--pivot C]

Writes the plain start of one tower step, for a search to mend. LEVEL_FILE holds a colouring c of 1 … M - 1 with k
colours (one character for each number). The start is a colouring of 1 … N - 1, N = 3M + R, with k + 1 colours:

    1 … M - 1               the head: x has the colour c(U * x mod M)
    M                       the new colour
    M + 1 … M + S - 1       the head carried on: M + t has the colour of t
    M + S … 2M - 1          the new colour (S is R // 2 + 1 unless --split gives it), but M + R: the last colour of the level below,
                            or the colour C of --pivot
    2M … N - 1              the mirror image: N - x has the colour of x

and it prints how many sums x + y = z in one colour the start holds. Reads LEVEL_FILE, writes OUT_FILE."""
import sys

args = sys.argv[1:]
split = None
if "--split" in args:
    i = args.index("--split"); split = int(args[i + 1]); del args[i:i + 2]
pivot = None
if "--pivot" in args:
    i = args.index("--pivot"); pivot = int(args[i + 1]); del args[i:i + 2]
level_file, U, R, out = args[0], int(args[1]), int(args[2]), args[3]
D = "0123456789abcdefghijklmnopqrstuvwxyz"
c = [None] + [D.index(ch) for ch in "".join(open(level_file, encoding="ascii").read().split())]
M = len(c); k = max(c[1:]) + 1; N = 3 * M + R
assert 0 < R < M and (U * pow(U, -1, M)) % M == 1
S = R // 2 + 1 if split is None else split
col = [None] * N
for x in range(1, M): col[x] = c[U * x % M]
col[M] = k
for t in range(1, R + 1): col[M + t] = col[t] if t < S else k
# M + M = 2M, and 2M is the mirror image of M + R: so M + R and 2M cannot have the new colour. No colour of the
# head fits 2M either (every class holds pairs that sum to it). The published towers give both the colour that
# was the new one a level below, and mend the head around them: so does this start.
col[M + R] = k - 1 if pivot is None else pivot
for x in range(M + R + 1, 2 * M): col[x] = k
for x in range(1, 2 * M):
    if col[N - x] is None: col[N - x] = col[x]
assert all(v is not None for v in col[1:])
ms = [0] * (k + 1)
for x in range(1, N): ms[col[x]] |= 1 << x
sums = 0
for m in ms:
    b = m
    while b:
        low = b & -b; x = low.bit_length() - 1; b ^= low
        if 2 * x > N - 1: break
        sums += bin((m >> x) & m & ~((1 << x) - 1)).count("1")       # y >= x with x + y in the class
open(out, "w").write("".join(D[v] for v in col[1:]) + "\n")
print("N=%d M=%d R=%d U=%d split %d: a start of %d numbers with %d colours and %d sums in one colour" % (N, M, R, U, S, N - 1, k + 1, sums))
print("FIX %d %d %d %d" % (M, M + R, 2 * M, 2 * M + R))
