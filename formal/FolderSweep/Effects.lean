import FolderSweep.Walk

namespace FolderSweep

/-- Bits `FILE_ATTRIBUTE_DIRECTORY` e `FILE_ATTRIBUTE_REPARSE_POINT`. -/
def plainDirectory (attributes : UInt32) : Bool :=
  attributes &&& 0x10 != 0 && attributes &&& 0x400 == 0

theorem reparse_point_is_never_plain (attributes : UInt32)
    (reparse : attributes &&& 0x400 ≠ 0) : plainDirectory attributes = false := by
  simp [plainDirectory, reparse]

inductive RemovalResult where
  | removed
  | notEmpty
  | error
  deriving DecidableEq

/-- Contrato de `remove_dir` para diretórios comuns. As entradas são as que
    existem quando o kernel decide a remoção. Um erro de I/O é possível
    com qualquer conteúdo. -/
inductive KernelResult : List String → RemovalResult → Prop where
  | removed : KernelResult [] .removed
  | notEmpty (entry rest) : KernelResult (entry :: rest) .notEmpty
  | error (entries) : KernelResult entries .error

structure RemovalStats where
  deleted : Nat := 0
  errors : Nat := 0

def RemovalStats.record (stats : RemovalStats) : RemovalResult → RemovalStats
  | .removed => { stats with deleted := stats.deleted + 1 }
  | .notEmpty => stats
  | .error => { stats with errors := stats.errors + 1 }

theorem report_success_only_empty_at_removal {entries : List String} {result : RemovalResult}
    (decision : KernelResult entries result) (stats : RemovalStats)
    (reported : (stats.record result).deleted = stats.deleted + 1) : entries = [] := by
  cases decision <;> simp_all [RemovalStats.record]

theorem nonempty_does_not_increment_errors (stats : RemovalStats) :
    (stats.record .notEmpty).errors = stats.errors := rfl

theorem safe_success {policy : Policy} {stack : List Path} {events : List Event} {path : Path}
    (trace : WalkTrace policy [] events stack) (attempt : Event.attempt path ∈ events)
    {entries : List String} {result : RemovalResult} (decision : KernelResult entries result)
    (stats : RemovalStats) (reported : (stats.record result).deleted = stats.deleted + 1) :
    MayAttempt policy path ∧ entries = [] :=
  ⟨(walk_trace_safe trace .nil).2 _ attempt,
    report_success_only_empty_at_removal decision stats reported⟩

end FolderSweep
