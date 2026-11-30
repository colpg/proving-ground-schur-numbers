#!/usr/bin/env python3
"""verify.py COLOURING_FILE K [--weak]

Checks a colouring of 1 … n (one character for each number, 0-9 then a-z; line breaks ignored): at most K colours,
and no colour holds x, y and x + y (with --weak: no colour holds two different numbers and their sum).
Written apart from the search and sharing no code with it. Prints HOLDS with n and the size of each class, or the
first sum it finds. Exit code 0 only when the colouring holds."""
import sys

weak = "--weak" in sys.argv
path, K = [a for a in sys.argv[1:] if a != "--weak"][:2]
K = int(K)
word = "".join(open(path, encoding="ascii").read().split())
D = "0123456789abcdefghijklmnopqrstuvwxyz"
n = len(word)
classes = [set() for _ in range(K)]
for i, ch in enumerate(word):
    c = D.index(ch)
    if c >= K: sys.exit("number %d has colour %d, outside 0 … %d" % (i + 1, c, K - 1))
    classes[c].add(i + 1)
for c, s in enumerate(classes):
    for x in sorted(s):
        if 2 * x > n: break
        for y in s:
            if y < x or (weak and y == x): continue
            if x + y in s: sys.exit("FAILS: colour %d holds %d, %d and %d" % (c, x, y, x + y))
print("HOLDS: 1 … %d with %d colours; class sizes %s" % (n, K, [len(s) for s in classes]))
