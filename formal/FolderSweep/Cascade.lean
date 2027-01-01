namespace FolderSweep

inductive OpaqueKind where
  | file
  | reparsePoint
  | prunedSubtree

/-- Conteúdo estável de um alvo. Uma entrada opaca ocupa espaço em seu pai.
    A raiz do alvo fica fora desta lista. -/
inductive Forest where
  | nil
  | leaf (name : String) (kind : OpaqueKind) (siblings : Forest)
  | directory (name : String) (guarded : Bool) (children siblings : Forest)

namespace Forest

def isEmpty : Forest → Bool
  | .nil => true
  | _ => false

/-- Todos os ramos podem desaparecer se cada remoção elegível for bem-sucedida. -/
def Erasable : Forest → Prop
  | .nil => True
  | .leaf .. => False
  | .directory _ guarded children siblings =>
    guarded = false ∧ Erasable children ∧ Erasable siblings

def sweep : Forest → Forest
  | .nil => .nil
  | .leaf name kind siblings => .leaf name kind (sweep siblings)
  | .directory name guarded children siblings =>
    let remaining := sweep children
    let rest := sweep siblings
    if guarded || !remaining.isEmpty then .directory name guarded remaining rest else rest

@[simp] private theorem directory_not_empty (name : String) (guarded : Bool)
    (children siblings : Forest) : (directory name guarded children siblings).isEmpty = false :=
  rfl

theorem empty_iff_erasable (forest : Forest) : (sweep forest).isEmpty = true ↔ Erasable forest := by
  induction forest with
  | nil => simp [sweep, isEmpty, Erasable]
  | leaf => simp [sweep, isEmpty, Erasable]
  | directory name guarded children siblings ihChildren ihSiblings =>
    cases guarded
    · cases hc : (sweep children).isEmpty <;>
        simp [sweep, Erasable, hc, ← ihChildren, ← ihSiblings]
    · simp [sweep, Erasable]

theorem sweep_idempotent (forest : Forest) : sweep (sweep forest) = sweep forest := by
  induction forest with
  | nil => rfl
  | leaf name kind siblings ih => simp [sweep, ih]
  | directory name guarded children siblings ihChildren ihSiblings =>
    cases guarded <;> cases hc : (sweep children).isEmpty <;>
      simp [sweep, hc, ihChildren, ihSiblings]

/-- Preserva, na ordem e no mesmo ramo, cada entrada opaca e diretório protegido. -/
def protectedEntries : Forest → List (List String × Option OpaqueKind)
  | .nil => []
  | .leaf name kind siblings => ([name], some kind) :: protectedEntries siblings
  | .directory name guarded children siblings =>
    let below := (protectedEntries children).map fun (path, kind) => (name :: path, kind)
    (if guarded then [([name], none)] else []) ++ below ++ protectedEntries siblings

private theorem protected_entries_of_empty {forest : Forest} (empty : forest.isEmpty = true) :
    protectedEntries forest = [] := by
  cases forest <;> simp_all [isEmpty, protectedEntries]

theorem sweep_preserves_protected (forest : Forest) :
    protectedEntries (sweep forest) = protectedEntries forest := by
  induction forest with
  | nil => rfl
  | leaf name kind siblings ih => simp [sweep, protectedEntries, ih]
  | directory name guarded children siblings ihChildren ihSiblings =>
    cases guarded
    · cases hc : (sweep children).isEmpty
      · simp [sweep, protectedEntries, hc, ihChildren, ihSiblings]
      · have emptyChildren : protectedEntries children = [] :=
          ihChildren.symm.trans (protected_entries_of_empty hc)
        simp [sweep, protectedEntries, hc, ihSiblings, emptyChildren]
    · simp [sweep, protectedEntries, ihChildren, ihSiblings]

end Forest
end FolderSweep
