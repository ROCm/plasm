-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Trace
import Plasm.Descriptor
import Plasm.Engines.Copy
import Plasm.Engines.Layout
import Plasm.Engines.Partitions
import Plasm.Ring
import Plasm.GpuVm
import Plasm.Boot
import Plasm.Serving.Pages
import Plasm.Serving.Batch
import Plasm.Serving.Offload
import Plasm.Serving.Lease
import Plasm.Factory.Decision

namespace Plasm.Replay

open Plasm.Trace

def verdict (yes : Bool) : String := if yes then "ok" else "refused"

private def pages (capacity : String) (events : List Args) (refs : Nat := 0) : Parse String := do
  let cap ← number capacity
  if cap > 256 then throw "page pool too large for replay"
  if refs ≥ 2^16 then throw "invalid page reference count"
  let initial := if refs = 0 then Pages.init cap else
    { free := [], refs := Pages.put (fun _ => 0) 0 refs : Pages.Pool }
  history initial events fun s e => do
    let event : Pages.Event ← match e with
      | ["alloc"] => pure .alloc
      | ["retain", i] => pure (.retain (← number i))
      | ["release", i] => pure (.release (← number i))
      | _ => throw "bad page operation"
    let (t, result) := Pages.step cap s event
    let status := match result with
      | .got i => s!"got {i}"
      | .empty => "empty"
      | .retained => "retained"
      | .dropped => "dropped"
      | .freed => "freed"
      | .refused => "refused"
    let counts := fields (t.free.length :: (List.range cap).map t.refs)
    return (t, s!"{status} {counts}")

private def vm (capacity : String) (events : List Args) (restricted : Bool := false) : Parse String := do
  let cap ← number capacity
  if cap = 0 then throw "no page-table root"
  history ({} : GpuVm.State) events fun s e => do
    match e with
    | ["map", va, pa, size, sys, x, w] =>
      let m : GpuVm.Mapping := ⟨← number va, ← number pa, ← number size, ← bit sys, ← bit x, ← bit w⟩
      let (t, ok) := if restricted then GpuVm.installPrivate cap s m else GpuVm.install cap s m
      return (t, s!"{verdict ok} {t.used}")
    | ["walk", va] =>
      match GpuVm.walk (← number va) s.pages with
      | none => return (s, "unmapped")
      | some t => return (s, fields [t.address, t.size, flag t.system, flag t.exec, flag t.writable])
    | _ => throw "bad VM operation"

private def ringTick (policy : Ring.Policy) (cap : Nat) (s : Ring.State) (e : Args) :
    Parse (Ring.State × Ring.Result) := do
  if e = ["quiesce"] then return Ring.quiesce s
  let event : Ring.Event ← match e with
    | ["send", n] => pure (.dispatch (← number n))
    | ["read", pos] => pure (.consumed (← number pos))
    | ["fence", n] => pure (.fence (← number n))
    | ["arrive", pos] => pure (.arrived (← number pos))
    | ["finish"] => pure .finish
    | _ => throw "bad queue operation"
  return Ring.step policy cap s event

private def ring (policy : Ring.Policy) (cap : Nat) (events : List Args)
    (initial : Ring.State := {}) : Parse String := do
  if cap = 0 || cap ≥ 2^64 then throw "invalid capacity"
  history initial events fun s e => do
    let (t, result) ← ringTick policy cap s e
    let status := match result with
      | .ok => "ok"
      | .refused => "refused"
      | .waiting => "waiting"
      | .failed => "failed"
      | .success => "success"
    return (t, s!"{status} {t.written} {t.read} {t.marker} {t.completed} {flag t.lost}")

private def bootResult (result : Boot.Result) : String :=
  match result with
  | .service => "service"
  | .retry => "retry"
  | .ok => "ok"
  | .denied => "denied"
  | .submit => "submit"

private def boot (events : List Args) : Parse String :=
  history Boot.State.services events fun s e => do
    let event : Boot.Event ← match e with
      | ["service"] => pure .callService
      | ["exit", current] => pure (.exitServices (← bit current))
      | ["edit"] => pure .edit
      | ["ack", n] => pure (.ack (← number n))
      | ["dispatch"] => pure .dispatch
      | ["timeout"] => pure .timeout
      | _ => throw "bad boot operation"
    let (t, result) := Boot.step s event
    return (t, bootResult result)

private def handoff (events : List Args) : Parse String :=
  history (4, false, Boot.State.services) events fun s e => do
    let event : Bool × Nat ← match e with
      | ["map", status] => pure (false, ← number status)
      | ["exit", status] => pure (true, ← number status)
      | _ => throw "bad firmware return"
    if event.2 ≥ 2^64 then throw "oversized EFI status"
    let (t, result) := Boot.handoff s event
    return (t, bootResult result)

private def restore (generation : Nat) (events : List Args) : Parse String := do
  if generation > 32767 then throw "invalid restore generation"
  history ({generation} : Offload.State) events fun s e => do
    match e with
    | ["renew", held, copies] =>
      let some [t] := Offload.renew (← number held) (← number copies) [s]
        | return (s, "refused")
      return (t, "renewed")
    | _ =>
      let event : Offload.Event ← match e with
        | ["start", n, stop] => pure (.start (← number n) (← bit stop))
        | ["cancel", id] => pure (.cancel (← number id))
        | ["complete", id] => pure (.complete (← number id))
        | ["finish", id] => pure (.finish (← number id))
        | _ => throw "bad restore operation"
      let (t, result) := Offload.step s event
      let status := match result with
        | .callerOwns => "caller"
        | .admitted => "admitted"
        | .marked => "marked"
        | .landed => "landed"
        | .discard => "discard"
        | .publish => "publish"
        | .denied => "denied"
      return (t, s!"{status} {t.generation} {flag t.busy} {t.pending} {flag t.cancelled}")

/-- One page in a restore plan. Observe both reference ownership and slot
    state after every event, including failed allocation under pressure. -/
private def lease (events : List Args) : Parse String := do
  history ({pool := Pages.init 1} : Lease.State) events fun s e => do
    let event : Lease.Event ← match e with
      | ["alloc"] => pure (.client .alloc)
      | ["retain"] => pure (.client (.retain 0))
      | ["release"] => pure (.client (.release 0))
      | ["start", n, stop] => pure (.restore (.start (← number n) (← bit stop)))
      | ["cancel", id] => pure (.restore (.cancel (← number id)))
      | ["complete", id] => pure (.restore (.complete (← number id)))
      | ["finish", id] => pure (.restore (.finish (← number id)))
      | _ => throw "bad lease operation"
    let (t, _) := Lease.step 1 0 s event
    return (t, fields [t.pool.free.length, t.pool.refs 0, t.slot.generation,
      flag t.slot.busy, t.slot.pending, flag t.slot.cancelled])

private def scope (args : Args) : Parse Factory.Subject := do
  let [a,b,c,d,e,f,g,h,i] ← args.mapM number | throw "expected nine subject fields"
  return ⟨a,b,c,d,e,f,g,h,i⟩

private def report : Args → Parse Factory.Report
  | gate :: status :: expiry :: auth :: args => do
    let g : Factory.Gate ← match gate with
      | "admission" => pure .admission
      | "trial" => pure .trial
      | "parity" => pure .parity
      | "timing" => pure .timing
      | _ => throw "unknown gate"
    let result : Factory.Status ← match status with
      | "pass" => pure .passed
      | "fail" => pure .refused
      | "timeout" => pure .timeout
      | "skip" => pure .skipped
      | _ => throw "unknown gate status"
    return ⟨← scope args, g, result, ← number expiry, ← bit auth⟩
  | _ => throw "bad gate report"

private def decision (now author qualified revoked : String) (args : Args) (events : List Args) :
    Parse String := do
  let s ← scope args
  let a : Factory.Authority :=
    ⟨← number now, ← number author, ← bit qualified, if ← bit revoked then [s] else []⟩
  let ("permit" :: reviewer :: expiry :: auth :: subject) :: reports := events | throw "missing permit"
  let p : Factory.Permit :=
    ⟨← scope subject, ← number reviewer, ← number expiry, ← bit auth, ← reports.mapM report⟩
  return match Factory.check a s p with
    | .allow => "allow"
    | .unqualified => "unqualified"
    | .authority => "authority"
    | .scope => "scope"
    | .revoked => "revoked"
    | .expired => "expired"
    | .missing => "missing"
    | .extra => "extra"
    | .order => "order"
    | .untrusted => "untrusted"
    | .failed => "failed"

private def registers (t : Target) (args : Args) : Parse String := do
  let [r1,r2,r3,v,s,a,dv,ds,da] ← args.mapM number | throw "expected register fields"
  if !Descriptor.registersFit t r1 r2 r3 ⟨v,s,a⟩ ⟨dv,ds,da⟩ then return "refused"
  return fields [Descriptor.vectors t r1, Descriptor.scalars t r1]

private def counts (t : Target) (word v s : String) : Parse String := do
  let some out := Descriptor.encodeCounts t (← number word) (← number v) (← number s)
    | return "refused"
  return toString out

private def restoreTable (slots : Args) : Parse (List Offload.State) :=
  slots.mapM fun encoded => do
    let n ← number encoded
    if n ≥ 65536 then throw "invalid restore slot"
    return { generation := n / 2, busy := n % 2 == 1 }

private def query : Args → Parse String
  | ["targets"] => pure (String.intercalate " " (targets.map Target.name))
  | ["target", arch] => do
    let t ← target arch
    let mask := flag (t.queues.contains .pm4) + 2 * flag (t.queues.contains .aql)
    return fields [t.wave, mask, t.vgprMax, t.sgprMax, t.vgprBlock, t.sgprBlock, t.rsrc3Mask,
      t.ldsUnit, t.ldsMax, t.wgMax]
  | ["direct-lds", arch, word, fixed, requested] => do
    let some out := Launch.directLds (← target arch) (← number word) (← number fixed) (← number requested)
      | return "refused"
    return toString out
  | ["lds", arch, q, word, bytes] => do
    let some out := Descriptor.launchWord (← target arch) (← queue q) (← number word) (← number bytes)
      | return "refused"
    return toString out
  | ["resources", arch] => do
    let t ← target arch
    return fields [t.rsrc3.ctorIdx, t.engineVgprMax]
  | "registers" :: arch :: args => do registers (← target arch) args
  | "engine-registers" :: arch :: args => do registers (← target arch).forEngine args
  | ["counts", arch, word, v, s] => do counts (← target arch) word v s
  | ["engine-counts", arch, word, v, s] => do counts (← target arch).forEngine word v s
  | ["grid", arch, q, n, mul, shr, wg] => do
    let block ← number wg
    let some g := Launch.check (← target arch) (← queue q) (← number n) (← number mul) (← number shr) block
      | return "refused"
    return fields [g.threads, g.groups, g.groups * block]
  | ["pm4-start", cap, floor, written, budget, keep] => do
    let some pos := Ring.pm4Start (← number cap) (← number floor) (← number written)
        (← number budget) (← number keep) | return "refused"
    return toString pos
  | "pin-path" :: counts => do
    let values ← counts.mapM number
    if values.any (fun n => n ≥ 2^32) then throw "invalid pin count"
    let (out, ok) := Pages.pinPath values
    return fields (flag ok :: out)
  | ["retain-pair", full, window] => do
    let f ← number full
    let w ← number window
    if f ≥ 65536 || w ≥ 65536 then throw "invalid page reference count"
    let pool := fun n => if n = 0 then Pages.init 1 else
      {free := [], refs := Pages.put (fun _ => 0) 0 n : Pages.Pool}
    let (a, b, ok) := Pages.acquirePair 1 1 0 0 (pool f) (pool w)
    return fields [flag ok, a.refs 0, b.refs 0]
  | "renew" :: held :: copies :: slots => do
    let table ← restoreTable slots
    let some out := Offload.renew (← number held) (← number copies) table | return "refused"
    return fields (out.map Offload.State.generation)
  | ["restore-handle", epoch, slot, gen] => do
    let some id := Offload.restoreHandle (← number epoch) (← number slot) (← number gen)
      | return "refused"
    return toString id
  | ["issue-epoch", cursor] => do
    let some (epoch, next) := Offload.issueEpoch (← number cursor) | return "refused"
    return fields [epoch, next]
  | "renew-at" :: cursor :: epoch :: held :: copies :: slots => do
    let table ← restoreTable slots
    let some (after, next, out) := Offload.renewAt (← number cursor) (← number epoch)
        (← number held) (← number copies) table | return "refused"
    return fields (after :: next :: out.map Offload.State.generation)
  | "renew-handles" :: epoch :: held :: copies :: slots => do
    let table ← restoreTable slots
    let some (after, out) := Offload.renewHandles (← number epoch) (← number held) (← number copies) table
      | return "refused"
    return fields (after :: out.map Offload.State.generation)
  | ["restore-id", slot, gen] => do
    let some id := Offload.restoreId (← number slot) (← number gen) | return "refused"
    return toString id
  | ["pm4-grid", arch, threads, wg] => do
    let some groups := Launch.directPm4 (← target arch) (← number threads) (← number wg)
      | return "refused"
    return toString groups
  | ["aql-packet", arch, word, n, mul, shr, wg, fixed, requested] => do
    let some p := Launch.aqlPacket (← target arch) (← number word) (← number n) (← number mul)
        (← number shr) (← number wg) (← number fixed) (← number requested)
      | return "refused"
    return fields [p.blockX, p.gridX, p.groupBytes]
  | "copy" :: args => do
    let r ← copyRequest args
    if !Copy.accepts r then return "refused"
    return fields [(Copy.grid r.words).threads, (Copy.grid r.words).groups, 4 * r.words]
  | "direct-copy" :: arch :: args => do
    let r ← copyRequest args
    let some groups := Copy.direct (← target arch) r | return "refused"
    return fields [r.words / 4, groups, 4 * r.words]
  | "copy-args" :: args => do
    let r ← copyRequest args
    if !Copy.accepts r then return "refused"
    return toString (Copy.arguments r)
  | ["admit-slot", base, size, rows, stride, bytes, sent, allocated, arg,
      k, g, b, f, kernel, groups, block, barrier] => do
    let m : Layout.Matrix := ⟨⟨← number base, ← number size⟩, ← number rows, ← number stride, ← number bytes⟩
    return verdict (Layout.admit m (← number sent) (← number allocated) (← number arg)
      (← number k, ← number g, ← number b, ← number f)
      (← number kernel, ← number groups, ← number block, ← number barrier))
  | ["matrix", base, size, rows, stride, bytes] => do
    return verdict (Layout.valid ⟨⟨← number base, ← number size⟩, ← number rows, ← number stride, ← number bytes⟩)
  | ["partition", count, ranks, index] => do
    let n ← number count
    let k ← number ranks
    let i ← number index
    if k = 0 || i ≥ n then return "refused"
    return toString (i / ceilDiv n k)
  | ["trim-span", first, before, now, prompt, keep, window] => do
    let span := Batch.trimSpan (← bit first) (← number before) (← number now)
      (← number prompt) (← number keep) (← number window)
    return fields [span.1, span.2]
  | ["reuse-cursor", fast, tail, low, current] => do
    return verdict (Batch.reuseCursor (← bit fast) (← number tail) (← number low) (← number current))
  | ["draft-output", accepted, budget, stop, ready] => do
    let out := Batch.draftOutput (← number accepted) (← number budget) (← number stop) (← bit ready)
    return fields [out.1, if out.2 then 1 else 0]
  | ["checkpoint", capacity, pos, slot, a, b, c] => do
    let choice := Batch.checkpoint (← number capacity) (← number pos) (← number slot)
      (← bit a) (← bit b) (← bit c)
    let some (next, keep) := choice | return "refused"
    return fields [next, keep]
  | ["commit", old, proposed, accepted] => do
    let some out := Batch.commit (← number old) (← number proposed) (← number accepted) | return "refused"
    return fields [out.length, out.pages]
  | ["faster", candidate, incumbent] => do
    return verdict (Factory.faster (← number candidate) (← number incumbent))
  | ["aql-split", words, head] => do
    let some (first, rest) := Ring.aqlSplit (← number words) (← number head) | return "refused"
    return fields [first, rest]
  | ["aql-grant", capacity, margin, written, read, words] => do
    return verdict (Ring.aqlGrant (← number capacity) (← number margin) (← number written)
      (← number read) (← number words))
  | ["engine-fence", cap, floor, written, size, keep, seq] => do
    let result := Ring.engineFence (← number cap) (← number floor) (← number written)
      (← number size) (← number keep) (← number seq)
    match result with
    | none => return "refused"
    | some (pos, serial) => return fields [pos, serial]
  | "mirror-wait" :: stepId :: budget :: drained :: samples => do
    let reads ← samples.mapM fun field => do
      if field = "stop" then return none
      let n ← number field
      if n ≥ 2^32 then throw "invalid acknowledgment"
      return some n
    let result := Ring.mirrorWait (← number stepId) (← bit drained) (← number budget) reads
    return fields [result.1, result.2]
  | ["wait-window", budget, first, second, s, ns, t, nt] => do
    let limit ← number budget
    let (start, frac, now, subsec) := (← number s, ← number ns, ← number t, ← number nt)
    if [limit, start, frac, now, subsec].any (fun v => v ≥ 2^64) then throw "invalid clock field"
    return verdict (Ring.windowOpen limit (← bit first) (← bit second) start frac now subsec)
  | ["wait-open", first, second, s, ns, t, nt] => do
    let (start, frac, now, subsec) := (← number s, ← number ns, ← number t, ← number nt)
    if [start, frac, now, subsec].any (fun v => v ≥ 2^64) then throw "invalid clock field"
    return verdict (Ring.waitOpen (← bit first) (← bit second) start frac now subsec)
  | ["aql-room", capacity, headroom, written, read] => do
    let s : Ring.State := {written := ← number written, read := ← number read}
    return verdict (Ring.place (.aql (← number headroom)) (← number capacity) s 1 false).isSome
  | _ => throw "unknown query or wrong arity"

private def pinNode : Args → Parse (Nat × Bool × Nat)
  | [parent, live, pins] => do
    let p ← number parent
    let n ← number pins
    if p ≥ 2^32 || n ≥ 2^32 then throw "invalid node field"
    return (p, ← bit live, n)
  | _ => throw "bad pin node"

private def pinTree (leaf : String) (es : List Args) : Parse String := do
  let i ← number leaf
  if i ≥ 2^32 || es.length > 256 then throw "invalid pin tree"
  let nodes ← es.mapM pinNode
  let get := fun j => nodes[j]?.getD (0, false, 0)
  let t : Pages.PinTree :=
    ⟨nodes.length, fun j => (get j).2.1, fun j => (get j).1, fun j => (get j).2.2⟩
  let (counts, ok) := Pages.pinTree t i
  return fields (flag ok :: (List.range t.size).map counts)

def replay : Replay
  | ["pin-tree", leaf], es => pinTree leaf es
  | ["prefix", window], ["query" :: q, "cached" :: k, "resident" :: ps] => do
    return verdict (Batch.hit (← q.mapM number) (← k.mapM number) (← ps.mapM number) (← number window))
  | ["pages", cap], es => pages cap es
  | ["pages", "1", refs], es => do pages "1" es (← number refs)
  | ["vm", cap], es => vm cap es
  | ["private-vm", cap], es => vm cap es true
  | ["lost-pm4", cap, endPos], es => do
    let pos ← number endPos
    if pos ≥ 2^64 then throw "invalid completed cursor"
    ring (.pm4 0 32) (← number cap) es
      { written := pos, read := pos, marker := pos, completed := pos, lost := true }
  | ["pm4", cap, chunk, reserve], es => do ring (.pm4 (← number chunk) (← number reserve)) (← number cap) es
  | ["aql", cap], es => do ring (.aql 64) (← number cap) es
  | ["aql", cap, headroom], es => do ring (.aql (← number headroom)) (← number cap) es
  | "drains" :: previous :: counts, es => do
    if counts.isEmpty then throw "missing drain plan"
    let observed ← es.mapM fun event => do
      let [n, serial] := event | throw "expected dispatch count and acknowledged fence"
      return (← number n, ← number serial)
    return verdict (Ring.drains (← number previous) (← counts.mapM number) observed)
  | ["boot"], es => boot es
  | ["handoff"], es => handoff es
  | ["lease"], es => lease es
  | ["restore"], es => restore 0 es
  | ["restore", generation], es => do restore (← number generation) es
  | "decision" :: now :: author :: qualified :: revoked :: args, es => decision now author qualified revoked args es
  | args, [] => query args
  | _, _ => throw "unknown history or unexpected events"

end Plasm.Replay
