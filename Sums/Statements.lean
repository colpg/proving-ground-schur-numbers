import LeapsInBounds.Statements.Schur
import Sums.Defs

/-!
# One named statement per problem

Written by the maintainer's generator. Every statement uses `LowerBound` or `WeakLowerBound` of the registry Leaps in
Bounds, whose file is copied unchanged into `LeapsInBounds/Statements/`. The two bridges also use this goal's own
check, `Sums.ok`.
-/

/-- A list of k sets of numbers that passes this goal's check up to N, in the strong form, gives a colouring of 1 … N with k colours in which no colour holds x, y and x + y. So the Schur number S(k) is at least N. -/
abbrev Sums.bridge_schur.Statement : Prop :=
  ∀ (k : Nat) (ms : List Nat) (N : Nat), ms.length = k → Sums.ok false ms N = true →
    LeapsInBounds.Schur.LowerBound k N

/-- A list of k sets of numbers that passes this goal's check up to N, in the weak form, gives a colouring of 1 … N with k colours in which no colour holds two different numbers and their sum. So the weak Schur number WS(k) is at least N. -/
abbrev Sums.bridge_weak.Statement : Prop :=
  ∀ (k : Nat) (ms : List Nat) (N : Nat), ms.length = k → Sums.ok true ms N = true →
    LeapsInBounds.Schur.WeakLowerBound k N

/-- Some colouring of 1, 2, 3, 4 with two colours has no colour holding x, y and x + y. One is 1 and 4 against 2 and 3. -/
abbrev Sums.small_schur.Statement : Prop :=
  LeapsInBounds.Schur.LowerBound 2 4

/-- Some colouring of 1 to 8 with two colours has no colour holding two different numbers and their sum. One is 1, 2, 4, 8 against 3, 5, 6, 7. -/
abbrev Sums.small_weak.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 2 8

/-- Some colouring of 1 … 539 with 6 colours has no colour holding x, y and x + y. The longest colouring known reaches 538. -/
abbrev Sums.schur_6_ge_539.Statement : Prop :=
  LeapsInBounds.Schur.LowerBound 6 539

/-- Some colouring of 1 … 1779 with 7 colours has no colour holding x, y and x + y. The longest colouring known reaches 1778. -/
abbrev Sums.schur_7_ge_1779.Statement : Prop :=
  LeapsInBounds.Schur.LowerBound 7 1779

/-- Some colouring of 1 … 5846 with 8 colours has no colour holding x, y and x + y. The longest colouring known reaches 5845. -/
abbrev Sums.schur_8_ge_5846.Statement : Prop :=
  LeapsInBounds.Schur.LowerBound 8 5846

/-- Some colouring of 1 … 18921 with 9 colours has no colour holding x, y and x + y. The longest colouring known reaches 18920. -/
abbrev Sums.schur_9_ge_18921.Statement : Prop :=
  LeapsInBounds.Schur.LowerBound 9 18921

/-- Some colouring of 1 … 62374 with 10 colours has no colour holding x, y and x + y. The longest colouring known reaches 62373. -/
abbrev Sums.schur_10_ge_62374.Statement : Prop :=
  LeapsInBounds.Schur.LowerBound 10 62374

/-- Some colouring of 1 … 208 with 5 colours has no colour holding two different numbers and their sum. The longest colouring known reaches 207. -/
abbrev Sums.weak_5_ge_208.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 5 208

/-- Some colouring of 1 … 651 with 6 colours has no colour holding two different numbers and their sum. The longest colouring known reaches 650. -/
abbrev Sums.weak_6_ge_651.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 6 651

/-- Some colouring of 1 … 2155 with 7 colours has no colour holding two different numbers and their sum. The longest colouring known reaches 2154. -/
abbrev Sums.weak_7_ge_2155.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 7 2155

/-- Some colouring of 1 … 7115 with 8 colours has no colour holding two different numbers and their sum. The longest colouring known reaches 7114. -/
abbrev Sums.weak_8_ge_7115.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 8 7115

/-- Some colouring of 1 … 23383 with 9 colours has no colour holding two different numbers and their sum. The longest colouring known reaches 23382. -/
abbrev Sums.weak_9_ge_23383.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 9 23383

/-- Some colouring of 1 … 75994 with 10 colours has no colour holding two different numbers and their sum. The longest colouring known reaches 75993. -/
abbrev Sums.weak_10_ge_75994.Statement : Prop :=
  LeapsInBounds.Schur.WeakLowerBound 10 75994
