-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm
import HotSwap

-- Type-check each public obligation independently of its proof body. Keep
-- these signatures under review together with the definitions they reference.

namespace Plasm.Boot

theorem valid_history_signature (es : List Event) : Valid (run step .services es) :=
  @valid_history es

theorem no_return_signature (v a : Nat) (es : List Event) :
    run step (.kernel v a) es ≠ .services :=
  @no_return v a es

theorem no_services_signature {s : State} (h : s ≠ .services) (e : Event) :
    (step s e).2 ≠ .service :=
  @no_services s h e

theorem acknowledged_signature {s : State} (ok : (step s .dispatch).2 = .submit) :
    ∃ v, v ≠ 0 ∧ s = .kernel v v :=
  @acknowledged s ok

theorem edit_blocks_signature {v a : Nat} (h : a ≤ v) :
    (step (step (.kernel v a) .edit).1 .dispatch).2 = .denied :=
  @edit_blocks v a h

theorem handoff_bound_signature (s : Nat × Bool × State) (es : List (Bool × Nat)) :
    callsLeft (run handoff s es) ≤ callsLeft s - es.length :=
  @handoff_bound s es

theorem handoff_exit_signature (n status : Nat) :
    (handoff (n, true, .services) (true, status) =
      ((0, false, .kernel 0 0), .ok) ↔ 0 < n ∧ status < 2^63) ∧
    (handoff (n, true, .services) (true, status) =
      ((n - 1, false, .services), .retry) ↔ 1 < n ∧ 2^63 ≤ status ∧ status < 2^64) ∧
    (n = 1 → 2^63 ≤ status → handoff (n, true, .services) (true, status) =
      ((0, false, .halted), .denied)) :=
  @handoff_exit n status

theorem handoff_map_signature (n status : Nat) :
    (handoff (n, false, .services) (false, status) =
      ((n, true, .services), .service) ↔ 0 < n ∧ status < 2^63) ∧
    (0 < n → 2^63 ≤ status → handoff (n, false, .services) (false, status) =
      ((0, false, .halted), .denied)) :=
  @handoff_map n status

theorem handoff_limit_signature (es : List (Bool × Nat)) (h : 8 ≤ es.length) (e : Bool × Nat) :
    (handoff (run handoff (4, false, .services) es) e).2 = .denied :=
  @handoff_limit es h e

end Plasm.Boot

namespace Plasm.Descriptor

theorem counts_roundtrip_signature {w v s : Nat} (hw : w < 2^32) (hv : v < 64) (hs : s < 16) :
    setCounts w v s % 64 = v ∧ setCounts w v s / 64 % 16 = s ∧
    setCounts w v s / 1024 = w / 1024 ∧ setCounts w v s < 2^32 :=
  @counts_roundtrip w v s hw hv hs

theorem allocation_rounds_up_signature {count block : Nat} (hc : 0 < count) (hb : 0 < block) :
    count ≤ (blockField count block + 1) * block ∧
    (blockField count block + 1) * block < count + block :=
  @allocation_rounds_up count block hc hb

theorem lds_roundtrip_signature {w u : Nat} (hw : w < 2^32) (hu : u < 512) :
    ldsField (setLds w u) = u ∧ setLds w u % 32768 = w % 32768 ∧
    setLds w u / 16777216 = w / 16777216 ∧ setLds w u < 2^32 :=
  @lds_roundtrip w u hw hu

theorem pm4_covers_signature {t : Target} {w bytes out : Nat} (h : launchWord t .pm4 w bytes = some out) :
    bytes ≤ ldsField out * t.ldsUnit ∧ ldsField out * t.ldsUnit < bytes + t.ldsUnit ∧
    out % 32768 = w % 32768 ∧ out / 16777216 = w / 16777216 ∧ out < 2^32 :=
  @pm4_covers t w bytes out h

theorem aql_unchanged_signature {t : Target} {w bytes out : Nat} (h : launchWord t .aql w bytes = some out) :
    out = w ∧ ldsField out = 0 ∧ bytes ≤ t.ldsMax ∧ bytes < 2^32 :=
  @aql_unchanged t w bytes out h

theorem encoded_allocation_signature {t : Target} {w v s out : Nat} (ok : encodeCounts t w v s = some out) :
    out < 2^32 ∧ out / 1024 = w / 1024 ∧
    v ≤ vectors t out ∧ vectors t out < v + t.vgprBlock ∧ vectors t out ≤ t.vgprMax ∧
    s ≤ t.sgprMax ∧ s + reserve t ≤ scalars t out ∧
    (if t.sgprBlock = 0 then out / 64 % 16 = 0 else scalars t out < s + reserve t + t.sgprBlock) :=
  @encoded_allocation t w v s out ok

theorem register_bounds_signature {t : Target} {r1 r2 r3 : Nat} {u d : Registers}
    (h : registersFit t r1 r2 r3 u d = true) :
    u.within d ∧ u.v + u.a ≤ vectors t r1 ∧ vectors t r1 ≤ t.vgprMax ∧
    u.s ≤ t.sgprMax ∧ u.s + reserve t ≤ scalars t r1 ∧ 2 ≤ d.s ∧ r2 / 2 % 32 = 2 :=
  @register_bounds t r1 r2 r3 u d h

theorem accumulators_disjoint_signature {t : Target} {r1 r2 r3 : Nat} {u d : Registers}
    (h : registersFit t r1 r2 r3 u d = true) (kind : t.rsrc3 = .accum) :
    u.v ≤ accumOffset r3 ∧ accumOffset r3 + u.a ≤ vectors t r1 :=
  @accumulators_disjoint t r1 r2 r3 u d h kind

theorem no_accumulators_signature {t : Target} {r1 r2 r3 : Nat} {u d : Registers}
    (h : registersFit t r1 r2 r3 u d = true) (kind : t.rsrc3 ≠ .accum) :
    d.a = 0 ∧ u.a = 0 :=
  @no_accumulators t r1 r2 r3 u d h kind

end Plasm.Descriptor

namespace Plasm.Copy

theorem aligned_signature {r : Request} (ok : accepts r = true) :
    r.dst.base % 16 = 0 ∧ r.src.base % 16 = 0 :=
  @aligned r ok

theorem direct_coverage_signature {t : Target} {r : Request} {groups : Nat}
    (ok : direct t r = some groups) :
    accepts r = true ∧ r.words % 1024 = 0 ∧ groups = r.words / 1024 ∧
    groups = (grid r.words).groups ∧ groups * 1024 = r.argWords :=
  @direct_coverage t r groups ok

theorem argument_layout_signature {r : Request} (h : accepts r = true) :
    arguments r % 2^64 = r.dst.base ∧ arguments r / 2^64 % 2^64 = r.src.base ∧
    arguments r / 2^128 % 2^32 = r.words ∧ arguments r < 2^160 :=
  @argument_layout r h

theorem geometry_signature {r : Request} (h : accepts r = true) :
    let g := grid r.words
    g.threads = r.argWords / 4 ∧ g.threads ≤ g.groups * 256 ∧
    g.groups * 256 < g.threads + 256 ∧ g.groups * 256 < 2^32 :=
  @geometry r h

theorem exact_cover_signature {r : Request} (h : accepts r = true) (byte : Nat) (hb : byte < 4 * r.words) :
    byte / 16 < (grid r.words).groups * 256 ∧ writes r.words (byte / 16) byte ∧
    ∀ i, writes r.words i byte → i = byte / 16 :=
  @exact_cover r h byte hb

theorem access_safe_signature {r : Request} (h : accepts r = true) {i byte : Nat}
    (hi : writes r.words i byte) :
    byte < 4 * r.words ∧ byte < 2^32 ∧
    r.src.base + byte < 2^64 ∧ r.dst.base + byte < 2^64 ∧
    ∀ j, j < 4 * r.words → r.src.base + byte ≠ r.dst.base + j :=
  @access_safe r h i byte hi

theorem checkpoint_signature :
    (grid (9 * 8192)).threads = 18432 ∧ (grid (9 * 8192)).groups = (9 * 8192) / 1024 ∧
    (grid (9 * 8192)).groups = 72 ∧ 16 * (grid (9 * 8192)).threads = 294912 :=
  @checkpoint

end Plasm.Copy

namespace Plasm.Layout

theorem in_bounds_signature {m : Matrix} (h : valid m = true) {i b : Nat}
    (row : i < m.rows) (col : b < m.bytes) :
    i * m.stride + b < m.storage.size ∧ m.storage.base + (i * m.stride + b) < 2^64 :=
  @in_bounds m h i b row col

theorem separate_signature {m : Matrix} (h : valid m = true) {i j b : Nat} (rows : i < j)
    (col : b < m.bytes) : i * m.stride + b < j * m.stride :=
  @separate m h i j b rows col

theorem admitted_slot_signature {m : Matrix} {sent allocated arg : Nat}
    {expected actual : Nat × Nat × Nat × Nat}
    (ok : admit m sent allocated arg expected actual = true) :
    sent < m.rows ∧ allocated = sent + 1 ∧ actual = expected ∧
    arg = m.storage.base + sent * m.stride ∧
    (∀ b, b < m.bytes → arg + b < m.storage.base + m.storage.size ∧ arg + b < 2^64) ∧
    (∀ i b, i < sent → b < m.bytes → m.storage.base + i * m.stride + b < arg) :=
  @admitted_slot m sent allocated arg expected actual ok

end Plasm.Layout

namespace Plasm.Partitions

theorem partition_signature {n ranks i : Nat} (hr : 0 < ranks) (hi : i < n) :
    owns n ranks (i / ceilDiv n ranks) i ∧
    ∀ rank, owns n ranks rank i → rank = i / ceilDiv n ranks :=
  @partition n ranks i hr hi

end Plasm.Partitions

namespace Plasm.Factory

theorem ordered_signature {now : Nat} {s : Subject} {gs : List Gate} {rs : List Report}
    (ok : inspect now s gs rs = .allow) :
    rs.map Report.gate = gs ∧ ∀ r ∈ rs, r.subject = s ∧ r.authenticated = true ∧
    now < r.expires ∧ r.status = .passed :=
  @ordered now s gs rs ok

theorem authorization_signature {a : Authority} {s : Subject} {p : Permit}
    (ok : check a s p = .allow) :
    a.qualified = true ∧ p.authenticated = true ∧ p.reviewer ≠ a.author ∧ p.subject = s ∧
    s ∉ a.revoked ∧ a.now < p.expires ∧
    p.reports.map Report.gate = [.admission, .trial, .parity, .timing] ∧
    ∀ r ∈ p.reports, r.subject = s ∧ r.authenticated = true ∧
      a.now < r.expires ∧ r.status = .passed :=
  @authorization a s p ok

theorem cannot_replay_signature {a a' : Authority} {s s' : Subject} {p : Permit}
    (ok : check a s p = .allow) (changed : s'.sequence ≠ s.sequence) : check a' s' p ≠ .allow :=
  @cannot_replay a a' s s' p ok changed

theorem improvement_signature {candidate incumbent : Nat} (h : faster candidate incumbent = true) :
    candidate < incumbent ∧ 2 * incumbent ≤ 100 * (incumbent - candidate) :=
  @improvement candidate incumbent h

end Plasm.Factory

namespace Plasm.GpuVm

theorem valid_step_signature (cap : Nat) (s : State) (m : Mapping) (h : Valid cap s) :
    Valid cap (install cap s m).1 :=
  @valid_step cap s m h

theorem valid_history_signature {cap : Nat} (hc : 0 < cap) (ms : List Mapping) :
    Valid cap (run (install cap) {} ms) :=
  @valid_history cap hc ms

theorem refuse_atomic_signature (cap : Nat) (s : State) (m : Mapping)
    (refused : (install cap s m).2 = false) : (install cap s m).1 = s :=
  @refuse_atomic cap s m refused

theorem capacity_signature (cap : Nat) (s : State) (m : Mapping) (full : cap < s.used + charge s.pages m) :
    install cap s m = (s, false) :=
  @capacity cap s m full

theorem translate_signature {cap : Nat} {s : State} {m : Mapping} (ok : (install cap s m).2 = true)
    {i : Nat} (hi : i < m.size) :
    walk (m.va + i) (install cap s m).1.pages =
      some ⟨m.pa + i, m.size, m.system, m.exec, m.writable⟩ ∧ m.pa + i < 2^48 :=
  @translate cap s m ok i hi

theorem preserve_other_signature {cap : Nat} {s : State} {m : Mapping} {va : Nat} (outside : covers m va = false) :
    walk va (install cap s m).1.pages = walk va s.pages :=
  @preserve_other cap s m va outside

theorem private_step_signature (cap : Nat) (s : State) (m : Mapping) (h : Separated s) :
    Separated (installPrivate cap s m).1 :=
  @private_step cap s m h

theorem origin_signature {va : Nat} {t : Translation} {ms : List Mapping} (hit : walk va ms = some t) :
    ∃ m ∈ ms, t.exec = m.exec ∧ t.writable = m.writable ∧
      m.pa ≤ t.address ∧ t.address < m.pa + m.size :=
  @origin va t ms hit

theorem no_writable_code_alias_signature (cap : Nat) (ms : List Mapping) (a b : Nat) (x w : Translation)
    (fetch : walk a (run (installPrivate cap) {} ms).pages = some x)
    (store : walk b (run (installPrivate cap) {} ms).pages = some w)
    (exec : x.exec = true) (write : w.writable = true) : x.address ≠ w.address :=
  @no_writable_code_alias cap ms a b x w fetch store exec write

end Plasm.GpuVm

namespace Plasm

theorem target_bounds_signature :
    (targets.map Target.name).Nodup ∧ targets.length = 8 ∧
    (targets.flatMap Target.queues).length = 9 ∧
    ∀ t ∈ targets, t.queues ≠ [] ∧ t.queues.Nodup ∧
      (t.wave = 32 ∨ t.wave = 64) ∧ t.wgMax = 1024 ∧
      0 < t.ldsUnit ∧ t.ldsUnit % 256 = 0 ∧ t.ldsUnit / 256 < 256 ∧
      t.ldsMax % t.ldsUnit = 0 ∧ t.ldsMax / t.ldsUnit < 512 ∧
      0 < t.vgprBlock ∧ t.vgprMax ≤ t.engineVgprMax ∧
      t.engineVgprMax % t.vgprBlock = 0 ∧ t.engineVgprMax / t.vgprBlock ≤ 64 :=
  target_bounds

theorem preserves_signature {S E R : Type} {step : S → E → S × R} {P : S → Prop}
    (next : ∀ s e, P s → P (step s e).1) (s : S) (init : P s) (es : List E) :
    P (run step s es) :=
  @preserves S E R step P next s init es

end Plasm

namespace Plasm.Launch

theorem direct_lds_signature {t : Target} {word fixed requested out : Nat} :
    directLds t word fixed requested = some out ↔
    (t.name = "gfx1250" → fixed = 0 ∧ requested = 0) ∧
    Descriptor.launchWord t .pm4 word (max fixed requested) = some out :=
  @direct_lds t word fixed requested out

theorem direct_exact_signature {t : Target} {threads wg groups : Nat}
    (ok : directPm4 t threads wg = some groups) :
    .pm4 ∈ t.queues ∧ 0 < wg ∧ wg ≤ t.wgMax ∧ wg % t.wave = 0 ∧
    0 < groups ∧ groups * wg = threads ∧ threads < 2^32 :=
  @direct_exact t threads wg groups ok

theorem rounded_signature {n mul shr wg : Nat} (hn : 0 < n) (hm : 0 < mul) (hw : 0 < wg) :
    let g := shape n mul shr wg
    0 < g.threads ∧ n * mul ≤ g.threads * 2^shr ∧ g.threads * 2^shr < n * mul + 2^shr ∧
    g.threads ≤ g.groups * wg ∧ g.groups * wg < g.threads + wg :=
  @rounded n mul shr wg hn hm hw

theorem checked_signature {t : Target} {q : Queue} {n mul shr wg : Nat} {g : Grid}
    (h : check t q n mul shr wg = some g) :
    q ∈ t.queues ∧ 0 < wg ∧ wg ≤ t.wgMax ∧ wg % t.wave = 0 ∧
    n * mul + 2^shr - 1 < 2^64 ∧ g.threads + wg - 1 < 2^64 ∧
    0 < g.threads ∧ g.threads ≤ g.groups * wg ∧ g.groups * wg < 2^32 ∧
    g.groups * wg < g.threads + wg :=
  @checked t q n mul shr wg g h

theorem unique_lane_signature {wg i : Nat} (hw : 0 < wg) (g : Grid)
    (cover : g.threads ≤ g.groups * wg) (hi : i < g.threads) :
    i / wg < g.groups ∧ i % wg < wg ∧ i / wg * wg + i % wg = i ∧
    ∀ group lane, lane < wg → group * wg + lane = i → group = i / wg ∧ lane = i % wg :=
  @unique_lane wg i hw g cover hi

theorem aql_fields_signature {t : Target} {r2 n mul shr wg fixed requested : Nat} {p : AqlPacket}
    (ok : aqlPacket t r2 n mul shr wg fixed requested = some p) :
    .aql ∈ t.queues ∧ Descriptor.ldsField r2 = 0 ∧
    p.blockX = wg ∧ 0 < p.blockX ∧ p.blockX < 2^16 ∧
    p.groupBytes = max fixed requested ∧ p.groupBytes ≤ t.ldsMax ∧ p.groupBytes < 2^32 ∧
    ∃ g, check t .aql n mul shr wg = some g ∧ p.gridX = g.groups * wg ∧
      g.threads ≤ p.gridX ∧ p.gridX < g.threads + wg ∧ p.gridX < 2^32 :=
  @aql_fields t r2 n mul shr wg fixed requested p ok

end Plasm.Launch

namespace Plasm.Ring

theorem aql_split_signature {words head first rest : Nat} :
    aqlSplit words head = some (first, rest) ↔
    words < 2^32 ∧ head < 2^32 ∧ first = min (min head 4096) (words / 16) ∧
    words = (first + rest) * 16 :=
  @aql_split words head first rest

theorem aql_grant_signature {cap margin written read words head first rest : Nat}
    (shape : aqlSplit words head = some (first, rest))
    (grant : aqlGrant cap margin written read words = true)
    {i : Nat} (slot : i < first + rest) :
    first + rest ≤ cap - margin ∧ read ≤ written ∧ written + i + margin < 2^64 ∧
    place (.aql margin) cap { written := written + i, read := read } 1 false =
      some ⟨written + i, written + i + 1⟩ :=
  @aql_grant cap margin written read words head first rest shape grant i slot

theorem aql_grants_signature {n cap margin : Nat} {written read words done : Fin n → Nat}
    (grants : ∀ g, aqlGrant cap margin (written g) (read g) (words g) = true)
    {g : Fin n} (slot : done g < words g / 16) :
    place (.aql margin) cap { written := written g + done g, read := read g } 1 false =
      some ⟨written g + done g, written g + done g + 1⟩ :=
  @aql_grants n cap margin written read words done grants g slot

theorem aql_room_signature {cap headroom : Nat} {s : State} (fence : Bool)
    (capacity : 0 < cap) (margin : 0 < headroom) (order : s.read ≤ s.written)
    (limit : s.written + headroom < 2^64) :
    place (.aql headroom) cap s 1 fence = some ⟨s.written, s.written + 1⟩ ↔
    s.written - s.read < cap - headroom :=
  @aql_room cap headroom s fence capacity margin order limit

theorem room_signature {c f w n b k : Nat} {p : Placement} (h : take c f w n b k = some p) :
    f ≤ w ∧ w ≤ p.start ∧ 0 < n ∧ p.next = p.start + n ∧
    p.next + k < f + c ∧ p.next + k < 2^64 ∧ p.start % c + n ≤ c :=
  @room c f w n b k p h

theorem no_overwrite_signature {c f w n b k : Nat} {p : Placement} (h : take c f w n b k = some p)
    {old new : Nat} (unread : f ≤ old ∧ old < w) (writing : w ≤ new ∧ new < p.next) :
    old % c ≠ new % c :=
  @no_overwrite c f w n b k p h old new unread writing

theorem placed_signature {policy : Policy} {cap n : Nat} {s : State} {fence : Bool} {p : Placement}
    (h : place policy cap s n fence = some p) :
    s.written < p.next ∧ p.next < s.read + cap ∧ p.next < 2^64 :=
  @placed policy cap n s fence p h

theorem valid_step_signature (policy : Policy) (cap : Nat) (s : State) (e : Event) (h : Valid cap s) :
    Valid cap (step policy cap s e).1 :=
  @valid_step policy cap s e h

theorem valid_history_signature (policy : Policy) {cap : Nat} (hc : 0 < cap) (es : List Event) :
    Valid cap (run (step policy cap) {} es) :=
  @valid_history policy cap hc es

theorem fence_prefix_signature {policy : Policy} {cap pos : Nat} {s : State}
    (ok : (step policy cap s (.arrived pos)).2 = .ok) :
    (step policy cap s (.arrived pos)).1.completed = s.marker ∧ pos = s.marker :=
  @fence_prefix policy cap pos s ok

theorem one_fence_signature (policy : Policy) (cap n : Nat) (s : State) (busy : s.marker ≠ s.completed) :
    step policy cap s (.fence n) = (s, .waiting) :=
  @one_fence policy cap n s busy

theorem fence_fits_signature {cap chunk reserve n : Nat} (es : List Event)
    (space : reserve < cap) (size : 0 < n)
    (fits : n ≤ (if chunk = 0 then n else chunk))
    (wrap : 2 * (if chunk = 0 then n else chunk) ≤ reserve) :
    let s := run (step (.pm4 chunk reserve) cap) {} es
    s.marker = s.completed → s.written + reserve < 2^64 →
    (step (.pm4 chunk reserve) cap s (.fence n)).2 = .ok :=
  @fence_fits cap chunk reserve n es space size fits wrap

theorem refusal_latched_signature {policy : Policy} {cap n : Nat} {s : State}
    (lost : (step policy cap s (.dispatch n)).2 = .refused) :
    (step policy cap s (.dispatch n)).1 = {s with lost := true} :=
  @refusal_latched policy cap n s lost

theorem loss_persists_signature {policy : Policy} {cap : Nat} {s : State} (e : Event) (lost : s.lost = true) :
    let r := step policy cap s e
    r.2 ≠ .success ∧ (r.1.lost = true ∨ (r.2 = .failed ∧ s.completed = s.written)) :=
  @loss_persists policy cap s e lost

theorem pm4_refines_signature {cap floor w n budget keep : Nat} (size : 0 < n)
    (fits : n ≤ budget) (chunk : budget ≤ cap) :
    pm4Start cap floor w budget keep = (take cap floor w n budget keep).map Placement.start :=
  @pm4_refines cap floor w n budget keep size fits chunk

theorem cached_pm4_room_signature {cap floor w n budget : Nat}
    (order : floor ≤ w) (size : 0 < n) (fits : n ≤ budget)
    (grant : w - floor + 2 * budget ≤ cap) (counter : w + 2 * budget ≤ 2^64) :
    take cap floor w n budget 0 =
      some ⟨w + pad cap w budget, w + pad cap w budget + n⟩ :=
  @cached_pm4_room cap floor w n budget order size fits grant counter

theorem wait_open_exact_signature (first second : Bool) (s ns t nt : Nat) :
    waitOpen first second s ns t nt = true ↔
      first = true ∧ second = true ∧ s < 2^63 ∧ t < 2^63 ∧ ns < 1000000000 ∧ nt < 1000000000 ∧
      s * 1000000000 + ns ≤ t * 1000000000 + nt ∧
      t * 1000000000 + nt < s * 1000000000 + ns + 15000000000 :=
  @wait_open_exact first second s ns t nt

theorem window_open_exact_signature (budget : Nat) (first second : Bool)
    (s ns t nt : Nat) :
    windowOpen budget first second s ns t nt = true ↔
      first = true ∧ second = true ∧ ns < 1000000000 ∧ nt < 1000000000 ∧
      s * 1000000000 + ns + budget < 2^63 ∧
      s * 1000000000 + ns ≤ t * 1000000000 + nt ∧
      t * 1000000000 + nt < s * 1000000000 + ns + budget :=
  @window_open_exact budget first second s ns t nt

theorem mirror_progress_signature (stepId : Nat) (drained : Bool) (budget : Nat) (reads : List (Option Nat)) :
    let result := mirrorWait stepId drained budget reads
    result.2 ≤ budget ∧ (result.1 = 1 →
      (0 < budget → result.2 = budget → drained = true) ∧
      ∃ acc, reads[result.2]? = some (some acc) ∧ stepId ≤ acc + 1) :=
  @mirror_progress stepId drained budget reads

theorem engine_fence_order_signature (cap floor w size reserve seq : Nat) (result : Nat × Nat)
    (h : engineFence cap floor w size reserve seq = some result) :
    seq < result.2 ∧ result.2 < 2^64 ∧ result.1 + reserve < 2^64 ∧
    w + size ≤ result.1 ∧
    (take cap floor w size size reserve = none → seq + 1 < result.2) :=
  @engine_fence_order cap floor w size reserve seq result h

theorem drains_exact_signature (previous : Nat) (plan : List Nat) (observed : List (Nat × Nat))
    (ok : drains previous plan observed = true) :
    observed.map Prod.fst = plan ∧
    (∀ e ∈ observed, 0 < e.1 ∧ previous < e.2 ∧ e.2 < 2^64) ∧
    observed.Pairwise (fun a b => a.2 < b.2) :=
  @drains_exact previous plan observed ok

theorem owner_failure_signature (policy : Policy) (cap : Nat) (s : State)
    (lost : s.lost = true) (idle : s.completed = s.written) :
    let q := quiesce s
    let finish := step policy cap q.1 .finish
    q = (s, .failed) ∧ finish = ({s with lost := false}, .failed) ∧
      step policy cap finish.1 .finish = (finish.1, .success) :=
  @owner_failure policy cap s lost idle

end Plasm.Ring

namespace Plasm.Batch

theorem exact_commit_signature {old pending accepted : Nat} {out : Commit}
    (ok : commit old pending accepted = some out) :
    out.length = old + min pending accepted ∧ old ≤ out.length ∧ out.length ≤ old + pending ∧
    out.length + 15 < 2^32 ∧ out.length ≤ out.pages * 16 ∧
    out.pages * 16 < out.length + 16 ∧ out.pages ≤ ceilDiv (old + pending) 16 :=
  @exact_commit old pending accepted out ok

theorem checkpoint_exact_signature (capacity pos current : Nat) (a b c : Bool)
    (next slot : Nat) (ok : checkpoint capacity pos current a b c = some (next, slot)) :
    0 < pos ∧ pos < next ∧ next ≤ pos + 4 ∧ next ≤ capacity ∧ next < 2^32 ∧
    (pos + 1 < next ↔ a = true) ∧
    (pos + 2 < next ↔ a = true ∧ b = true) ∧
    (pos + 3 < next ↔ a = true ∧ b = true ∧ c = true) ∧
    slot = (current + (next - pos)) % 5 ∧ slot < 5 ∧ slot ≠ current :=
  @checkpoint_exact capacity pos current a b c next slot ok

theorem checkpoint_admits_signature (capacity pos current : Nat) (a b c : Bool) :
    (checkpoint capacity pos current a b c).isSome = true ↔
    0 < pos ∧ pos + 4 ≤ capacity ∧ capacity < 2^32 ∧ current < 5 :=
  @checkpoint_admits capacity pos current a b c

theorem draft_output_exact_signature (accepted budget stop : Nat) (ready : Bool) :
    let out := draftOutput accepted budget stop ready
    out.1 ≤ accepted ∧ out.1 ≤ budget ∧ out.1 ≤ stop ∧
    (out.2 = true ↔ accepted < budget ∧ accepted ≤ stop ∧ ready = true) ∧
    (out.2 = true → out.1 = accepted) ∧
    (budget ≤ accepted ∨ stop < accepted → out.1 = min budget stop) ∧
    (accepted < budget → accepted ≤ stop → ready = false → out.1 = 0) :=
  @draft_output_exact accepted budget stop ready

theorem exact_hit_signature {query cached resident : List Nat} {window : Nat}
    (ok : hit query cached resident window = true) :
    query.take cached.length = cached ∧ cached ≠ [] ∧
    ∀ i, cached.length - window ≤ i → i < cached.length → i / 16 ∈ resident :=
  @exact_hit query cached resident window ok

theorem trim_span_signature {first : Bool} {before now prompt keep window i : Nat}
    (bound : now < 2^32) :
    let span := trimSpan first before now prompt keep window
    i + span.1 < now ∧ now ≤ i + span.1 + span.2 ↔
      keep ≠ 0 ∧ before < now ∧
      ((now ≤ prompt ∧ i + keep < now ∧ (first = true ∨ before ≤ i + keep)) ∨
       (prompt < now ∧ prompt ≤ i ∧ before ≤ i + window ∧ i + window < now)) :=
  @trim_span first before now prompt keep window i bound

theorem cursor_fresh_signature {fast : Bool} {tail saved current : Nat} (mono : saved ≤ current) :
    reuseCursor fast tail (saved % 2^32) current = true ↔
    fast = true ∧ tail ≠ 0 ∧ saved = current ∧ current < 2^32 :=
  @cursor_fresh fast tail saved current mono

end Plasm.Batch

namespace Plasm.Offload

theorem valid_step_signature (s : State) (e : Event) (h : Valid s) : Valid (step s e).1 :=
  @valid_step s e h

theorem valid_history_signature (es : List Event) : Valid (run step {} es) :=
  @valid_history es

theorem only_ready_signature (s : State) (e : Event) (h : (step s e).2 = .publish) :
    e = .finish s.generation ∧ s.busy = true ∧ s.pending = 0 ∧ s.cancelled = false ∧
    (step s e).1 = idle s :=
  @only_ready s e h

theorem pinned_signature (s : State) (e : Event) (busy : s.busy = true) (pending : 0 < s.pending)
    (delay : e ≠ .complete s.generation ∨ 1 < s.pending) :
    let r := step s e
    r.1.busy = true ∧ r.1.generation = s.generation ∧ r.2 ≠ .discard ∧ r.2 ≠ .publish ∧
    (s.cancelled = true → r.1.cancelled = true) :=
  @pinned s e busy pending delay

theorem first_refusal_signature (s : State) : step s (.start 0 true) = (s, .callerOwns) :=
  @first_refusal s

theorem retire_signature {s : State} (limit : s.generation = 32767) (n : Nat) (failed : Bool) :
    step s (.start n failed) = (s, .callerOwns) :=
  @retire s limit n failed

theorem no_wrap_signature (s : State) (es : List Event) :
    s.generation ≤ (run step s es).generation :=
  @no_wrap s es

theorem stale_cancel_signature {old : Nat} {s : State} (stale : old < s.generation) (es : List Event) :
    step (run step s es) (.cancel old) = (run step s es, .denied) :=
  @stale_cancel old s stale es

theorem handle_fields_signature {epoch slot generation id : Nat}
    (ok : restoreHandle epoch slot generation = some id) :
    0 < id ∧ id < 2^63 ∧ id / 2^32 = epoch ∧
    restoreId slot generation = some (id % 2^32) :=
  @handle_fields epoch slot generation id ok

theorem epoch_separation_signature {e e' slot gen slot' gen' id : Nat}
    (first : restoreHandle e slot gen = some id) (later : e < e') :
    restoreHandle e' slot' gen' ≠ some id :=
  @epoch_separation e e' slot gen slot' gen' id first later

theorem issue_epoch_iff_signature {cursor epoch next : Nat} :
    issueEpoch cursor = some (epoch, next) ↔
    cursor < 2^31 ∧ epoch = cursor ∧ next = cursor + 1 :=
  @issue_epoch_iff cursor epoch next

theorem reinitialization_separation_signature {clock e next later e' stop slot gen slot' gen' id : Nat}
    (init : issueEpoch clock = some (e, next))
    (first : restoreHandle e slot gen = some id) (advance : next ≤ later)
    (reinit : issueEpoch later = some (e', stop)) :
    restoreHandle e' slot' gen' ≠ some id :=
  @reinitialization_separation clock e next later e' stop slot gen slot' gen' id init first advance reinit

theorem renewal_at_iff_signature {cursor epoch held copies e next : Nat} {slots rows : List State} :
    renewAt cursor epoch held copies slots = some (e, next, rows) ↔
    epoch < cursor ∧ cursor < 2^31 ∧ e = cursor ∧ next = cursor + 1 ∧
      renew held copies slots = some rows :=
  @renewal_at_iff cursor epoch held copies e next slots rows

theorem renewal_epoch_signature {epoch held copies e : Nat} {slots next : List State} :
    renewHandles epoch held copies slots = some (e, next) ↔
    epoch + 1 < 2^31 ∧ e = epoch + 1 ∧ renew held copies slots = some next :=
  @renewal_epoch epoch held copies e slots next

theorem renewal_successor_signature {epoch held copies e : Nat} {slots next : List State} :
    renewAt (epoch + 1) epoch held copies slots = some (e, epoch + 2, next) ↔
    renewHandles epoch held copies slots = some (e, next) :=
  @renewal_successor epoch held copies e slots next

theorem restore_id_fields_signature {slot generation id : Nat}
    (ok : restoreId slot generation = some id) :
    0 < id ∧ id < 2^31 ∧ id % 65536 = slot ∧ id / 65536 = generation :=
  @restore_id_fields slot generation id ok

theorem never_reissued_signature (s : State) (events : List Event) (slot id : Nat)
    (old : restoreId slot s.generation = some id) (n : Nat) (failed : Bool)
    (admit : (step (run step s events) (.start n failed)).2 = .admitted) :
    restoreId slot (step (run step s events) (.start n failed)).1.generation ≠ some id :=
  @never_reissued s events slot id old n failed admit

theorem renewal_iff_signature (held copies : Nat) (slots next : List State) :
    renew held copies slots = some next ↔
    held = 0 ∧ copies = 0 ∧ slots.head?.map State.generation = some 32767 ∧
    (∀ s ∈ slots, s.busy = false) ∧ next = List.replicate slots.length {} :=
  @renewal_iff held copies slots next

theorem renewal_waits_signature (s : State) (es : List Event) (held copies : Nat)
    (slots next : List State) (valid : Valid s) (member : run step s es ∈ slots)
    (ok : renew held copies slots = some next) :
    s.pending ≤ reports s.generation es :=
  @renewal_waits s es held copies slots next valid member ok

end Plasm.Offload

namespace Plasm.Lease

theorem valid_step_signature (cap id : Nat) (s : State) (e : Event) (h : Valid cap id s) :
    Valid cap id (step cap id s e).1 :=
  @valid_step cap id s e h

theorem valid_history_signature (cap id : Nat) (es : List Event) :
    Valid cap id (run (step cap id) {pool := Pages.init cap} es) :=
  @valid_history cap id es

theorem pressure_signature {cap id : Nat} {s : State} (h : Valid cap id s)
    (copies : 0 < s.slot.pending) :
    id ∉ s.pool.free ∧ (step cap id s (.client .alloc)).2 ≠ .client (.got id) :=
  @pressure cap id s h copies

theorem release_once_signature {cap id : Nat} {s : State} {e : Offload.Event} (h : Valid cap id s)
    (busy : s.slot.busy = true) (ended : (Offload.step s.slot e).1.busy = false) :
    let p := (step cap id s (.restore e)).1.pool
    p.refs id + 1 = s.pool.refs id ∧ ∀ i, i ≠ id → p.refs i = s.pool.refs i :=
  @release_once cap id s e h busy ended

theorem publish_keeps_reference_signature {cap id : Nat} {s : State} (h : Valid cap id s)
    (ready : (Offload.step s.slot (.finish s.slot.generation)).2 = .publish)
    (acquired : (step cap id s (.client (.retain id))).2 = .client .retained) :
    let pinned := (step cap id s (.client (.retain id))).1
    let done := step cap id pinned (.restore (.finish s.slot.generation))
    done.2 = .restore .publish ∧ done.1.pool.refs id = s.pool.refs id ∧
    id ∉ done.1.pool.free :=
  @publish_keeps_reference cap id s h ready acquired

end Plasm.Lease

namespace Plasm.Pages

theorem initial_signature (cap : Nat) : Valid cap (init cap) :=
  @initial cap

theorem valid_step_signature (cap : Nat) (s : Pool) (e : Event) (h : Valid cap s) :
    Valid cap (step cap s e).1 :=
  @valid_step cap s e h

theorem valid_history_signature (cap : Nat) (es : List Event) :
    Valid cap (run (step cap) (init cap) es) :=
  @valid_history cap es

theorem owned_never_free_signature (cap : Nat) (es : List Event) (i : Nat) :
    let s := run (step cap) (init cap) es
    0 < s.refs i → i ∉ s.free ∧ s.refs i < 2^16 :=
  @owned_never_free cap es i

theorem refuse_overflow_signature {cap id : Nat} {s : Pool} (full : s.refs id = 65535) :
    step cap s (.retain id) = (s, .refused) :=
  @refuse_overflow cap id s full

theorem retain_one_signature {cap id : Nat} {s : Pool}
    (h : id < cap ∧ 0 < s.refs id ∧ s.refs id < 65535) :
    (step cap s (.retain id)).2 = .retained ∧ (step cap s (.retain id)).1.refs id = s.refs id + 1 :=
  @retain_one cap id s h

theorem release_one_signature {cap id : Nat} {s : Pool} (h : id < cap ∧ 0 < s.refs id) :
    let next := (step cap s (.release id)).1
    next.refs id + 1 = s.refs id ∧ ∀ i, i ≠ id → next.refs i = s.refs i :=
  @release_one cap id s h

theorem pair_rollback_signature (c d i j : Nat) (full window : Pool)
    (failed : (acquirePair c d i j full window).2.2 = false) :
    acquirePair c d i j full window = (full, window, false) :=
  @pair_rollback c d i j full window failed

theorem pin_exact_signature (counts : List Nat) (ok : (pinPath counts).2 = true) :
    (pinPath counts).1 = counts.map Nat.succ ∧
    (∀ n ∈ (pinPath counts).1, 0 < n ∧ n < 2^32) ∧
    (pinPath counts).1.map Nat.pred = counts :=
  @pin_exact counts ok

theorem pin_saturated_signature (counts : List Nat) (full : 4294967295 ∈ counts) :
    pinPath counts = (counts, false) :=
  @pin_saturated counts full

theorem pin_walk_iff_signature (t : PinTree) (fuel i : Nat) (path : List Nat) :
    pinWalk t fuel i = some path ↔ pinChain t i path ∧ path.length ≤ fuel :=
  @pin_walk_iff t fuel i path

theorem pin_chain_distinct_signature {t : PinTree} {i : Nat} {path : List Nat}
    (chain : pinChain t i path) : path.Nodup :=
  @pin_chain_distinct t i path chain

theorem pin_walk_capacity_signature (t : PinTree) (i : Nat) (path : List Nat) :
    pinWalk t t.size i = some path ↔ pinChain t i path :=
  @pin_walk_capacity t i path

theorem pin_tree_refusal_signature (t : PinTree) (i : Nat) :
    pinTree t i = (t.count, false) ↔ ¬ ∃ path, pinChain t i path :=
  @pin_tree_refusal t i

theorem pin_tree_acquired_signature {t : PinTree} {i : Nat} {path : List Nat}
    (chain : pinChain t i path) :
    (pinTree t i).2 = true ∧
    (∀ j ∈ path, (pinTree t i).1 j = t.count j + 1 ∧ (pinTree t i).1 j < 2^32) ∧
    (∀ j, j ∉ path → (pinTree t i).1 j = t.count j) ∧
    pinPath (path.map t.count) = (path.map (pinTree t i).1, true) :=
  @pin_tree_acquired t i path chain

end Plasm.Pages

namespace Plasm

theorem ceilDiv_bounds_signature (n : Nat) {d : Nat} (hd : 0 < d) :
    n ≤ ceilDiv n d * d ∧ ceilDiv n d * d < n + d :=
  @ceilDiv_bounds n d hd

theorem ceilDiv_pos_signature {n d : Nat} (hn : 0 < n) (hd : 0 < d) : 0 < ceilDiv n d :=
  @ceilDiv_pos n d hn hd

theorem Span.address_signature {s : Span} {n i : Nat} (h : s.covers n) (hi : i < n) :
    s.base + i < s.base + s.size ∧ s.base + i < 2^64 :=
  @Span.address s n i h hi

theorem Span.no_alias_signature {a b : Span} {i j : Nat} (h : a.apart b) (hi : i < a.size)
    (hj : j < b.size) : a.base + i ≠ b.base + j :=
  @Span.no_alias a b i j h hi hj

end Plasm

namespace HotSwap.Managed

open Plasm

theorem copy_packet_signature {c : Config} {s : State} {key : Token} {slot contract : Nat}
    {req : Copy.Request} {room flush : Bool} {r : Record} (h : Valid c s)
    (ok : (step c s (copyEvent c s key slot contract req room)).2 = .packet r flush) :
    r = read c s.core.active slot ∧ r.contract = contract ∧ room = true ∧
    Copy.accepts req = true ∧ r.wg = 256 ∧
    Launch.check c.target c.queue req.words r.mul r.shr r.wg = some (Copy.grid req.words) :=
  @copy_packet c s key slot contract req room flush r h ok

theorem valid_step_signature (c : Config) (s : State) (e : Event) (h : Valid c s) :
    Valid c (step c s e).1 :=
  @valid_step c s e h

theorem valid_history_signature (c : Config) (es : List Event) :
    Valid c (Plasm.run (step c) {} es) :=
  @valid_history c es

theorem emergency_stop_signature (c : Config) (s : State) (o : Outcome) (es : List Event)
    (e : Event) (ordinary : ∀ outcome, e ≠ .emergency outcome) :
    let stopped := (withoutAuthority c s (.emergency o)).1
    let later := Plasm.run (withoutAuthority c) stopped es
    later.recovering = true ∧ later.current = none ∧ later.needsClear = true ∧
      withoutAuthority c later e = (later, .denied) :=
  emergency_stop c s o es e ordinary

theorem golden_packet_signature (c : Config) (es : List Event) {k : Token} {i n lds : Nat}
    {room flush : Bool} {r : Record}
    (ok : (withoutAuthority c (Plasm.run (withoutAuthority c) {} es)
      (.enqueue k i n lds room)).2 = .packet r flush) :
    r = c.golden i :=
  @golden_packet c es k i n lds room flush r ok

theorem fixed_batch_signature (required sent : Nat) (checks : List Bool) :
    fixedBatch required sent checks = true ↔
      sent + checks.length = required ∧ ∀ check ∈ checks, check = true :=
  fixed_batch required sent checks

theorem scheduled_batch_signature (plan : List Submission) (attempts : List (Submission × Bool)) :
    scheduledBatch plan attempts = true ↔
      plan ≠ [] ∧ plan = attempts.map Prod.fst ∧ ∀ item ∈ attempts, item.2 = true :=
  scheduled_batch plan attempts

theorem one_snapshot_signature {c : Config} {s : State} {key : Token} {i n lds : Nat}
    {room flush : Bool} {r : Record} (h : Valid c s)
    (ok : (step c s (.enqueue key i n lds room)).2 = .packet r flush) :
    ∃ b, s.current = some b ∧ b.token = key ∧ b.closed = false ∧
      key.sequence = s.core.sequence ∧ b.snapshot = s.core.active ∧
      r = read c b.snapshot i ∧ canLaunch c i r n lds = true ∧ room = true ∧ flush = s.needsClear :=
  @one_snapshot c s key i n lds room flush r h ok

theorem no_mid_batch_signature {c : Config} {s : State} {b : Batch} (h : s.current = some b) (op : Command) :
    step c s (.control op) = (s, .denied) :=
  @no_mid_batch c s b h op

theorem publication_clear_signature {c : Config} {s : State} {op : Command}
    (changed : (step c s (.control op)).1.core.sequence ≠ s.core.sequence) :
    (step c s (.control op)).1.needsClear = true :=
  @publication_clear c s op changed

theorem emergency_clear_signature (c : Config) (s : State) (o : Outcome) :
    (step c s (.emergency o)).1.needsClear = true :=
  @emergency_clear c s o

theorem recovery_clear_signature {c : Config} {s : State} {idle restored : Bool}
    (ok : (step c s (.recover idle restored)).2 = .recovered) :
    idle = true ∧ restored = true ∧ (step c s (.recover idle restored)).1.needsClear = true :=
  @recovery_clear c s idle restored ok

theorem clear_persists_signature (c : Config) (s : State) (e : Event) (pending : s.needsClear = true) :
    let result := step c s e
    result.1.needsClear = true ∨ ∃ r, result.2 = .packet r true :=
  @clear_persists c s e pending

theorem rebind_blocks_signature {c : Config} {s : State} {op : Command}
    (failed : (step c s (.control op)).2 = .control .rebind) :
    (step c s (.control op)).1.recovering = true :=
  @rebind_blocks c s op failed

theorem recovery_blocks_signature (c : Config) (s : State) (owner : Nat) (e : Event) (h : s.recovering = true) :
    step c s (.beginBatch owner) = (s, .denied) ∧
    ((step c s e).1.recovering = true ∨ (step c s e).2 = .recovered) :=
  @recovery_blocks c s owner e h

theorem packet_source_signature {c : Config} {s : State} {k : Token} {i n lds : Nat}
    {room flush : Bool} {r : Record} (h : Valid c s)
    (ok : (step c s (.enqueue k i n lds room)).2 = .packet r flush) :
    r = c.golden i ∨ ∃ x p, s.core.active i = some x ∧ r = x.record ∧
      Pinned s.core x ∧ admitImage c r p = true :=
  @packet_source c s k i n lds room flush r h ok

theorem completed_signature {c : Config} {s : State} {k : Token} {drained : Bool}
    (ok : (step c s (.finish k drained)).2 = .success k) :
    drained = true ∧ ∃ b, s.current = some b ∧ b.token = k ∧ b.closed = true ∧
      b.submitted = true ∧ b.lost = false :=
  @completed c s k drained ok

theorem batch_history_signature {c : Config} {s : State} {owner : Nat} {k : Token}
    (h : Valid c s) (opened : (step c s (.beginBatch owner)).2 = .opened k) (es : List Event)
    {i n lds : Nat} {room flush : Bool} {r : Record}
    (ok : (step c (Plasm.run (step c) (step c s (.beginBatch owner)).1 es)
      (.enqueue k i n lds room)).2 = .packet r flush) :
    r = read c s.core.active i :=
  @batch_history c s owner k h opened es i n lds room flush r ok

theorem loss_signature {c : Config} {s : State} {k : Token} {i n lds : Nat} {room : Bool}
    (h : Valid c s) (lost : (step c s (.enqueue k i n lds room)).2 = .lost) :
    Failed k (step c s (.enqueue k i n lds room)).1 ∧
    (step c s (.enqueue k i n lds room)).1.needsClear = s.needsClear :=
  @loss c s k i n lds room h lost

theorem revoke_signature {c : Config} {s : State} {b : Batch} (h : Valid c s)
    (active : s.current = some b) (o : Outcome) :
    Failed b.token (step c s (.emergency o)).1 ∧ (step c s (.emergency o)).1.recovering = true :=
  @revoke c s b h active o

theorem no_false_success_signature (c : Config) {s : State} {k : Token} (h : Failed k s)
    (es : List Event) (drained : Bool) :
    (step c (Plasm.run (step c) s es) (.finish k drained)).2 ≠ .success k :=
  @no_false_success c s k h es drained

theorem no_packet_after_loss_signature (c : Config) {s : State} {k : Token} (h : Failed k s)
    (es : List Event) (i n lds : Nat) (room flush : Bool) (r : Record) :
    (step c (Plasm.run (step c) s es) (.enqueue k i n lds room)).2 ≠ .packet r flush :=
  @no_packet_after_loss c s k h es i n lds room flush r

end HotSwap.Managed

namespace HotSwap

open Plasm

theorem layout_bounds_signature {actual total entry code guard cell flags generation : Nat}
    (ok : layout actual total entry code guard cell flags generation = true) :
    entry = 256 ∧ entry < actual ∧ entry + code = actual ∧ actual + guard ≤ cell ∧
    4096 ≤ guard ∧ guard % 4096 = 0 ∧ ceilDiv actual 4096 * 4096 + guard ≤ cell ∧
    actual < 2^32 ∧ code < 2^32 ∧ code % 4 = 0 ∧ cell % 4096 = 0 ∧
    (generation ≠ 0 → flags = 2) :=
  @layout_bounds actual total entry code guard cell flags generation ok

theorem exact_install_signature {c : Config} {r : Record} {proof : Receipt}
    (ok : admitImage c r proof = true) :
    compatible c r.slot r ∧ proof.image = r.image ∧ proof.installed = r.image ∧
    proof.authenticated ∧ proof.readOnly ∧ proof.flushed ∧ proof.rules = c.rules ∧ c.rules ≠ 0 :=
  @exact_install c r proof ok

theorem raw_bounds_signature {c : Config} {i n req : Nat} {r : Record} {g : Launch.Grid}
    (ok : rawLaunch c i r n req = some g) :
    i < c.slots ∧ r.lds ≤ ldsBytes r req ∧ ldsBytes r req ≤ max r.lds r.dynamic ∧
    Launch.check c.target c.queue n r.mul r.shr r.wg = some g :=
  @raw_bounds c i n req r g ok

theorem pm4_zero_lds_signature {c : Config} {i n req : Nat} {r : Record} {g : Launch.Grid}
    (arch : c.target.name = "gfx1250") (queue : c.queue = .pm4)
    (fit : compatible c i r = true) (launch : rawLaunch c i r n req = some g) :
    r.lds = 0 ∧ r.dynamic = 0 ∧ req = 0 ∧ ldsBytes r req = 0 :=
  @pm4_zero_lds c i n req r g arch queue fit launch

theorem launch_bounds_signature {c : Config} {i n req : Nat} {r : Record} (ok : canLaunch c i r n req = true) :
    i < c.slots ∧ r.slot = i ∧ r.contract = (c.golden i).contract ∧
    r.target = c.target.name ∧ r.queue = c.queue ∧ c.catalog i r.image = some r ∧ r.minimum ≤ ldsBytes r req ∧
    ldsBytes r req ≤ c.target.ldsMax ∧
    ∃ g, Launch.check c.target c.queue n r.mul r.shr r.wg = some g :=
  @launch_bounds c i n req r ok

end HotSwap

namespace HotSwap

theorem initial_signature (c : Config) : Valid c {} :=
  @initial c

theorem valid_step_signature (c : Config) (s : Registry) (e : Event) (h : Valid c s) :
    Valid c (step c s e).1 :=
  @valid_step c s e h

theorem valid_history_signature (c : Config) (es : List Event) : Valid c (Plasm.run (step c) {} es) :=
  @valid_history c es

end HotSwap

namespace HotSwap.Managed

open Plasm.Factory

theorem promotion_signature {c : Config} {s : Registry} {r : Resident} {a : Authority} {p : Permit} {o : Outcome}
    (ok : (command c s (.promote r a p o)).2 = .ok) :
    check a (subject c s r) p = .allow ∧ s.cells r.key.cell = some r ∧
    (command c s (.promote r a p o)).1.active r.record.slot = some r ∧
    (command c s (.promote r a p o)).1.sequence = s.sequence + 1 ∧ s.sequence + 1 < 2^64 :=
  @promotion c s r a p o ok

theorem one_use_signature {c : Config} {s : State} {r : Resident} {a : Authority} {p : Permit} {o : Outcome}
    (ok : (step c s (.control (.promote r a p o))).2 = .control .ok)
    (es : List Event) (next : Resident) (a' : Authority) (o' : Outcome) :
    let after := (step c s (.control (.promote r a p o))).1
    let later := Plasm.run (step c) after es
    (step c later (.control (.promote next a' p o'))).2 ≠ .control .ok :=
  @one_use c s r a p o ok es next a' o'

end HotSwap.Managed

namespace HotSwap

theorem stage_invisible_signature (c : Config) (s : Registry) (cell : Nat) (r : Record) (p : Receipt) :
    let t := (stage c s cell r p).1
    t.active = s.active ∧ t.sequence = s.sequence :=
  @stage_invisible c s cell r p

theorem ordinary_failure_signature {c : Config} {s : Registry} {i : Nat} {next : Option Resident} {o : Outcome}
    (fail : (change c s i next o).2 ≠ .ok) :
    let t := (change c s i next o).1
    t.active = s.active ∧ t.sequence = s.sequence ∧ t.epoch = s.epoch :=
  @ordinary_failure c s i next o fail

theorem unchanged_slot_signature (c : Config) (s : Registry) (i : Nat) (next : Option Resident) (o : Outcome)
    {j : Nat} (other : j ≠ i) : (change c s i next o).1.active j = s.active j :=
  @unchanged_slot c s i next o j other

theorem repair_spare_signature (current spare : Table) (last i : Nat) (next : Option Resident)
    (synced : ∀ j, j ≠ last → spare j = current j) :
    replace (replace spare last (current last)) i next = replace current i next :=
  @repair_spare current spare last i next synced

theorem emergency_first_signature (c : Config) (s : Registry) (o : Outcome) :
    let t := (step c s (.emergency o)).1
    t.active = (fun _ => none) ∧ t.epoch = 0 ∧ t.sequence = min (s.sequence + 1) (2^64 - 1) :=
  @emergency_first c s o

theorem emergency_rebuild_signature (c : Config) (s : Registry) :
    let result := step c s (.emergency .streamError)
    result.2 = (if s.epoch = 0 then .ok else .rebind) ∧ ∀ cell, result.1.pending cell = false :=
  @emergency_rebuild c s

theorem rebind_settles_signature {c : Config} {s : Registry} {i : Nat} {next : Option Resident} {o : Outcome}
    (failed : (change c s i next o).2 = .rebind) :
    ∀ cell, (change c s i next o).1.pending cell = false :=
  @rebind_settles c s i next o failed

theorem no_reuse_signature {s : Registry} {r : Resident} (h : Pinned s r)
    (c : Config) (new : Record) (proof : Receipt) :
    (release s r).2 ≠ .ok ∧ (stage c s r.key.cell new proof).2 = .denied :=
  @no_reuse s r h c new proof

theorem pin_preserved_signature (c : Config) (s : Registry) (e : Event) {r : Resident}
    (h : Pinned s r) (delay : noIdle e = true) : Pinned (step c s e).1 r :=
  @pin_preserved c s e r h delay

theorem emergency_pending_signature (c : Config) (s : Registry) (o : Outcome) {r : Resident}
    (pinned : Pinned s r) (failed : o = .timeout ∨ o = .cacheError) :
    (step c s (.emergency o)).1.pending r.key.cell = true :=
  @emergency_pending c s o r pinned failed

theorem released_stale_signature {c : Config} {s : Registry} {r : Resident} (valid : Valid c s)
    (ok : (release s r).2 = .ok) : Stale r (release s r).1 :=
  @released_stale c s r valid ok

theorem stale_forever_signature {s : Registry} {r : Resident} (c : Config) (h : Stale r s) (es : List Event) :
    Stale r (Plasm.run (step c) s es) :=
  @stale_forever s r c h es

end HotSwap
