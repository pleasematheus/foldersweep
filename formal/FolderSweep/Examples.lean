import FolderSweep.Cascade
import FolderSweep.Cancellation
import FolderSweep.Effects

namespace FolderSweep

example : walkRoots [["D:", "Projetos"], ["D:"], ["E:"], ["D:"]] = [["D:"], ["E:"]] :=
  by decide

example : walkRoots [["D:", "Projetos"], ["D:", "Projetos2"]] =
    [["D:", "Projetos"], ["D:", "Projetos2"]] := by decide

private def samplePolicy : Policy where
  selected := [["D:"], ["D:", "A"]]
  known := []
  pruned := [["D:", ".git"]]
  ordinary := fun _ => True

/-- Um alvo interno é aberto pelo ancestral, seu filho ilegível pode ser
    candidato, e o alvo interno termina sem tentativa de remoção. -/
example : WalkTrace samplePolicy []
    [.opened ["D:"], .opened ["D:", "A"], .attempt ["D:", "A", "B"], .other, .other] [] := by
  have available : ["D:"] ∈ walkRoots samplePolicy.selected := by decide
  have clearRoot : ¬ InScope samplePolicy.pruned ["D:"] := by
    simp [samplePolicy, InScope]
  have clearA : ¬ InScope samplePolicy.pruned ["D:", "A"] := by
    simp [samplePolicy, InScope]
  have clearB : ¬ InScope samplePolicy.pruned ["D:", "A", "B"] := by
    simp [samplePolicy, InScope]
  have unguardedB : ¬ Protected samplePolicy ["D:", "A", "B"] := by
    simp [samplePolicy, Protected]
  have guardedA : Protected samplePolicy ["D:", "A"] := Or.inl (by decide)
  exact .cons (.openRoot available clearRoot (fun _ _ => trivial))
    (.cons (.push ⟨"A", rfl⟩ clearA trivial)
      (.cons (.unreadable ⟨"B", rfl⟩ clearB trivial unguardedB)
        (.cons (.finishProtected guardedA) (.cons .finishRoot (.nil [])))))

example : Forest.sweep
    (.directory "A" false (.directory "B" false (.directory "C" false .nil .nil) .nil) .nil) =
      .nil := rfl

example : Forest.sweep (.directory "A" true (.directory "B" false .nil .nil) .nil) =
    .directory "A" true .nil .nil := rfl

example : Forest.sweep (.directory "A" false (.leaf "desktop.ini" .file .nil) .nil) =
    .directory "A" false (.leaf "desktop.ini" .file .nil) .nil := rfl

example : plainDirectory 0x410 = false := by decide

example : ¬ KernelResult ["arquivo-criado"] .removed := by
  intro result
  cases result

end FolderSweep
