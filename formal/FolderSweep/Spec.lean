namespace FolderSweep

/-- Caminho relativo ao volume, precedido pelo componente que identifica o volume.
    Cada componente já tem a representação usada na comparação em questão. -/
abbrev Path := List String

def StrictAncestor (parent child : Path) : Prop :=
  parent <+: child ∧ parent.length < child.length

def InScope (selected : List Path) (path : Path) : Prop :=
  ∃ root ∈ selected, root <+: path

def Inside (selected : List Path) (path : Path) : Prop :=
  ∃ root ∈ selected, StrictAncestor root path

structure Policy where
  selected : List Path
  known : List Path
  pruned : List Path
  ordinary : Path → Prop

def Protected (policy : Policy) (path : Path) : Prop :=
  path ∈ policy.selected ∨ path ∈ policy.known

def MayOpen (policy : Policy) (path : Path) : Prop :=
  InScope policy.selected path ∧ ¬ InScope policy.pruned path ∧ policy.ordinary path

def MayAttempt (policy : Policy) (path : Path) : Prop :=
  Inside policy.selected path ∧ ¬ Protected policy path ∧
    ¬ InScope policy.pruned path ∧ policy.ordinary path

end FolderSweep
