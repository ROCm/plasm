-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Lean

open Lean

-- Parse the whole tree with the pinned Std grammar, without elaborating a
-- project declaration. A new command, term or tactic form needs review here.
private def forms : NameSet := NameSet.ofList <|
   [`char, `choice, `coeNotation, `fieldIdx, `group, `hygieneInfo, `interpolatedStrKind, `interpolatedStrLitKind,
    `null, `num, `patternIgnore, `str, `«tacticBy_cases_:_», `tacticFunext___, `term!_,
    `«term#[_,]», `termIfThenElse, `termS!_, `«term[_]», `«term_!=_», `«term_%_», `«term_&&&_»,
    `«term_&&_», `«term_*_», `«term_+_», `«term_-_», `«term_/_», `«term_::_», `«term_<_»,
    `«term_==_», `«term_=_», `«term_>_», `«term_^_», `«term_||_», `«term_×_», `«term_↔_»,
    `«term_∈_», `«term_∉_», `«term_∧_», `«term_∨_», `«term_≠_», `«term_≤_», `«term_≥_»,
    `«term{_}», `«term{}», `«term∃_,_», `«term¬_», `«term-_», `«term_∣_», `«term_++_», `«term_∘_»,
    `«term_<<<_», `«term_>>>_», `«term_^^^_», `«term_|||_», `BitVec.«term__#__»,
    `«term__[_]», `«term__[_]_?», `«term__[_]_!», `«term_|>_», `«term_<|_», `«term{_:_//_}»,
    `termDepIfThenElse, `termIfLet, `Lean.binderIdent, `Lean.«binderPred∈_», `Lean.«binderPred<_»,
    `Lean.«binderPred≤_», `Lean.«term∃__,_», `Lean.cdot,
    `Lean.calc, `Lean.calcTactic, `Lean.calcSteps, `Lean.calcFirstStep, `Lean.calcStep,
    `Lean.cdotTk, `Lean.explicitBinders, `Lean.«term∀__,_», `Lean.unbracketedExplicitBinders,
    `token.«⊢», `Lean.Parser.Termination.suffix, `Lean.Parser.Termination.terminationBy,
    `Lean.Parser.Termination.decreasingBy] ++
   [`abbrev, `ctor, `declId, `declModifiers, `declSig, `declValEqns, `declValSimple,
    `declaration, `definition, `derivingClass, `docComment, `end, `eoi, `example, `in,
    `inductive, `instance, `moduleDoc, `namespace, `open, `openSimple, `optDeclSig, `optDeriving, `private,
    `section, `sectionHeader, `universe, `variable,
    `structFields, `structSimpleBinder, `structure, `structureTk, `theorem].map (`Lean.Parser.Command ++ ·) ++
   [`anonymousCtor, `app, `arrow, `attrKind, `basicFun, `binderDefault, `byTactic, `byTactic',
    `cdot, `do, `doBreak, `doExpr, `doFor, `doForDecl, `doIdDecl, `doIf, `doIfProp, `doLet,
    `doLetArrow, `doLetElse, `doMatch, `doPatDecl, `doReassign, `doRepeat, `doReturn,
    `doSeqIndent, `doSeqItem, `dotIdent, `explicit, `explicitBinder, `forall, `fromTerm, `fun,
    `have, `hole, `hygienicLParen, `implicitBinder, `instBinder, `let, `letConfig, `letDecl, `letId, `letIdDecl,
    `letEqnsDecl, `letrec, `letRecDecl, `letRecDecls, `whereDecls, `pipeProj, `nofun, `nomatch,
    `suffices, `sufficesDecl,
    `letIdDeclNoBinders, `letPatDecl, `match, `matchAlt, `matchAlts, `matchAltsWhereDecls,
    `matchDiscr, `namedArgument, `nestedAction, `optEllipsis, `paren, `proj, `prop, `show,
    `structInst, `structInstField, `structInstFieldDef, `structInstFields, `structInstLVal,
    `subst, `syntheticHole, `tuple, `type, `typeAscription, `typeSpec].map (`Lean.Parser.Term ++ ·) ++
   [`acRfl, `allGoals, `anyGoals, `apply, `assumption, `case, `caseArg, `cases, `change, `clear,
    `congr, `constructor, `contradiction, `decide, `dsimp,
    `elimTarget, `exact, `first, `generalize, `generalizeArg, `grind, `induction, `inductionAlt,
    `inductionAltLHS, `inductionAlts, `intro, `location, `locationHyp, `locationType,
    `locationWildcard, `obtain, `omega, `optConfig, `paren, `rcases, `rcasesPatLo, `rcasesPatMed,
    `injection, `left, `right, `refine, `renameI, `repeat', `revert, `rewriteSeq, `rintro,
    `rwRule, `rwRuleSeq, `rwSeq, `show, `simp, `simpAll, `specialize,
    `tacticExfalso, `tacticSuffices_, `«tacticExists_,,», `«tacticNext_=>_», `«tacticNomatch_,,»,
    `simpArgs, `simpLemma, `simpPre, `simpa, `simpaArgsRest, `split, `subst, `tacticHave__,
    `tacticInfer_instance, `tacticLet__, `tacticRepeat_, `tacticRfl, `tacticSeq,
    `tacticSeq1Indented, `tacticTrivial, `tacticTry_, `«tactic_<;>_», `unfold, `rcasesPat.ignore,
    `rcasesPat.one, `rcasesPat.tuple, `rintroPat.one].map (`Lean.Parser.Tactic ++ ·)

private def projectName (file n : Name) : Bool :=
  (`Plasm).isPrefixOf n || (!(`Plasm).isPrefixOf file && (`HotSwap).isPrefixOf n)

private partial def checkSyntax (file : Name) (stx : Syntax) (parent := Name.anonymous) : IO Unit := do
  if stx.isAtom then return
  if stx.isIdent then
    let id := stx.getId
    -- Reserve the compiler's entire internal namespace, including escaped
    -- spellings. An unused parameter such as (_count : Nat) is a local binder.
    if id.isInternal && (!id.isAtomic || [`Lean.Parser.Command.declId, `Lean.Parser.Command.namespace,
        `Lean.Parser.Command.ctor, `Lean.Parser.Command.structSimpleBinder, `Lean.Parser.Term.letId].contains parent) then
      throw <| IO.userError s!"reserved identifier {id}"
    for component in id.components do
      if [`_root_, `_unsafe_rec, `sorryAx, `by_elab].contains component then
        throw <| IO.userError s!"reserved identifier {id}"
    return
  let kind := stx.getKind
  unless forms.contains kind do
    throw <| IO.userError s!"unapproved syntax {kind}"
  -- Section modifiers are optional tokens, with no separate syntax kind.
  if kind == `Lean.Parser.Command.sectionHeader && !stx.getArgs.all Syntax.isNone then
    throw <| IO.userError "unapproved section modifier"
  if kind == `Lean.Parser.Command.namespace && !projectName file stx[1].getId then
    throw <| IO.userError s!"unexpected namespace {stx[1].getId}"
  -- Opening a library namespace can activate scoped grammar and instances
  -- absent from this fixed parsing environment, even for a single command.
  if kind == `Lean.Parser.Command.openSimple then
    for id in stx[0].getArgs do
      unless projectName file id.getId do
        throw <| IO.userError s!"unapproved open {id.getId}"
  if kind == `Lean.Parser.Command.instance then
    -- No local or scoped instances, priorities or overrides of core classes.
    -- The result type follows the binders in declSig. Check the actual
    -- instance entry and the predicate's defining module in Check.lean.
    let cls := stx[4][1][1][0].getId
    unless stx[0][0].isNone && stx[2].isNone && cls == `Decidable do
      throw <| IO.userError s!"unapproved instance {cls}"
  if kind == `Lean.Parser.Command.derivingClass then
    unless stx[0].isNone && [`Repr, `DecidableEq].contains stx[1].getId do
      throw <| IO.userError s!"unapproved deriving class {stx[1].getId}"
  for child in stx.getArgs do checkSyntax file child kind

private def moduleName (path : System.FilePath) : Name :=
  ((path.withExtension "").components.dropWhile (· == "hotswap")).foldl Name.mkStr Name.anonymous

private def checkFile (env : Environment) (files : NameSet) (path : System.FilePath) : IO Unit := do
  let ctx := Parser.mkInputContext (← IO.FS.readFile path) path.toString
  let file := moduleName path
  let (header, start, messages) ← Parser.parseHeader ctx
  if messages.hasUnreported then
    messages.forM fun msg => msg.toString >>= IO.eprintln
    throw <| IO.userError "expected ordinary import header"
  let `(Lean.Parser.Module.header| $[module%$moduleTk?]? $[prelude%$preludeTk?]? $importsStx*) := header
    | throw <| IO.userError "expected ordinary import header"
  if moduleTk?.isSome || preludeTk?.isSome then throw <| IO.userError "expected ordinary import header"
  for imp in importsStx do
    let `(Lean.Parser.Module.import| import $id) := imp
      | throw <| IO.userError "expected plain import"
    let n := id.getId
    unless n == `Std || (projectName file n && files.contains n) do
      throw <| IO.userError s!"unapproved import {n}"
  let mut state := start
  repeat
    let (cmd, next, errors) := Parser.parseCommand ctx { env, options := {} } state {}
    if errors.hasUnreported then
      errors.forM fun msg => msg.toString >>= IO.eprintln
      throw <| IO.userError "invalid syntax in the Std grammar"
    try checkSyntax file cmd
    catch e =>
      let line := (ctx.fileMap.toPosition (cmd.getPos?.getD state.pos)).line
      throw <| IO.userError s!"line {line}, {e}"
    if cmd.isOfKind `Lean.Parser.Command.eoi then break
    state := next

unsafe def main (paths : List String) : IO UInt32 := do
  if paths.isEmpty then throw <| IO.userError "empty source list"
  unless Lean.versionString == "4.35.0" && Lean.githash == "eb6cafb7290e8bd5f2937522d8d804f58f02bafc" do
    throw <| IO.userError s!"unexpected Lean toolchain {Lean.versionString} {Lean.githash}"
  enableInitializersExecution
  initSearchPath (← findSysroot)
  let env ← importModules #[{module := `Std}] {} (loadExts := true)
  let files := NameSet.ofList (paths.map fun p => moduleName ⟨p⟩)
  let mut result := 0
  for path in paths do
    try checkFile env files path
    catch e =>
      IO.eprintln s!"{path} {e}"
      result := 1
  return result
