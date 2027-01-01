namespace FolderSweep

/-- O bit `pending` representa o ponto de execução da worker após a reserva. -/
structure Gate where
  requested : Bool
  pending : Bool

inductive GateEvent where
  | request
  | reserve
  | complete
  deriving DecidableEq

inductive GateStep : Gate → GateEvent → Gate → Prop where
  | request (pending) : GateStep ⟨false, pending⟩ .request ⟨true, pending⟩
  | repeatRequest (pending) : GateStep ⟨true, pending⟩ .request ⟨true, pending⟩
  | reserve : GateStep ⟨false, false⟩ .reserve ⟨false, true⟩
  | complete (requested) : GateStep ⟨requested, true⟩ .complete ⟨requested, false⟩

inductive GateTrace : Gate → List GateEvent → Gate → Prop where
  | nil (g) : GateTrace g [] g
  | cons (step : GateStep before event middle) (rest : GateTrace middle events after) :
      GateTrace before (event :: events) after

/-- Toda execução posterior ao pedido preserva o cancelamento, proíbe outra
    reserva e limita a uma a quantidade de conclusões pendentes. -/
theorem after_request {before after : Gate} {events : List GateEvent}
    (trace : GateTrace before events after) (requested : before.requested = true) :
    after.requested = true ∧ GateEvent.reserve ∉ events ∧
      events.count .complete ≤ before.pending.toNat := by
  induction trace with
  | nil => simp [requested]
  | cons step _ ih =>
    cases step with
    | request | reserve => contradiction
    | repeatRequest pending =>
      simpa using ih rfl
    | complete requestedFlag =>
      obtain ⟨sticky, noReserve, countBound⟩ := ih requested
      exact ⟨sticky, by simpa using noReserve, by simpa using countBound⟩

theorem reserved_work_can_finish :
    GateTrace ⟨false, false⟩ [.reserve, .request, .complete] ⟨true, false⟩ :=
  .cons .reserve (.cons (.request true) (.cons (.complete true) (.nil _)))

end FolderSweep
