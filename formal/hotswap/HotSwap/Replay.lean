-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Copy
import Plasm.Trace

namespace HotSwap.Replay

open Plasm Plasm.Trace

/-- Symbolic fixtures based on k_hs_gen0 through k_hs_gen3. The numbers are
    local to this trace. No device permissions or real receipts are produced. -/
private def image (t : Target) (q : Queue) (slot gen : Nat) : Record :=
  {image := gen, generation := gen, slot, contract := 1, target := t.name, queue := q,
   wg := if gen = 0 then 256 else if gen = 2 then 128 else 64
   mul := 1, shr := if gen = 2 then 2 else 0
   lds := if gen = 1 then (if t.name = "gfx1250" ∧ q = .pm4 then 0 else 256)
          else if gen = 2 then 4096 else if gen = 3 then 512 else 0
   dynamic := if gen = 3 then 8192 else 0
   minimum := if gen = 3 then 6400 else 0}

private def fixtures (arch kind : String) (copy : Bool := false) : Parse Config := do
  let t ← target arch
  let q ← queue kind
  if q ∉ t.queues then throw "queue unavailable"
  let record := fun i g =>
    if copy then {image t q i 0 with image := g, generation := g, contract := 2, shr := 2}
    else image t q i g
  return {session := 1, configuration := 1, policy := 1, rules := 1, target := t, queue := q,
          slots := 2, capacity := 4, golden := fun i => record i 0
          catalog := fun i g => if g ≤ (if copy then 1 else 3) then some (record i g) else none}

private def outcome : String → Parse Outcome
  | "ok" => pure .ready
  | "timeout" => pure .timeout
  | "cache" => pure .cacheError
  | "stream" => pure .streamError
  | _ => throw "unknown backend outcome"

private def status : Status → String
  | .ok => "ok"
  | .denied => "denied"
  | .busy => "busy"
  | .pending => "pending"
  | .drain => "drain"
  | .icache => "icache"
  | .rebind => "rebind"

private def describe (c : Config) (s : Registry) : String :=
  let cells := (List.range c.capacity).map fun i =>
    match s.cells i with
    | none => "F"
    | some r =>
      if selected s r then "A" else if s.pending i then "D" else if s.everActive i then "R" else "S"
  let gens := (List.range c.slots).map fun i => (read c s.active i).generation
  s!"{fields (s.sequence :: s.epoch :: gens)} {String.join cells}"

private def resident (c : Config) (s : Registry) (cell serial : String) : Parse Resident := do
  let i ← number cell
  let r := ((s.cells i).map Resident.record).getD (c.golden 0)
  return ⟨⟨c.session, i, ← number serial⟩, r⟩

private def install (c : Config) (slot gen evidence : String) : Parse (Record × Receipt) := do
  let g ← number gen
  let i ← number slot
  let some r := c.catalog i g | throw "unknown fixture image"
  let p : Receipt := ⟨g, g, c.rules, true, true, true⟩
  match evidence with
  | "ok" => return (r, p)
  | "changed" => return (r, {p with installed := g + 1})
  | "writable" => return (r, {p with readOnly := false})
  | "untrusted" => return (r, {p with authenticated := false})
  | "rules" => return (r, {p with rules := 0})
  | "queue" => return ({r with queue := if r.queue = .pm4 then .aql else .pm4}, p)
  | _ => throw "unknown receipt fixture"

private def scheduled (streams : Bool) (fault : String) : Parse Outcome := do
  let o ← outcome fault
  return if !streams && o == .streamError then .ready else o

private def rawEvent (c : Config) (streams : Bool) (s : Registry) : Args → Parse Event
  | ["stage", cell, slot, gen, evidence] => do
    let (r, p) ← install c slot gen evidence
    return .stage (← number cell) r p
  | ["release", cell, serial] => do return .release (← resident c s cell serial)
  | ["commit", slot, cell, serial, o] => do
    return .change (← number slot) (some (← resident c s cell serial)) (← scheduled streams o)
  | ["rollback", slot, o] => do return .change (← number slot) none (← scheduled streams o)
  | ["emergency", o] => do return .emergency (← scheduled streams o)
  | ["quiesce", o] => do
    let result ← outcome o
    if result = .streamError then throw "quiesce has no stream rebuild"
    return .quiesce result
  | _ => throw "unknown registry operation"

private def raw (c : Config) (es : List Args) (streams : Bool := true) : Parse String :=
  history ({} : Registry) es fun s e => do
    match e with
    | ["dispatch", slot, size, lds] =>
      let i ← number slot
      let r := read c s.active i
      let size ← number size
      let requested ← number lds
      let response := match rawLaunch c i r size requested with
        | some grid =>
          s!"packet {r.generation} {r.wg} {grid.groups * r.wg} {ldsBytes r requested}"
        | none => "denied"
      return (s, s!"{response} {describe c s}")
    | _ =>
      let (t, result) := step c s (← rawEvent c streams s e)
      return (t, s!"{status result} {describe c t}")

private def key (c : Config) (owner id seq : String) : Parse Managed.Token := do
  return ⟨c.session, ← number owner, ← number id, ← number seq⟩

private def managedEvent (c : Config) (s : Managed.State) (copy : Bool) : Args → Parse Managed.Event
  | ["stage", cell, slot, gen, evidence] => do
    let (r, p) ← install c slot gen evidence
    return .control (.stage (← number cell) r p)
  | ["release", cell, serial] => do return .control (.release (← resident c s.core cell serial))
  | ["promote", cell, serial, expected, o] => do
    let r ← resident c s.core cell serial
    let subject := {Managed.subject c s.core r with sequence := ← number expected}
    let reports := Factory.required.map fun g => Factory.Report.mk subject g .passed 10 true
    let permit : Factory.Permit := ⟨subject, 2, 10, true, reports⟩
    return .control (.promote r ⟨1, 1, true, []⟩ permit (← outcome o))
  | ["rollback", slot, o] => do return .control (.rollback (← number slot) (← outcome o))
  | ["emergency", o] => do return .emergency (← outcome o)
  | ["recover", idle, checkpoint] => do return .recover (← bit idle) (← bit checkpoint)
  | ["begin", owner] => do return .beginBatch (← number owner)
  | "enqueue" :: owner :: id :: seq :: slot :: args => do
    let k ← key c owner id seq
    let i ← number slot
    if copy then
      let room :: request := args | throw "missing copy arguments"
      return Managed.copyEvent c s k i 2 (← copyRequest request) (← bit room)
    let [n, lds, room] := args | throw "bad enqueue"
    return .enqueue k i (← number n) (← number lds) (← bit room)
  | ["close", owner, id, seq] => do return .close (← key c owner id seq)
  | ["finish", owner, id, seq, done] => do return .finish (← key c owner id seq) (← bit done)
  | _ => throw "unknown managed operation"

private def managed (c : Config) (es : List Args) (copy : Bool := false)
    (restricted : Bool := false) : Parse String :=
  history ({} : Managed.State) es fun s e => do
    let op ← managedEvent c s copy e
    let (t, result) := if restricted then Managed.withoutAuthority c s op else Managed.step c s op
    let response := match result with
      | .control r => status r
      | .opened k => s!"opened {k.id}"
      | .packet r invalidate =>
        let packet := s!"packet {r.generation} {flag invalidate}"
        match copy, op with
        | true, .enqueue _ _ n _ _ => s!"{packet} {(Launch.shape n r.mul r.shr r.wg).groups * r.wg}"
        | _, _ => packet
      | .success _ => "success"
      | .denied => "denied"
      | .lost => "lost"
      | .closed => "closed"
      | .waiting => "waiting"
      | .failed => "failed"
      | .recovered => "recovered"
    return (t, s!"{response} {describe c t.core}")

private def submission : Args → Parse Managed.Submission
  | [kind, slot, arg, count, lds] => do
    return (← number kind, ← number slot, ← number arg, ← number count, ← number lds)
  | _ => throw "bad submission"

private def attempt : Args → Parse (Managed.Submission × Bool)
  | ok :: args => do return (← submission args, ← bit ok)
  | _ => throw "missing submission result"

def replay : Replay
  | ["image-lds", arch, q, fixed, dynamic], [] => do
    let c ← fixtures arch q
    let r := {image c.target c.queue 0 1 with lds := ← number fixed, dynamic := ← number dynamic}
    let config := {c with catalog := fun i g => if i = 0 ∧ g = 1 then some r else none}
    return if admitImage config r ⟨1, 1, c.rules, true, true, true⟩ then "ok" else "denied"
  | ["raw", arch, q], es => do raw (← fixtures arch q) es
  | ["raw", arch, q, "no-rebind"], es => do raw (← fixtures arch q) es false
  | ["raw-copy", arch, q], es => do raw (← fixtures arch q true) es
  | ["restricted", arch, q], es => do managed (← fixtures arch q) es false true
  | ["batch", arch, q], es => do managed (← fixtures arch q) es
  | ["copy", arch, q], es => do managed (← fixtures arch q true) es true
  | ["scheduled-batch", required], rows => do
    let n ← number required
    if n > rows.length || rows.length > 4096 then throw "bad schedule"
    let plan ← (rows.take n).mapM submission
    let attempts ← (rows.drop n).mapM attempt
    return if Managed.scheduledBatch plan attempts then "success" else "failed"
  | "fixed-batch" :: required :: checks, [] => do
    let n ← number required
    if (n != 1 && n != 2) || checks.length > 4096 then throw "bad fixed batch"
    return if Managed.fixedBatch n 0 (← checks.mapM bit) then "success" else "failed"
  | "layout" :: args, [] => do
    let [a,b,c,d,e,f,g,h] ← args.mapM number | throw "bad layout fields"
    return if layout a b c d e f g h then "ok" else "denied"
  | _, _ => throw "unknown hot-swap trace"

end HotSwap.Replay
