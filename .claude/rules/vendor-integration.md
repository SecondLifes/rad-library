---
trigger: model_decision
description: "Vendor Integration"
---

# Vendor Integration

## Placement is a choice, not a rule (user decision 2026-11-20)

A unit goes in whichever folder fits it best. There is no layer rule that keeps
vendor code out of `src/core/` or forces it under `src/vendor/`:

- `src/core/` already holds DevExpress (`help.Dev`, `help.dev.skin`), UniDAC
  (`Help.uni`) and TMS (`rad.tms`) units. That is not a defect. Do not move them
  to satisfy a layer rule, and do not report them as a finding.
- `src/vendor/tms/` holds the script system because it has its own packages
  (`RadScriptTms`, `RadScriptTmsDesign`), not because a rule demands it.
- What a unit `uses` decides which package can contain it. That is a compiler
  fact, not a placement rule: check it when adding a unit to a package.

## What the packages really require

**mORMot2 is a base dependency.** Serialization, RTTI, crypto and the OS
primitives come from it. There is no dependency-free build of this library and
there is not meant to be one.

**RadKon is not vendor-free either.** `src/packages/RadKon.dpk` requires
DevExpress, UniDAC, JCL/JVCL, TMS VCL UI Pack, Dext and SVGIconImageList. A host
that installs RadKon needs all of them. Do not describe these as optional.

> **Corrected claim.** This file, `library-packaging.md`, `AGENTS.md`, the four
> identity files, the READMEs and six skills used to say first that "the core is
> dependency-free", then that "the core depends on the RTL and mORMot2 only and
> every other vendor is isolated under `src/vendor/`". Neither was true of the
> shipped code (see the units above), and both taught the next session either
> to move working code to obey the rule or to ignore the rules generally. The
> user settled it on 2026-11-20: placement is free.

## Rules for every vendor

- Keep runtime and design-time packages separate where components are installed
  into the IDE.
- Preserve vendor exception causes and document thread-safety limits.
- Do not redistribute proprietary source, binaries, credentials or license
  material.
- State the exact installed version and compiler used when testing vendor code.
- JEDI remains conditional until compiled with Delphi 13+ on the user's
  machine. Documentation compatibility is not runtime verification.

## Rules for mORMot2

Being a base dependency buys directness, not trust. The same verification
discipline applies, and more sharply, because a core unit's bug reaches
everything above it:

- Pin or record the exact revision; never rely on an unqualified "latest".
- Read `.agents/skills/mormot2-integration/references/verified-api-traps.md`
  before using an unfamiliar API, and add to it whenever a probe uncovers
  another trap. Several mORMot APIs compile cleanly and fail silently — one
  of them would have shipped a documented tamper-detection guarantee that the
  code did not provide.
- `mormot.crypt.*` additionally needs the separately-downloaded `static/`
  binaries; see that same reference.

<!-- AUTO-GENERATED from .agents/rules/vendor-integration.md — do not hand-edit, regenerate via `pwsh tools/generate-ai-configs.ps1` -->
