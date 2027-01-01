import FolderSweep.Spec

namespace FolderSweep

def WalkRoot (selected : List Path) (root : Path) : Prop :=
  root ∈ selected ∧ ¬ ∃ other ∈ selected, StrictAncestor other root

theorem root_covers (selected : List Path) (path : Path) (member : path ∈ selected) :
    ∃ root, WalkRoot selected root ∧ root <+: path := by
  classical
  by_cases nested : ∃ other ∈ selected, StrictAncestor other path
  · obtain ⟨other, chosen, shorter⟩ := nested
    obtain ⟨root, minimal, prefixToOther⟩ := root_covers selected other chosen
    exact ⟨root, minimal, prefixToOther.trans shorter.1⟩
  · exact ⟨path, ⟨member, nested⟩, ⟨[], List.append_nil path⟩⟩
termination_by path.length
decreasing_by exact shorter.2

theorem roots_do_not_overlap {selected : List Path} {left right : Path}
    (leftRoot : WalkRoot selected left) (rightRoot : WalkRoot selected right)
    (different : left ≠ right) : ¬ left <+: right := by
  intro prefixToRight
  obtain ⟨suffix, eq⟩ := prefixToRight
  cases suffix with
  | nil => exact different (by simpa using eq)
  | cons name tail =>
    apply rightRoot.2
    refine ⟨left, leftRoot.1, ⟨⟨name :: tail, eq⟩, ?_⟩⟩
    rw [← eq, List.length_append]
    simp

private def unique : List Path → List Path
  | [] => []
  | head :: tail => head :: (unique tail).filter (· != head)

@[simp] private theorem mem_unique (path : Path) (paths : List Path) :
    path ∈ unique paths ↔ path ∈ paths := by
  induction paths with
  | nil => rfl
  | cons head tail ih =>
    by_cases same : path = head
    · simp [unique, same]
    · simp [unique, ih, same]

private theorem unique_nodup (paths : List Path) : (unique paths).Nodup := by
  induction paths with
  | nil => exact List.nodup_nil
  | cons head tail ih =>
    rw [unique, List.nodup_cons]
    exact ⟨by simp, List.filter_sublist.nodup ih⟩

/-- A deduplicação exata ocorre antes de descartar alvos com ancestrais já selecionados. -/
def walkRoots (selected : List Path) : List Path :=
  (unique selected).filter fun path =>
    !(selected.any fun other => other.isPrefixOf path && decide (other.length < path.length))

theorem mem_walkRoots {selected : List Path} {path : Path} :
    path ∈ walkRoots selected ↔ WalkRoot selected path := by
  simp [walkRoots, WalkRoot, StrictAncestor, ← Bool.not_eq_true, List.any_eq_true]

theorem walkRoots_nodup (selected : List Path) : (walkRoots selected).Nodup := by
  unfold walkRoots
  exact List.filter_sublist.nodup (unique_nodup _)

theorem walk_roots_preserve_scope (selected : List Path) (path : Path) :
    InScope (walkRoots selected) path ↔ InScope selected path := by
  constructor
  · rintro ⟨root, chosen, covers⟩
    exact ⟨root, (mem_walkRoots.mp chosen).1, covers⟩
  · rintro ⟨target, chosen, covers⟩
    obtain ⟨root, minimal, prefixToTarget⟩ := root_covers selected target chosen
    exact ⟨root, mem_walkRoots.mpr minimal, prefixToTarget.trans covers⟩

theorem unique_cover {selected : List Path} {path left right : Path}
    (leftRoot : left ∈ walkRoots selected) (rightRoot : right ∈ walkRoots selected)
    (leftCovers : left <+: path) (rightCovers : right <+: path) : left = right := by
  by_cases same : left = right
  · exact same
  · rcases List.prefix_or_prefix_of_prefix leftCovers rightCovers with prefixLR | prefixRL
    · exact False.elim (roots_do_not_overlap (mem_walkRoots.mp leftRoot)
        (mem_walkRoots.mp rightRoot) same prefixLR)
    · exact False.elim (roots_do_not_overlap (mem_walkRoots.mp rightRoot)
        (mem_walkRoots.mp leftRoot) (Ne.symm same) prefixRL)

end FolderSweep
