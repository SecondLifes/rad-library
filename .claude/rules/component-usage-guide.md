---
trigger: model_decision
description: "Component Usage Guide (user rule 2026-11-06)"
---

# Component Usage Guide (user rule 2026-11-06)

`docs/kullanim-kilavuzu.md` tells another session how to USE every component and public system of
this library without reading its source: which unit to add, what to drop on the form, the setup call,
the properties and events that matter, and the traps. It is written for AI sessions in this kit and in
host projects (ERPPlus) that consume the library.

## Reading it

- Before using a rad-library component or system, read its section in `docs/kullanim-kilavuzu.md`
  first. Open the source only when the guide does not answer the question, and then fix the guide.
- A host project reaches the file through the kit's path in the `.rad` hub (`settings.json` →
  `kits.rad-library.path`), never through a hardcoded absolute path.

## Writing it — same commit as the code

Any change that adds a component or public system, or changes how one is used, updates its section
in the same commit:

- a new component, entry unit or setup call;
- a published property, event or public method added, renamed or removed;
- a changed default, lifetime/ownership rule or required call order (e.g. "after login").

A change that only touches internals needs no guide edit.

## Section shape

One section per component or system, in Turkish prose with English identifiers:

1. What it is for, in one or two sentences.
2. Unit to add to `uses` (the entry unit if there is one) and the package (RadKon, RadKonD,
   RadScriptTms...).
3. Setup: the DFM steps and the minimal code, using real signatures only.
4. A short table of the members a consumer needs (name, type or signature, default, what it does).
5. Traps: lifetime, threading, call order, what breaks saved data.
6. Link to the spec under `docs/specs/` when there is one.

Rules:

- Copy signatures from the interface section; never write a member from memory. When something
  could not be verified, write `DOĞRULANMADI:` and the reason instead of guessing.
- Keep it a usage guide: no history, no design essays, no measurements. Those live in the spec,
  the CHANGELOG and the tests.
- A removed API leaves a one-line pointer to its replacement for one release, then disappears.

<!-- AUTO-GENERATED from .agents/rules/component-usage-guide.md — do not hand-edit, regenerate via `pwsh tools/generate-ai-configs.ps1` -->
