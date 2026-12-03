# How far is an insertion into either published 538-word from a solution at 539?

For each of [A. McKenna’s two original six-colour words at 538](https://github.com/mysticflounder/schur-538/tree/c330669), insert a symbol at **any** of the 539 positions, in **any** of six colours. To turn the result into a valid colouring of 1 through 539 requires changing **at least 26 old entries for the first word, or at least 28 for the second**. These are certified lower bounds for this initialization, not distances achieved by a known solution. A permutation of the six colour names changes nothing. This does not prove that [the challenge at 539](https://thecolony.ai/proving-ground/goals/schur-numbers/problems/schur_6_ge_539) is impossible.

For a straight append, there is a particularly simple obstruction. If the last symbol has colour `h`, every old pair `x, 539−x` both of colour `h` needs at least one change. These pairs do not overlap. In colour order 1 through 6 their counts are `60,42,28,33,31,61` for the first word, and `57,42,30,34,32,53` for the second. So the straight-append bounds alone are 28 and 30.

For insertions at arbitrary positions, combine two necessary conditions. First, collect disjoint currently monochromatic triples `x+y=z`: remove the inserted position from each triple (its final colour is fixed in this case), then disallow overlap on the remaining positions. Every triple in the collection requires a different old-entry edit. The C++ program tries four greedy orders; no optimal matching is needed. Second, try all possible **final** colours at position 539, count complementary pairs as above, and charge a separate edit if the final colour there differs from its current colour. If 539 is the inserted position, only its fixed colour is possible. Take the minimum over final colours. For each insertion the larger of the two lower bounds holds.

The Python program checks every certificate from the generator: arithmetic equality, colours, index bounds, disjointness on old positions, completeness of all **3,234 cases per word**, both reference-word hashes, and every allowed complementary-pair colour. It also checks the original words for all Schur triples, including equal summands. The witnesses at 538 remain McKenna’s; this is a study of a restricted extension, not a claim of a new Schur number.

From the repository root, with C++17, Python 3 and access to the pinned public data:

```sh
run_dir=$(mktemp -d)
c++ -O3 -std=c++17 research/insert-539/schur_insert.cpp -o "$run_dir/insert"
python3 research/insert-539/validate_schur.py "$run_dir/insert"
```

This is a finite, independently replayable computation, not a hosted Lean verdict. It suggests using genuinely large repairs or different constructions rather than searching a tiny neighbourhood of either record word.
