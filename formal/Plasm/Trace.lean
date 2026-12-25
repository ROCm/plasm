-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Engines.Copy

namespace Plasm.Trace

abbrev Args := List String
abbrev Parse := Except String
abbrev Replay := Args → List Args → Parse String

def number (text : String) : Parse Nat := do
  if text.length > 20 then throw "oversized number"
  let some n := text.toNat? | throw "expected unsigned decimal"
  if n > 2^64 || toString n != text then throw "noncanonical or oversized number"
  return n

def bit : String → Parse Bool
  | "0" => pure false
  | "1" => pure true
  | _ => throw "expected 0 or 1"

def copyRequest : Args → Parse Copy.Request
  | [words, arg, dst, dstBytes, src, srcBytes, rd, wr, order] => do
    return ⟨⟨← number dst, ← number dstBytes⟩, ⟨← number src, ← number srcBytes⟩,
      ← bit rd, ← bit wr, ← bit order, ← number arg, ← number words⟩
  | _ => throw "bad copy request"

def flag (b : Bool) : Nat := if b then 1 else 0

def target (name : String) : Parse Target :=
  match targets.find? (fun t => t.name == name) with
  | some t => pure t
  | none => throw "unknown target"

def queue : String → Parse Queue
  | "pm4" => pure .pm4
  | "aql" => pure .aql
  | _ => throw "unknown queue"

def fields (ns : List Nat) : String := String.intercalate " " (ns.map toString)

def history {S : Type} (s : S) (es : List Args) (tick : S → Args → Parse (S × String)) :
    Parse String := do
  if es.isEmpty then throw "missing events"
  let mut state := s
  let mut results := #[]
  for e in es do
    match tick state e with
    | .error msg => throw s!"event {results.size + 1} {msg}"
    | .ok (next, result) =>
      state := next
      results := results.push result
  return String.intercalate " | " results.toList

def parse (replay : Replay) (line : String) : Parse String := do
  if line.length > 65536 then throw "line too long"
  let ("v1" :: header) :: events := (line.splitOn " | ").map (·.splitOn " ")
    | throw "expected v1"
  if events.length > 4096 then throw "too many events"
  replay header events

/-- One independent history per line. Any malformed line invalidates the run. -/
def main (replay : Replay) (args : List String) : IO UInt32 := do
  if !args.isEmpty then
    IO.eprintln "expected traces on standard input"
    return 2
  let input ← IO.getStdin
  let mut count := 0
  repeat
    let line ← input.getLine
    if line.isEmpty then break
    count := count + 1
    match parse replay (line.dropSuffix "\n").toString with
    | .ok reply => IO.println reply
    | .error msg =>
      IO.eprintln s!"line {count} {msg}"
      return 2
  if count = 0 then
    IO.eprintln "empty trace"
    return 2
  return 0

end Plasm.Trace
