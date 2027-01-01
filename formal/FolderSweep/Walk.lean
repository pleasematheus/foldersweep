import FolderSweep.Selection

namespace FolderSweep

def DirectChild (parent child : Path) : Prop :=
  ∃ name, parent ++ [name] = child

theorem DirectChild.strict {parent child : Path} (childOf : DirectChild parent child) :
    StrictAncestor parent child := by
  obtain ⟨name, rfl⟩ := childOf
  exact ⟨⟨[name], rfl⟩, by simp⟩

private theorem inside_of_child {selected : List Path} {parent child : Path}
    (covered : InScope selected parent) (childOf : DirectChild parent child) :
    Inside selected child := by
  obtain ⟨root, chosen, prefixToParent⟩ := covered
  exact ⟨root, chosen, prefixToParent.trans childOf.strict.1,
    Nat.lt_of_le_of_lt prefixToParent.length_le childOf.strict.2⟩

private theorem open_child {policy : Policy} {parent child : Path}
    (parentSafe : MayOpen policy parent) (childOf : DirectChild parent child)
    (clear : ¬ InScope policy.pruned child) (ordinary : policy.ordinary child) :
    MayOpen policy child := by
  obtain ⟨root, chosen, ancestor⟩ := inside_of_child parentSafe.1 childOf
  exact ⟨⟨root, chosen, ancestor.1⟩, clear, ordinary⟩

inductive Event where
  | opened (path : Path)
  | attempt (path : Path)
  | other

/-- O topo da pilha vem primeiro. O evento `attempt` ocorre antes da consulta
    ao estado atômico e antes da chamada ao sistema de arquivos. -/
inductive WalkStep (policy : Policy) : List Path → Event → List Path → Prop where
  | openRoot {root} (chosen : root ∈ walkRoots policy.selected)
      (clear : ¬ InScope policy.pruned root)
      (valid : ∀ ancestor, ancestor <+: root → policy.ordinary ancestor) :
      WalkStep policy [] (.opened root) [root]
  | push {parent child rest} (childOf : DirectChild parent child)
      (clear : ¬ InScope policy.pruned child) (ordinary : policy.ordinary child) :
      WalkStep policy (parent :: rest) (.opened child) (child :: parent :: rest)
  | unreadable {parent child rest} (childOf : DirectChild parent child)
      (clear : ¬ InScope policy.pruned child) (ordinary : policy.ordinary child)
      (unguarded : ¬ Protected policy child) :
      WalkStep policy (parent :: rest) (.attempt child) (parent :: rest)
  | finishChild {child parent rest} (unguarded : ¬ Protected policy child) :
      WalkStep policy (child :: parent :: rest) (.attempt child) (parent :: rest)
  | finishProtected {child parent rest} (guarded : Protected policy child) :
      WalkStep policy (child :: parent :: rest) .other (parent :: rest)
  | finishRoot {root} : WalkStep policy [root] .other []
  | skip {stack} : WalkStep policy stack .other stack

inductive StackSafe (policy : Policy) : List Path → Prop where
  | nil : StackSafe policy []
  | root {path} (safe : MayOpen policy path) : StackSafe policy [path]
  | child {path parent rest} (safe : MayOpen policy path)
      (childOf : DirectChild parent path) (below : StackSafe policy (parent :: rest)) :
      StackSafe policy (path :: parent :: rest)

theorem StackSafe.top {policy : Policy} {path : Path} {rest : List Path}
    (state : StackSafe policy (path :: rest)) : MayOpen policy path := by
  cases state with
  | root safe | child safe _ _ => exact safe

def EventSafe (policy : Policy) : Event → Prop
  | .opened path => MayOpen policy path
  | .attempt path => MayAttempt policy path
  | .other => True

theorem walk_step_safe {policy : Policy} {before after : List Path} {event : Event}
    (state : StackSafe policy before) (step : WalkStep policy before event after) :
    StackSafe policy after ∧ EventSafe policy event := by
  cases step with
  | openRoot chosen clear valid =>
    have safe : MayOpen policy _ :=
      ⟨⟨_, (mem_walkRoots.mp chosen).1, ⟨[], List.append_nil _⟩⟩,
        clear, valid _ ⟨[], List.append_nil _⟩⟩
    exact ⟨.root safe, safe⟩
  | push childOf clear ordinary =>
    have safe := open_child state.top childOf clear ordinary
    exact ⟨.child safe childOf state, safe⟩
  | unreadable childOf clear ordinary unguarded =>
    exact ⟨state, inside_of_child state.top.1 childOf, unguarded, clear, ordinary⟩
  | finishChild unguarded =>
    cases state with
    | child safe childOf below =>
      exact ⟨below, inside_of_child below.top.1 childOf, unguarded, safe.2.1, safe.2.2⟩
  | finishProtected _ =>
    cases state with
    | child _ _ below => exact ⟨below, trivial⟩
  | finishRoot => exact ⟨.nil, trivial⟩
  | skip => exact ⟨state, trivial⟩

inductive WalkTrace (policy : Policy) : List Path → List Event → List Path → Prop where
  | nil (stack) : WalkTrace policy stack [] stack
  | cons (head : WalkStep policy before event middle) (tail : WalkTrace policy middle events after) :
      WalkTrace policy before (event :: events) after

theorem walk_trace_safe {policy : Policy} {before after : List Path} {events : List Event}
    (trace : WalkTrace policy before events after) (state : StackSafe policy before) :
    StackSafe policy after ∧ ∀ event ∈ events, EventSafe policy event := by
  induction trace with
  | nil => exact ⟨state, by simp⟩
  | cons head _ ih =>
    obtain ⟨middleSafe, eventSafe⟩ := walk_step_safe state head
    obtain ⟨finalSafe, tailSafe⟩ := ih middleSafe
    refine ⟨finalSafe, fun event member => ?_⟩
    rcases List.mem_cons.mp member with rfl | tailMember
    · exact eventSafe
    · exact tailSafe event tailMember

theorem completed_walk_attempts_safe {policy : Policy} {events : List Event} {path : Path}
    (trace : WalkTrace policy [] events []) (attempt : Event.attempt path ∈ events) :
    MayAttempt policy path :=
  (walk_trace_safe trace .nil).2 _ attempt

end FolderSweep
