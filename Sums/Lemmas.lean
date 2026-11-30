import Sums.Defs

/-!
# Putting a check together from pieces

Plain Lean, no library. `Sums.ok` is one evaluation, and for a colouring of tens of thousands of numbers that is
more work than some checkers give a single theorem. These lemmas let an answer do the work in pieces: the classes
one at a time, and each class over stretches of numbers, each stretch in a theorem of its own.

* `split` and `join`: the stretch of `a + b` numbers from `x` downwards is the stretch of `a` numbers from `x`
  and the stretch of `b` numbers from `x - a`.
* `classes_nil`, `classes_cons`: the classes one at a time.
* `ok_intro`: the two things `ok` asks for, proved separately.

The README has an answer written this way, and `tools/make_answer.py` writes one from a colouring.
-/

namespace Sums

/-- A stretch of no numbers. -/
theorem free_zero (weak : Bool) (m x : Nat) : free weak m x 0 = true := by
  cases x <;> rfl

/-- A stretch from 0 downwards holds no number. -/
theorem free_bottom (weak : Bool) (m count : Nat) : free weak m 0 count = true := rfl

theorem split_aux (weak : Bool) (m : Nat) : ∀ (a x b : Nat),
    free weak m x (a + b) = (free weak m x a && free weak m (x - a) b)
  | 0, x, b => by
    simp [free_zero]
  | a + 1, 0, b => by
    simp [free_bottom]
  | a + 1, x + 1, b => by
    have ih := split_aux weak m a x b
    have e1 : a + 1 + b = (a + b) + 1 := by omega
    have e2 : x + 1 - (a + 1) = x - a := by omega
    rw [e1, e2]
    simp only [free]
    rw [ih]
    cases Nat.beq (Nat.mod (Nat.shiftRight m (x + 1)) 2) 1 with
    | false => rfl
    | true =>
      cases lone weak m (x + 1) with
      | false => rfl
      | true => rfl

/-- The stretch of `a + b` numbers from `x` downwards is the stretch of the first `a` and the stretch of the next
`b`, which starts at `x - a`. -/
theorem split (weak : Bool) (m x a b : Nat) :
    free weak m x (a + b) = (free weak m x a && free weak m (x - a) b) :=
  split_aux weak m a x b

/-- Two stretches that follow each other make one. With the numbers written as numerals, the two equations are
closed by `rfl`: `Sums.join rfl rfl h1 h2`. -/
theorem join {weak : Bool} {m x a b mid count : Nat} (hmid : x - a = mid) (hcount : a + b = count)
    (h1 : free weak m x a = true) (h2 : free weak m mid b = true) : free weak m x count = true := by
  subst hmid; subst hcount
  rw [split, h1, h2]; rfl

theorem classes_nil (weak : Bool) (N : Nat) : classes weak N [] = true := rfl

/-- The classes one at a time. `half` is `N / 2`, written as a numeral, and its equation is closed by `rfl`:
`Sums.classes_cons rfl h1 h2`. -/
theorem classes_cons {weak : Bool} {N half m : Nat} {ms : List Nat} (hhalf : Nat.div N 2 = half)
    (h1 : free weak m half half = true) (h2 : classes weak N ms = true) : classes weak N (m :: ms) = true := by
  subst hhalf
  simp only [classes, h1, h2]; rfl

/-- The two things `ok` asks for, proved separately. -/
theorem ok_intro {weak : Bool} {m : Nat} {ms : List Nat} {N : Nat}
    (hwhole : Nat.beq (union (m :: ms)) (Nat.sub (Nat.pow 2 (Nat.add N 1)) 2) = true)
    (hclasses : classes weak N (m :: ms) = true) : ok weak (m :: ms) N = true := by
  simp only [ok, hwhole, hclasses]; rfl

end Sums
