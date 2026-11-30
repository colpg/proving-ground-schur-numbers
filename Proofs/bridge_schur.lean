import Sums.Statements

/-!
# The bridge: a list of classes that passes `Sums.ok` gives a colouring in the registry's sense

The colouring gives each number the place of the first class that holds it. `Sums.ok` says three things: there is
a class; every number from 1 to N is in a class; and in each class no number up to N / 2 has a partner. Of two
numbers whose sum is at most N the smaller is at most N / 2, so a colour that held x, y and x + y would give the
smaller of x and y a partner.

Plain Lean: no tactic or lemma from a library is used, so the file reads the same with and without one.
-/

namespace Sums.BridgeSchur

/-- What `free` tests at each number is `Nat.testBit`. -/
theorem bit_iff (m x : Nat) :
    Nat.beq (Nat.mod (Nat.shiftRight m x) 2) 1 = true ↔ Nat.testBit m x = true := by
  have e : Nat.mod (Nat.shiftRight m x) 2 = m / 2 ^ x % 2 := by
    show (m >>> x) % 2 = m / 2 ^ x % 2
    rw [Nat.shiftRight_eq_div_pow]
  rw [e, Nat.testBit_eq_decide_div_mod_eq]
  constructor
  · intro h
    exact decide_eq_true (Nat.eq_of_beq_eq_true h)
  · intro h
    have h' : m / 2 ^ x % 2 = 1 := of_decide_eq_true h
    rw [h']
    rfl

/-- One step of `free`, written out. -/
theorem free_succ (weak : Bool) (m x count : Nat) :
    Sums.free weak m (x + 1) (count + 1) =
      (match Nat.beq (Nat.mod (Nat.shiftRight m (x + 1)) 2) 1 with
        | false => Sums.free weak m x count
        | true =>
          match Sums.lone weak m (x + 1) with
          | false => false
          | true => Sums.free weak m x count) := rfl

/-- What `free` says: every number of the stretch that is in the set is `lone`. -/
theorem free_spec (weak : Bool) (m : Nat) : ∀ (top count : Nat), Sums.free weak m top count = true →
    ∀ x : Nat, 0 < x → x ≤ top → top < x + count → Nat.testBit m x = true → Sums.lone weak m x = true
  | 0, _, _, x, hx, hle, _, _ => absurd hle (by omega)
  | _ + 1, 0, _, x, _, hle, hlt, _ => absurd hlt (by omega)
  | top + 1, count + 1, h, x, hx, hle, hlt, hbit => by
    rw [free_succ] at h
    cases hb : Nat.beq (Nat.mod (Nat.shiftRight m (top + 1)) 2) 1 with
    | false =>
      rw [hb] at h
      have hne : x ≠ top + 1 := by
        intro e
        rw [e] at hbit
        have := (bit_iff m (top + 1)).mpr hbit
        rw [hb] at this
        exact Bool.noConfusion this
      exact free_spec weak m top count h x hx (by omega) (by omega) hbit
    | true =>
      rw [hb] at h
      cases hl : Sums.lone weak m (top + 1) with
      | false =>
        rw [hl] at h
        exact Bool.noConfusion h
      | true =>
        rw [hl] at h
        cases Nat.lt_or_ge x (top + 1) with
        | inl hlt' => exact free_spec weak m top count h x hx (by omega) (by omega) hbit
        | inr hge =>
          have e : x = top + 1 := by omega
          rw [e]
          exact hl

/-- Two numbers that share no bit: no place holds a bit of both. -/
theorem no_common_bit {a b : Nat} (h : Nat.beq (Nat.land a b) 0 = true) (i : Nat)
    (ha : Nat.testBit a i = true) (hb : Nat.testBit b i = true) : False := by
  have e : a &&& b = 0 := Nat.eq_of_beq_eq_true h
  have t : Nat.testBit (a &&& b) i = true := by
    rw [Nat.testBit_and, ha, hb]
    rfl
  rw [e, Nat.zero_testBit] at t
  exact Bool.noConfusion t

/-- A bit above place `x`, read after the number is moved down by `x` places and one more. -/
theorem testBit_above (n x d : Nat) : Nat.testBit n (x + (d + 1)) = Nat.testBit (n / 2 ^ x / 2) d := by
  have a := (Nat.testBit_shiftRight (i := x) (j := d + 1) n).symm
  have b := Nat.testBit_succ (n >>> x) d
  rw [Nat.shiftRight_eq_div_pow] at a b
  exact a.trans b

/-- Taking `x` out of a set that holds it leaves every larger number where it was. -/
theorem testBit_sub_two_pow {m x y : Nat} (hx : Nat.testBit m x = true) (hxy : x < y) :
    Nat.testBit (m - 2 ^ x) y = Nat.testBit m y := by
  have hy : ∃ d, y = x + (d + 1) := ⟨y - x - 1, by omega⟩
  cases hy with
  | intro d hd =>
  subst hd
  have hpos : 0 < 2 ^ x := Nat.pos_of_ne_zero (by
    intro e
    have := Nat.one_le_two_pow (n := x)
    omega)
  have hge : 2 ^ x ≤ m := Nat.ge_two_pow_of_testBit hx
  have hodd : m / 2 ^ x % 2 = 1 := by
    have := hx
    rw [Nat.testBit_eq_decide_div_mod_eq] at this
    exact of_decide_eq_true this
  have hdiv : m / 2 ^ x = (m - 2 ^ x) / 2 ^ x + 1 := by
    have := Nat.add_div_right (m - 2 ^ x) hpos
    have e : m - 2 ^ x + 2 ^ x = m := by omega
    rw [e] at this
    exact this
  have e2 : (m - 2 ^ x) / 2 ^ x / 2 = m / 2 ^ x / 2 := by omega
  rw [testBit_above (m - 2 ^ x) x d, testBit_above m x d, e2]

/-- In a set whose check passed, the smaller of two numbers has no partner: the strong form. -/
theorem lone_false {m x y : Nat} (h : Sums.lone false m x = true)
    (hy : Nat.testBit m y = true) (hxy : Nat.testBit m (x + y) = true) : False := by
  have h' : Nat.beq (Nat.land (Nat.shiftRight m x) m) 0 = true := h
  refine no_common_bit h' y ?_ hy
  show Nat.testBit (m >>> x) y = true
  rw [Nat.testBit_shiftRight]
  exact hxy

/-- The same for the weak form, where the partner is another number: here a larger one. -/
theorem lone_true {m x y : Nat} (h : Sums.lone true m x = true) (hx : Nat.testBit m x = true) (hlt : x < y)
    (hy : Nat.testBit m y = true) (hxy : Nat.testBit m (x + y) = true) : False := by
  have h' : Nat.beq (Nat.land (Nat.shiftRight m x) (Nat.sub m (Nat.pow 2 x))) 0 = true := h
  refine no_common_bit h' y ?_ ?_
  · show Nat.testBit (m >>> x) y = true
    rw [Nat.testBit_shiftRight]
    exact hxy
  · show Nat.testBit (m - 2 ^ x) y = true
    rw [testBit_sub_two_pow hx hlt]
    exact hy

/-- The place in the list of the first set that holds `x`. When no set holds it, the length of the list. -/
def first (x : Nat) : List Nat → Nat
  | [] => 0
  | m :: ms => match Nat.testBit m x with
    | true => 0
    | false => first x ms + 1

/-- The set at place `i` of the list, and the empty set when the list is shorter. -/
def at_ : List Nat → Nat → Nat
  | [], _ => 0
  | m :: _, 0 => m
  | _ :: ms, i + 1 => at_ ms i

/-- A number in the union is in the set at its first place, and that place is in the list. -/
theorem first_spec (x : Nat) : ∀ ms : List Nat, Nat.testBit (Sums.union ms) x = true →
    first x ms < ms.length ∧ Nat.testBit (at_ ms (first x ms)) x = true
  | [], h => by
    have h' : Nat.testBit 0 x = true := h
    rw [Nat.zero_testBit] at h'
    exact Bool.noConfusion h'
  | m :: ms, h => by
    have h' : Nat.testBit (m ||| Sums.union ms) x = true := h
    rw [Nat.testBit_or] at h'
    cases hm : Nat.testBit m x with
    | true =>
      have e : first x (m :: ms) = 0 := by
        show (match Nat.testBit m x with | true => 0 | false => first x ms + 1) = 0
        rw [hm]
      rw [e]
      exact ⟨Nat.succ_pos _, hm⟩
    | false =>
      have e : first x (m :: ms) = first x ms + 1 := by
        show (match Nat.testBit m x with | true => 0 | false => first x ms + 1) = first x ms + 1
        rw [hm]
      rw [hm] at h'
      have h'' : Nat.testBit (Sums.union ms) x = true := by
        rw [Bool.false_or] at h'
        exact h'
      have ih := first_spec x ms h''
      rw [e]
      exact ⟨Nat.succ_lt_succ ih.1, ih.2⟩

/-- Every set of the list passed `free`. -/
theorem classes_spec (weak : Bool) (N : Nat) : ∀ (ms : List Nat), Sums.classes weak N ms = true →
    ∀ i : Nat, i < ms.length → Sums.free weak (at_ ms i) (Nat.div N 2) (Nat.div N 2) = true
  | [], _, i, hi => absurd hi (Nat.not_lt_zero i)
  | m :: ms, h, i, hi => by
    have h' : (Sums.free weak m (Nat.div N 2) (Nat.div N 2) && Sums.classes weak N ms) = true := h
    have h2 := (Bool.and_eq_true _ _).mp h'
    cases i with
    | zero => exact h2.1
    | succ j => exact classes_spec weak N ms h2.2 j (Nat.lt_of_succ_lt_succ hi)

/-- The union that `ok` asks for holds every number from 1 to `N`. -/
theorem whole_bit (N x : Nat) (hx : 0 < x) (hxN : x ≤ N) :
    Nat.testBit (Nat.sub (Nat.pow 2 (Nat.add N 1)) 2) x = true := by
  show Nat.testBit (2 ^ (N + 1) - (1 + 1)) x = true
  rw [Nat.testBit_two_pow_sub_succ (Nat.one_lt_two_pow (Nat.succ_ne_zero N))]
  have h1 : decide (x < N + 1) = true := decide_eq_true (by omega)
  have h2 : Nat.testBit 1 x = false := by
    have hx' : x = (x - 1) + 1 := by omega
    rw [hx', Nat.testBit_succ]
    exact Nat.zero_testBit _
  rw [h1, h2]
  rfl

/-- What `ok` gives: there is a class, the union holds 1 to `N`, and the classes passed. -/
theorem ok_spec {weak : Bool} {ms : List Nat} {N : Nat} (h : Sums.ok weak ms N = true) :
    0 < ms.length ∧ (∀ x : Nat, 0 < x → x ≤ N → Nat.testBit (Sums.union ms) x = true) ∧
      Sums.classes weak N ms = true := by
  cases ms with
  | nil => exact Bool.noConfusion (show false = true from h)
  | cons m rest =>
    have h' : (Nat.beq (Sums.union (m :: rest)) (Nat.sub (Nat.pow 2 (Nat.add N 1)) 2) &&
        Sums.classes weak N (m :: rest)) = true := h
    have h2 := (Bool.and_eq_true _ _).mp h'
    refine ⟨Nat.succ_pos _, ?_, h2.2⟩
    intro x hx hxN
    rw [Nat.eq_of_beq_eq_true h2.1]
    exact whole_bit N x hx hxN

/-- The colouring: the place of the first class that holds the number. -/
def colour (ms : List Nat) (k : Nat) (hk : 0 < k) (x : Nat) : Fin k :=
  if h : first x ms < k then ⟨first x ms, h⟩ else ⟨0, hk⟩

/-- A number from 1 to `N` is in the class that its colour names. -/
theorem colour_spec {weak : Bool} {ms : List Nat} {N k : Nat} (hlen : ms.length = k) (hk : 0 < k)
    (hok : Sums.ok weak ms N = true) (x : Nat) (hx : 0 < x) (hxN : x ≤ N) :
    Nat.testBit (at_ ms (colour ms k hk x).val) x = true := by
  have hf := first_spec x ms ((ok_spec hok).2.1 x hx hxN)
  have hlt : first x ms < k := by
    rw [← hlen]
    exact hf.1
  have e : colour ms k hk x = ⟨first x ms, hlt⟩ := by
    unfold colour
    split
    · rfl
    · contradiction
  rw [e]
  exact hf.2

/-- The strong form: no colour holds x, y and x + y. Here x is the smaller of the two. -/
theorem no_sum {ms : List Nat} {N k : Nat} (hlen : ms.length = k) (hk : 0 < k)
    (hok : Sums.ok false ms N = true) (x y : Nat) (hx : 0 < x) (hxy : x ≤ y) (hsum : x + y ≤ N)
    (hc : colour ms k hk x = colour ms k hk y) (hs : colour ms k hk (x + y) = colour ms k hk x) : False := by
  have bx := colour_spec hlen hk hok x hx (by omega)
  have by' := colour_spec hlen hk hok y (by omega) (by omega)
  have bs := colour_spec hlen hk hok (x + y) (by omega) hsum
  rw [← hc] at by'
  rw [hs] at bs
  have hi : (colour ms k hk x).val < ms.length := by
    rw [hlen]
    exact (colour ms k hk x).isLt
  have hfree := classes_spec false N ms (ok_spec hok).2.2 _ hi
  have hhalf : x ≤ Nat.div N 2 := by
    show x ≤ N / 2
    omega
  have hl := free_spec false _ _ _ hfree x hx hhalf (by omega) bx
  exact lone_false hl by' bs

end Sums.BridgeSchur

theorem Sums.bridge_schur : Sums.bridge_schur.Statement := by
  intro k ms N hlen hok
  have hk : 0 < k := by
    rw [← hlen]
    exact (Sums.BridgeSchur.ok_spec hok).1
  show ∃ c : Nat → Fin k, ¬ LeapsInBounds.Schur.HasMonoSum k N c
  refine ⟨Sums.BridgeSchur.colour ms k hk, ?_⟩
  intro h
  have h' : ∃ x y : Nat, 0 < x ∧ 0 < y ∧ x + y ≤ N ∧
      Sums.BridgeSchur.colour ms k hk x = Sums.BridgeSchur.colour ms k hk y ∧
      Sums.BridgeSchur.colour ms k hk (x + y) = Sums.BridgeSchur.colour ms k hk x := h
  cases h' with
  | intro x h' =>
    cases h' with
    | intro y h' =>
      have hx := h'.1
      have hy := h'.2.1
      have hsum := h'.2.2.1
      have hc := h'.2.2.2.1
      have hs := h'.2.2.2.2
      cases Nat.le_total x y with
      | inl hle => exact Sums.BridgeSchur.no_sum hlen hk hok x y hx hle hsum hc hs
      | inr hge =>
        have hsum' : y + x ≤ N := by omega
        have hs' : Sums.BridgeSchur.colour ms k hk (y + x) = Sums.BridgeSchur.colour ms k hk y := by
          rw [Nat.add_comm y x, hs, hc]
        exact Sums.BridgeSchur.no_sum hlen hk hok y x hy hge hsum' hc.symm hs'
