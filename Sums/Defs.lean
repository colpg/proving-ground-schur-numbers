/-!
# A colouring as its classes, and a check for "no class holds x, y and x + y" that Lean's kernel can run

Plain Lean, no library. A set of numbers is written as one number: bit `x` of it says whether `x` is in the set.
So `0b10010` is the set of 1 and 4, and `0b01100` the set of 2 and 3. A colouring of `1 … N` is the list of its
classes, one set for each colour: `[0b10010, 0b01100]` colours 1 and 4 with the first colour and 2 and 3 with the
second.

A number `x` of a class has a partner when some `y` of the class has `x + y` in the class too. Move the class down
by `x` places and both conditions are bits in the same position, so `x` has no partner exactly when the class
moved down by `x` and the class itself share no bit. For the weak form, where `x + x` is allowed, `x` itself is
taken out of the class first.

The check of one class over a stretch of numbers is `free`, which walks the stretch from its top number
downwards. A stretch can be cut in two and each half checked on its own, which is how a long colouring is led through checkers that give each theorem a limited amount of work.
Only the numbers up to `N / 2` need the check: of two numbers whose sum is at most `N`, the smaller is at most
`N / 2`, and it is the partner of the other.

The functions are written with `Nat.add`, `Nat.beq` and the like, and not with the signs. Lean's kernel computes
those functions on numerals in one step, and a sign costs it several steps first. `Nat.add a b` is `a + b` by
definition, and so on: `Nat.sub` is subtraction that stops at zero, `Nat.div` and `Nat.mod` are division and
remainder, `Nat.pow` is the power, `Nat.beq a b` says whether `a = b`, `Nat.land` and `Nat.lor` are the bitwise
and and or, and `Nat.shiftRight a b` is `a / 2 ^ b`.
-/

namespace Sums

/-- `x` is in the set `m`, and no `y` in `m` has `x + y` in `m`: none at all when `weak` is `false`, and none other
than `x` itself when `weak` is `true`. Use it only for an `x` that is in `m`. -/
def lone (weak : Bool) (m x : Nat) : Bool :=
  match weak with
  | false => Nat.beq (Nat.land (Nat.shiftRight m x) m) 0
  | true => Nat.beq (Nat.land (Nat.shiftRight m x) (Nat.sub m (Nat.pow 2 x))) 0

/-- Of the `count` numbers from `top` downwards, which are `top`, `top - 1` and so on, and never below 1, each
one that is in the set `m` has no partner in `m`.

It walks downwards, and not upwards with a number that grows, for the kernel's sake: here the number itself is
what the recursion runs on, so at every step it is a numeral. Walking upwards, the number at step `t` would be
`1 + 1 + … + 1` written out `t` deep, and the same check of 2,900 numbers took the kernel 55 seconds and not 3. -/
def free (weak : Bool) (m : Nat) : Nat → Nat → Bool
  | 0, _ => true
  | _, 0 => true
  | x + 1, count + 1 =>
    match Nat.beq (Nat.mod (Nat.shiftRight m (x + 1)) 2) 1 with
    | false => free weak m x count
    | true =>
      match lone weak m (x + 1) with
      | false => false
      | true => free weak m x count

/-- The numbers that are in one of the sets. -/
def union : List Nat → Nat
  | [] => 0
  | m :: ms => Nat.lor m (union ms)

/-- Each of the sets is free of partners among the numbers `1 … N / 2`. -/
def classes (weak : Bool) (N : Nat) : List Nat → Bool
  | [] => true
  | m :: ms => and (free weak m (Nat.div N 2) (Nat.div N 2)) (classes weak N ms)

/-- There is at least one set, the sets together are exactly the numbers `1 … N`, and no set holds `x`, `y` and
`x + y`: for any `x` and `y` when `weak` is `false`, and for different `x` and `y` when `weak` is `true`. The sets
may overlap; a number that is in several takes the colour of the first. -/
def ok (weak : Bool) (ms : List Nat) (N : Nat) : Bool :=
  match ms with
  | [] => false
  | _ :: _ => and (Nat.beq (union ms) (Nat.sub (Nat.pow 2 (Nat.add N 1)) 2)) (classes weak N ms)

example : lone false 0b10010 1 = true := by decide
example : lone false 0b110010 1 = false := by decide
example : lone false 0b0110 1 = false := by decide
example : lone true 0b0110 1 = true := by decide
example : free false 0b10010 2 2 = true := by decide
example : free false 0b110010 2 1 = true := by decide
example : free false 0b110010 2 2 = false := by decide
example : free false 0b110010 2 9 = false := by decide
example : free false 0b110010 0 9 = true := by decide
example : union [0b10010, 0b01100] = 0b11110 := by decide
-- 1 and 4 against 2 and 3: no class holds x, y and x + y. This is why S(2) is at least 4.
example : ok false [0b10010, 0b01100] 4 = true := by decide
-- five numbers cannot be coloured so with two colours: wherever 5 goes, a class gets a partner
example : ok false [0b110010, 0b01100] 5 = false := by decide
example : ok false [0b10010, 0b101100] 5 = false := by decide
-- a number left out, a 0 put in, a number above N
example : ok false [0b10010, 0b00100] 4 = false := by decide
example : ok false [0b10011, 0b01100] 4 = false := by decide
example : ok false [0b110010, 0b01100] 4 = false := by decide
-- no class at all colours nothing, not even no numbers
example : ok false [] 0 = false := by decide
example : ok false [0] 0 = true := by decide
-- 1 + 1 = 2 in one class is a partner in the strong form and none in the weak form
example : ok false [0b0110, 0b1000] 3 = false := by decide
example : ok true [0b0110, 0b1000] 3 = true := by decide
-- the weak form with two colours reaches 8: 1 2 4 8 against 3 5 6 7
example : ok true [0b100010110, 0b011101000] 8 = true := by decide
example : ok true [0b1100010110, 0b011101000] 9 = false := by decide
example : ok true [0b100010110, 0b1011101000] 9 = false := by decide
-- classes that overlap are allowed when each is free of partners
example : ok false [0b1010, 0b1100] 3 = true := by decide
example : ok false [0b10010, 0b11100] 4 = false := by decide
-- a stretch can be cut in two
example : free false 0b10010 4 4 = (free false 0b10010 4 2 && free false 0b10010 2 2) := by decide

end Sums
