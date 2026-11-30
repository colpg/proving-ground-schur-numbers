import Sums.Statements
import Proofs.bridge_schur
import Sums.Lemmas

/-! Written by tools/make_answer.py from a colouring of 1 … 4 with 2 colours: its classes, the check of each class in pieces
of at most 1 number, and the pieces put together. -/

namespace Answer

def c1 : Nat := 0x12
def c2 : Nat := 0xc

theorem whole : Nat.beq (Sums.union [c1, c2]) (Nat.sub (Nat.pow 2 (Nat.add 4 1)) 2) = true := by decide +kernel

theorem c1_1 : Sums.free false c1 2 1 = true := by decide +kernel
theorem c1_2 : Sums.free false c1 1 1 = true := by decide +kernel
theorem c1_all : Sums.free false c1 2 2 = true := Sums.join rfl rfl c1_1 c1_2

theorem c2_1 : Sums.free false c2 2 1 = true := by decide +kernel
theorem c2_2 : Sums.free false c2 1 1 = true := by decide +kernel
theorem c2_all : Sums.free false c2 2 2 = true := Sums.join rfl rfl c2_1 c2_2

theorem classes : Sums.classes false 4 [c1, c2] = true :=
  Sums.classes_cons rfl c1_all
    (Sums.classes_cons rfl c2_all
    (Sums.classes_nil false 4))

theorem ok : Sums.ok false [c1, c2] 4 = true :=
  Sums.ok_intro whole classes

end Answer

theorem Sums.small_schur : Sums.small_schur.Statement :=
  Sums.bridge_schur 2 [Answer.c1, Answer.c2] 4 rfl Answer.ok
