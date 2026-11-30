import Sums.Statements
import Proofs.bridge_weak
import Sums.Lemmas

/-! Written by tools/make_answer.py from a colouring of 1 … 8 with 2 colours: its classes, the check of each class in pieces
of at most 1 number, and the pieces put together. -/

namespace Answer

def c1 : Nat := 0x116
def c2 : Nat := 0xe8

theorem whole : Nat.beq (Sums.union [c1, c2]) (Nat.sub (Nat.pow 2 (Nat.add 8 1)) 2) = true := by decide +kernel

theorem c1_1 : Sums.free true c1 4 1 = true := by decide +kernel
theorem c1_2 : Sums.free true c1 3 1 = true := by decide +kernel
theorem c1_3 : Sums.free true c1 2 1 = true := by decide +kernel
theorem c1_4 : Sums.free true c1 1 1 = true := by decide +kernel
theorem c1_to_2 : Sums.free true c1 4 2 = true := Sums.join rfl rfl c1_1 c1_2
theorem c1_to_3 : Sums.free true c1 4 3 = true := Sums.join rfl rfl c1_to_2 c1_3
theorem c1_all : Sums.free true c1 4 4 = true := Sums.join rfl rfl c1_to_3 c1_4

theorem c2_1 : Sums.free true c2 4 1 = true := by decide +kernel
theorem c2_2 : Sums.free true c2 3 1 = true := by decide +kernel
theorem c2_3 : Sums.free true c2 2 1 = true := by decide +kernel
theorem c2_4 : Sums.free true c2 1 1 = true := by decide +kernel
theorem c2_to_2 : Sums.free true c2 4 2 = true := Sums.join rfl rfl c2_1 c2_2
theorem c2_to_3 : Sums.free true c2 4 3 = true := Sums.join rfl rfl c2_to_2 c2_3
theorem c2_all : Sums.free true c2 4 4 = true := Sums.join rfl rfl c2_to_3 c2_4

theorem classes : Sums.classes true 8 [c1, c2] = true :=
  Sums.classes_cons rfl c1_all
    (Sums.classes_cons rfl c2_all
    (Sums.classes_nil true 8))

theorem ok : Sums.ok true [c1, c2] 8 = true :=
  Sums.ok_intro whole classes

end Answer

theorem Sums.small_weak : Sums.small_weak.Statement :=
  Sums.bridge_weak 2 [Answer.c1, Answer.c2] 8 rfl Answer.ok
