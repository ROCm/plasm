-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Lean

open Lean

-- This program never imports project syntax or instances into its own scope.
-- Read the module records with extension initialization disabled.
private def library (n : Name) : Bool :=
  (`Plasm).isPrefixOf n || (`HotSwap).isPrefixOf n

-- Persistent entries emitted by the pinned compiler for the models. An
-- extension for a parser, macro, elaborator or compiler override has no place here.
private def extensions : List String :=
  ["Lean.Compiler.LCNF.UnreachableBranches.functionSummariesExt", "Lean.Compiler.LCNF.baseExt",
   "Lean.Compiler.LCNF.impureSigExt", "Lean.Compiler.LCNF.monoExt",
   "Lean.Compiler.LCNF.monoTypeExt", "Lean.Compiler.LCNF.specExtension",
   "Lean.Compiler.inlineAttrs", "Lean.Elab.Structural.eqnInfoExt", "Lean.Elab.WF.eqnInfoExt",
   "Lean.Elab.Term.elabAsElim",
   "Lean.IR.declMapExt", "Lean.Meta.Grind.grindExt", "Lean.Meta.Match.Extension.extension",
   "Lean.Meta.completionBlackListExt", "Lean.Meta.instanceExtension", "Lean.Meta.matcherLikeExt",
   "Lean.Meta.simpExtension", "Lean.auxRecExt", "Lean.backwardDefeqAttr", "Lean.declRangeExt",
   "Lean.defeqAttr", "Lean.deprecatedModuleExt", "Lean.docStringExt", "Lean.noConfusionExt",
   "Lean.projectionFnInfoExt", "Lean.protectedExt",
   "_private.Lean.AuxRecursor.0.Lean.sparseCasesOnExt",
   "_private.Lean.Compiler.LCNF.MonoTypes.0.Lean.Compiler.LCNF.trivialStructureInfoExt",
   "_private.Lean.Compiler.LCNF.Specialize.0.Lean.Compiler.LCNF.Specialize.specCacheExt",
   "_private.Lean.Compiler.LCNF.ToImpureType.0.Lean.Compiler.LCNF.ctorLayoutExt",
   "_private.Lean.Compiler.LCNF.ToImpureType.0.Lean.Compiler.LCNF.impureTrivialStructureInfoExt",
   "_private.Lean.Compiler.LCNF.ToImpureType.0.Lean.Compiler.LCNF.impureTypeExt",
   "_private.Lean.Compiler.ModPkgExt.0.Lean.modPkgExt",
   "_private.Lean.ExtraModUses.0.Lean.extraModUses",
   "_private.Lean.Meta.Constructions.SparseCasesOn.0.Lean.Meta.sparseCasesOnInfoExt",
   "_private.Lean.Namespace.0.Lean.namespacesExt", "_private.Lean.Structure.0.Lean.structureExt",
   "_private.Lean.Util.CollectAxioms.0.Lean.exportedAxiomsExt", "recExt", "reducibilityCore"]

private def checkInstances (env : Environment) (mod : Name) (idx : ModuleIdx) : IO Unit := do
  for record in Meta.instanceExtension.ext.getModuleEntries env idx do
    let .global entry := record
      | throw <| IO.userError s!"scoped instance in {mod}"
    let some name := entry.globalName?
      | throw <| IO.userError s!"anonymous instance entry in {mod}"
    let some c := env.find? name
      | throw <| IO.userError s!"missing instance {name}"
    let .app (.const cls _) arg := c.type.getForallBody
      | throw <| IO.userError s!"unapproved instance {name}"
    let target := arg.getAppFn.constName?.getD .anonymous
    let allowed := match env.find? target with
      | some (.inductInfo _) => [``DecidableEq, ``Repr, ``SizeOf].contains cls
      | some (.defnInfo _) => cls == ``Decidable
      | _ => false
    unless allowed && entry.priority == 1000 && library target &&
        env.getModuleIdxFor? target == some idx && env.getModuleIdxFor? name == some idx do
      throw <| IO.userError s!"unapproved instance {name} of {cls} in {mod}"

private def checkModule (env : Environment) (mod : Name) (data : ModuleData) : IO Unit := do
  for dep in data.imports do
    let n := dep.module
    unless n == `Init || n == `Std || (`Plasm).isPrefixOf n ||
        (!(`Plasm).isPrefixOf mod && (`HotSwap).isPrefixOf n) do
      throw <| IO.userError s!"unapproved import {n} in {mod}"
  for (ext, entries) in data.entries do
    unless entries.isEmpty || extensions.contains ext.toString do
      throw <| IO.userError s!"unapproved environment extension {ext} in {mod}"
  checkInstances env mod (env.getModuleIdx? mod).get!
  -- Compiler-only names such as f._redArg need not occur in the kernel.
  for c in data.constants do
    if (declRangeExt.find? env c.name).isSome && (privateToUserName c.name).isInternal then
      throw <| IO.userError s!"reserved compiler name in source declaration {c.name}"

-- Lean compiles terminating recursion through a partial helper. A matching
-- name and type alone would allow a substitute for a nonrecursive definition.
private def generatedRecursion (env : Environment) (c : ConstantInfo) : Bool := Id.run do
  let some base := Compiler.isUnsafeRecName? c.name | return false
  let some (.defnInfo d) := env.find? base | return false
  return c.isPartial && d.safety == .safe && c.type == d.type && c.levelParams == d.levelParams &&
    (declRangeExt.find? env c.name).isNone && (declRangeExt.find? env base).isSome &&
    env.getModuleIdxFor? c.name == env.getModuleIdxFor? base &&
    ((Elab.Structural.eqnInfoExt.find? env base).isSome || (Elab.WF.eqnInfoExt.find? env base).isSome)

private def checkDeclaration (env : Environment) (c : ConstantInfo) : IO Unit := do
  if c.isUnsafe then throw <| IO.userError s!"unsafe declaration {c.name}"
  if let .axiomInfo _ := c then throw <| IO.userError s!"project axiom {c.name}"
  if (Compiler.getImplementedBy? env c.name).isSome || isExtern env c.name then
    throw <| IO.userError s!"compiler override {c.name}"
  if c.isPartial || c.name.components.contains `_unsafe_rec then
    unless generatedRecursion env c do
      throw <| IO.userError s!"unapproved partial or compiler implementation {c.name}"

private def foundations := [``propext, ``Quot.sound, ``Classical.choice]

-- Visit each dependency once, including the types and bodies of opaque constants.
-- Read the kernel declarations directly, without relying on exported axiom summaries.
private def checkDeclarations (env : Environment) (cs : Array ConstantInfo) : IO Unit := do
  for c in cs do checkDeclaration env c
  let kernel := env.checked.get
  let mut seen : NameSet := {}
  for c in cs do
    let mut pending := [c.name]
    while let name :: rest := pending do
      pending := rest
      if seen.contains name then continue
      seen := seen.insert name
      let some dep := kernel.find? name
        | throw <| IO.userError s!"missing dependency {name} of {c.name}"
      if let .axiomInfo _ := dep then
        unless foundations.contains name do
          throw <| IO.userError s!"{c.name} depends on forbidden axiom {name}"
      for used in dep.getUsedConstantsAsSet do pending := used :: pending

-- Load each root on its own. A shared module reachable only through HotSwap
-- would be missing from the API available to other Plasm clients.
private def checkLibrary (root : Name) (dir : System.FilePath) : IO Unit := do
  let env ← importModules #[{module := root}] {} (loadExts := false)
  for file in ← dir.walkDir do
    if file.extension == some "lean" then
      let parts := (file.withExtension "").components.dropWhile (· == "hotswap")
      let name := parts.foldl Name.mkStr Name.anonymous
      unless (env.getModuleIdx? name).isSome do throw <| IO.userError s!"unaudited module {name}"
  let mut constants := #[]
  for n in env.header.moduleNames, m in env.header.moduleData do
    if root.isPrefixOf n then constants := constants ++ m.constants
  checkDeclarations env constants
  for n in env.header.moduleNames, m in env.header.moduleData do
    if root.isPrefixOf n then checkModule env n m
  for c in constants do
    if (declRangeExt.find? env c.name).isSome && !root.isPrefixOf (privateToUserName c.name) then
      throw <| IO.userError s!"declaration outside {root} namespace: {c.name}"

private def publicTheorem (env : Environment) (c : ConstantInfo) : Bool :=
  c matches .thmInfo _ && !isPrivateName c.name && (declRangeExt.find? env c.name).isSome

-- A statement can keep its type while a predicate in it is weakened. Follow
-- project definitions from the statement types, including private helpers,
-- instances and constructors. A theorem contributes its type, never its proof.
private def writeDefinitions (env : Environment) (roots : NameSet) : IO Unit := do
  let records ← IO.FS.Handle.mk ".lake/definitions.jsonl" .write
  let listing ← IO.FS.Handle.mk ".lake/definitions.txt" .write
  let mut pending := roots.toList
  let mut seen : NameSet := {}
  while let n :: rest := pending do
    pending := rest
    if seen.contains n then continue
    seen := seen.insert n
    let some idx := env.getModuleIdxFor? n | throw <| IO.userError s!"missing module for {n}"
    unless library env.header.moduleNames[idx.toNat]! do continue
    let some c := env.checked.get.find? n | throw <| IO.userError s!"missing definition {n}"
    let body := if c matches .thmInfo _ then none else c.value? (allowOpaque := true)
    let ctors := match c with
      | .inductInfo i => i.ctors
      | _ => []
    let record := reprStr (c.levelParams, c.type, body, ctors)
    records.putStrLn (toJson (n.toString, record)).compress
    listing.putStrLn s!"{n} : {c.type}"
    if let some value := body then listing.putStrLn s!"  := {value}"
    let deps := if c matches .thmInfo _ then c.type.getUsedConstantsAsSet else c.getUsedConstantsAsSet
    for dep in deps do pending := dep :: pending

private def checkSignatures : IO Unit := do
  let env ← importModules #[{module := `Plasm}, {module := `HotSwap}, {module := `Audit}] {} (loadExts := false)
  let some idx := env.getModuleIdx? `Audit | throw <| IO.userError "missing audit"
  let audit := env.header.moduleData[idx.toNat]!
  checkModule env `Audit audit
  checkDeclarations env audit.constants
  let mut signatures := 0
  let mut checked := 0
  let mut roots : NameSet := {}
  let resolved ← IO.FS.Handle.mk ".lake/signatures.jsonl" .write
  let listing ← IO.FS.Handle.mk ".lake/signatures.txt" .write
  for n in env.header.moduleNames, m in env.header.moduleData do
    unless library n do continue
    for c in m.constants do
      checked := checked + 1
      unless publicTheorem env c do continue
      let name := c.name.appendAfter "_signature"
      let some (.thmInfo required) := env.find? name
        | throw <| IO.userError s!"missing signature for {c.name}"
      unless env.getModuleIdxFor? name == some idx && required.type == c.type &&
          required.levelParams == c.levelParams do
        throw <| IO.userError s!"signature differs for {c.name}"
      -- Retain the kernel expression, including resolved names and instances.
      resolved.putStrLn (toJson (c.name.toString, reprStr (c.levelParams, c.type))).compress
      listing.putStrLn s!"{c.name} : {c.type}"
      roots := roots ++ c.type.getUsedConstantsAsSet
      signatures := signatures + 1
  unless checked > 0 && signatures > 0 && signatures == (audit.constants.filter (publicTheorem env)).size do
    throw <| IO.userError "empty or unmatched public signatures"
  writeDefinitions env roots
  IO.println s!"Audited {checked} project declarations and {signatures} public signatures against {foundations}"

def main (args : List String) : IO Unit := do
  initSearchPath (← findSysroot)
  match args with
  | ["modules"] =>
    checkLibrary `Plasm "Plasm"
    checkLibrary `HotSwap "hotswap/HotSwap"
    IO.println "Checked library dependencies, assumptions, compiler implementations and instances"
  | ["signatures"] => checkSignatures
  | _ => throw <| IO.userError "expected modules or signatures"
