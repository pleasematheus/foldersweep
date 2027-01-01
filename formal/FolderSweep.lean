import FolderSweep.Examples
import Lean.Elab.Command
import Lean.Util.CollectAxioms

open Lean in
run_cmd do
  let allowed := [``propext, ``Quot.sound, ``Classical.choice]
  let claims := [
    ``FolderSweep.root_covers,
    ``FolderSweep.mem_walkRoots,
    ``FolderSweep.walkRoots_nodup,
    ``FolderSweep.walk_roots_preserve_scope,
    ``FolderSweep.unique_cover,
    ``FolderSweep.walk_trace_safe,
    ``FolderSweep.completed_walk_attempts_safe,
    ``FolderSweep.Forest.empty_iff_erasable,
    ``FolderSweep.Forest.sweep_idempotent,
    ``FolderSweep.Forest.sweep_preserves_protected,
    ``FolderSweep.after_request,
    ``FolderSweep.reserved_work_can_finish,
    ``FolderSweep.reparse_point_is_never_plain,
    ``FolderSweep.nonempty_does_not_increment_errors,
    ``FolderSweep.safe_success]
  for claim in claims do
    for dependency in ← collectAxioms claim do
      unless allowed.contains dependency do
        throwError "{claim} depende de um axioma fora da lista permitida: {dependency}"
