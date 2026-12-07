---
description: "Delphi Object Pascal conventions — naming, style, formatting"
globs: ["**/*.pas", "**/*.dpr", "**/*.dpk"]
alwaysApply: true
---

# Delphi Conventions — Rules

## Nomenclatura

- **PascalCase** for all identifiers
- Reserved words in **lowercase** (`begin`, `end`, `if`, `nil`, `string`)
- Prefixes: `T` (classes), `I` (interfaces), `E` (exceptions), `F` (private fields), `A` (parameters), `L` (local variables)
- General units use clear English dotted names. Helper units begin with
  `help.` as required by `helper-patterns.md`.
- Reusable component classes begin with `TRAD`.

## Formatting

- Indentation: 2 spaces
- Limit: 120 characters per line
- `begin` on the same line for `if`/`for`/`while` blocks
- `begin` on new line for method body

## Unit Mandatory Sections

```pascal
unit Nome;
interface
uses { ... };
type { Enums → Interfaces → Classes }
implementation
uses { imports extras };
{ Implementação agrupada por classe }
end.
```

## Documentation

- XMLDoc for public methods and properties: one short line, not a paragraph.
- Comments, XMLDoc and code identifiers default to English.
- Do not comment self-explanatory code.
- Keep comments short, simple and meaningful: say the WHY in a line or two.
  History, measurements and design essays belong in CHANGELOG, the commit
  message or a test, not in the code. A unit header is a few lines at most.

## Memory Management

- `try/finally` with `Free` for temporary objects
- Interfaces for automatic reference counting
- Local variables with prefix `L`
- Owner pattern for visual components

## RTTI blind spots (verified by execution, Delphi 37.0 / Athens)

Any RTTI-driven code — generators, serializers, ORM mapping, DI containers,
property inspectors — must account for these. All three were confirmed by
compiling and running probe programs, not by reading documentation.

**1. Enumerations with explicitly assigned values produce no RTTI at all.**

```pascal
TAESKeyLength = (kl128 = 128, kl192 = 192, kl256 = 256);   // no RTTI
TKeyLength    = (kl128, kl192, kl256);                     // has RTTI
```

The compiler *accepts* a `published` property of such a type but emits no RTTI
record for it. At runtime the property is invisible to `GetDeclaredProperties`,
`GetProperties` **and** the legacy `TypInfo.GetPropList`. There is no exception —
it is silently absent. Prefer contiguous enumerations for any type that reaches a
published property, a serialized field, or an RTTI-driven mapping. When a
third-party type cannot be changed (e.g. TMS `TAESKeyLength`, `THashSize`), the
only recovery is to parse the declaring `.pas` source and reconcile it against
what RTTI reports.

**2. The same blindness corrupts method signatures, silently.**

- A method taking a parameter of an RTTI-less type reports an **empty parameter
  list** — generated pass-through code fails to compile (E2035).
- A function returning an RTTI-less type reports `MethodKind = mkProcedure` with
  `ReturnType = nil` — generated code compiles and silently discards the result.

**3. `TRttiParameter.ParamType` is `nil` for untyped parameters** (`var Buf`), and
open-array parameters carry `pfArray` with `ParamType` naming the *element* type.
Dereferencing `ParamType.Name` without a nil check is an access violation; ignoring
`pfArray` produces a wrong signature that still compiles. Dynamic arrays do **not**
set `pfArray`, so the two are distinguishable.

Also: `TRttiType.QualifiedName` raises `ENonPublicType` for types not declared in a
unit's interface section (e.g. inside a `.dpr` or an `implementation` block). Guard it.
A generic instance raises it too, wherever it is declared: take its unit from
`TClass.UnitName`. `IsPublicType` is no use for visibility: it is `False` for such an
instance and `True` for a `private` nested type, which still fails with E2361 when
named from outside.

**Reading Delphi source as text.** Stripping comments also strips directives, so both
branches of every `{$IF}` get read. RTL and VCL sources keep .NET-era
`{$IF DEFINED(CLR)}` blocks, and `{$ELSEIF}` chains need a "branch already taken" state:
reading them produced members that do not exist (`TControl.Color`, `TBitmap.ImageFormat`,
`TThread.Policy`). A `TX = class;` forward declaration also matches a naive header
search, and it precedes the real class in `System.Classes`, `Vcl.Forms` and others.
For units in a `uses` list there is an exact answer: a loaded class has every unit of its
active branch linked, so `GetPackageInfo` over `EnumModules` filters out the rest.

**Walking `BaseType` to collect members.** RTTI lists a hidden member as if it were
reachable. A name declared in a descendant hides every ancestor member of that name,
across kinds: a method hides overloads, and a property and a method hide each other
(`TRadConnection.InTransaction` failed with E2250). RTTI does not expose the `overload`
directive, so take each name from the most derived class that declares it.

## Unit name qualification in generated `uses`

`Classes` and `System.Classes` are the **same unit** (unit scope names). Emitting
both in one `uses` clause is `E2004 Identifier redeclared`. RTTI reports the
qualified form while legacy/vendor sources declare the bare form, so any tool that
merges the two lists must treat them as duplicates. Applies to the standard RTL
roots (`System`, `Winapi`, `Vcl`, `Data`, `Xml`, `Web`, `Soap`, `FMX`, `REST`, ...);
do not collapse arbitrary `Foo.Bar` / `Bar` pairs, which may be genuinely different.

## Block comments that quote code (verified by compilation)

Neither Delphi block-comment form nests, and each ends at its first closing
delimiter. A comment quoting JSON, DFM or Pascal therefore closes early, and the
failure is confusing: `E2029 'INTERFACE' expected` on the following line, then
`E2038 Illegal character in input file`.

- **Brace form** — a `}` anywhere in the sample ends the comment. A JSON example
  such as `{"name":"Ahmet"}` is enough.
- **Star-paren form** — writing the closing star-paren sequence literally inside
  the text ends the comment, *including* when the text is documenting the
  delimiters themselves.

Both were hit and reproduced in this kit. Rules: prefer the star-paren form for
any comment containing a code sample, and never write either closing delimiter
literally inside a comment — describe the delimiters in words instead.

## Window procedures: three traps, all measured on Win32 + Win64

Reconstructing a window procedure by hand — a common move when a VCL field you
need is `private` — fails in three independent ways. All three were measured by
running a probe against a live MDI form, not read from documentation.

**1. `GetWindowLong` truncates the pointer on Win64.** It returns `Longint`.
Measured on the same window: `GetWindowLongPtr` gave `$21777E40F06`,
`GetWindowLong` gave `$77E40F06` — the top 32 bits were silently lost. Calling
that value as a procedure jumps to an invalid address. Win32 shows no
difference, so the bug hides until a 64-bit build. Always `GetWindowLongPtr` /
`SetWindowLongPtr` for `GWL_WNDPROC`, and hold the result in `NativeInt`, never
`Longint`/`DWORD`.

**2. Reading `GWL_WNDPROC` after the VCL has subclassed returns the VCL hook,
not the original.** Measured on an MDI client window: the value at
`GetWindowLongPtr(ClientHandle, GWL_WNDPROC)` sat in the application's own
address space, while `GetClassLongPtr(ClientHandle, GCL_WNDPROC)` — the real
`MDICLIENT` class procedure — sat in `user32`. Feeding the first to
`CallWindowProc` re-enters the hook. Anything the VCL captured *before*
subclassing (`FDefClientProc` and friends) cannot be recovered this way; call
`inherited` and let the VCL use its own saved pointer.

**3. A form's handle is not its client area's handle.** `Self.Handle` and
`ClientHandle` returned different procedures on both platforms. Passing one
window's procedure together with another window's handle compiles, runs, and
dispatches the wrong code against the wrong window.

**Consuming a message can be load-bearing.** Not calling `inherited` looks like
an oversight and is sometimes the only thing preventing a feedback loop: the
default handler re-applies the state the override just cleared, the resulting
`SWP_FRAMECHANGED` regenerates the message, and it never settles. Measured in
this kit at 796,240 handler entries in 30 seconds at 100% CPU. Before "fixing" a
missing `inherited`, check whether the default handler writes back the state
being changed — and when the omission is deliberate, say so in a comment with
the measurement, or the next reader will fix it again.

## `TBytes` to a string: copy, never cast (measured on Win32 + Win64)

`UTF8String(LBytes)` (likewise `RawByteString`, `AnsiString`) compiles without a warning and is a hard
cast, not a conversion: the string reads its length from the dynamic array's header. On Win32 both
lengths are 32-bit at offset -4, so it works by accident. On Win64 the array length is 64-bit at -8
and the string reads the upper half at -4, which is 0: the string is empty. Measured in the e-Belge
reading test: all 38 sample tests passed on Win32 and failed on Win64 with OmniXML's "XML document
must have a top level element". Copy instead:

```pascal
SetLength(LXml, Length(LBytes));
if Length(LBytes) > 0 then
  Move(LBytes[0], LXml[1], Length(LBytes));
```

## `class var` opens a block: give it its own section (measured)

`class var` is not a per-line modifier. Every field declared after it in the same visibility
section is a class variable too, until the next visibility keyword, a method, a property or `var`:

```pascal
private
  class var FRegistry: TDictionary<string, TProviderClass>;
  FLock: TCriticalSection;   // ALSO a class var: one lock for every instance
```

It compiles without a warning. Measured in the e-Belge provider (Faz 5): two providers shared one
`FLock`; the first destructor freed the second one's lock, the second destructor freed it again
(`EInvalidPointer`), and the first lock leaked. Put class vars in a section of their own:

```pascal
private
  class var FRegistry: TDictionary<string, TProviderClass>;
private
  FLock: TCriticalSection;
```

## Set constructors stop at 255 (verified by compilation)

A set's element ordinal must fit in `0..255`, so an `in [...]` test against
anything larger is a compile error, not a runtime surprise:

```pascal
if not (AKeySizeBits in [128, 192, 256]) then   // E1012 — 256 is out of range
if (AKeySizeBits <> 128) and (AKeySizeBits <> 192) and
   (AKeySizeBits <> 256) then                   // correct
```

The message is `E1012 Constant expression violates subrange bounds`, preceded
by `W1012` as a warning on the same line, and it points at the whole
expression rather than the offending element — so the cause is not obvious
when the set has several members and only one is over the limit.

This has now been hit twice in this kit: once on a `$0100` variant-type
constant, once on an AES key-size check. Any `in [...]` over numeric
constants, bit masks or type codes needs a glance at whether every member is
under 256; the moment one is not, rewrite as explicit comparisons or a
`case` statement.

## An identifier shadows a same-named routine, case-insensitively

Delphi identifiers are case-insensitive, so a local variable `c` hides a
unit-level procedure `C` for the whole scope. The call site still looks
correct, and the compiler reports the *consequence*, not the cause:

```
E2066 Missing operator or semicolon
E2014 Statement expected, but expression of type 'RawByteString' found
```

Reading that message it is easy to hunt for a missing semicolon that is not
there. When an error like this lands on a line whose syntax is plainly fine,
check whether one of its identifiers is also declared locally under a
different case. Single-letter locals (`c`, `i`, `s`) next to single-letter
helpers are the usual pairing — give one of the two a longer name.

## Exposing a record-typed lock or state: pointer, never value (measured)

A property that hands out a **record** — a lock, a counter, any mutable state —
must return `P<Record>`, not the record. Three shapes were compiled and run on
Delphi 37.0 Win32, each calling a mutating method three times:

| Property shape | Real field after 3 calls |
|---|---|
| `read GetRecByValue` (getter returns the record) | **0** |
| `read FField` (read specifier is the field itself) | 3 |
| `read GetPtr` (getter returns `P<Record>`) | 3 |

The value-returning getter mutates a temporary that dies at end of statement.
It compiles, runs, emits no warning and protects nothing — for a lock that
means every "guarded" section runs unguarded. The field-backed form happens to
work because the compiler reaches the field directly, but it breaks the moment
someone writes `L := Obj.Safe;` (measured: the copy's counter advanced, the
original's did not), and it cannot be used at all when the getter must be
virtual — which is exactly what a shared lock needs (see below).

Applies to `TRadLock`/`TRadOSLock` in `rad.core`, and to any record carrying
counters, handles or ownership.

## One data structure, one lock — route it through a virtual getter

When objects in a hierarchy share the *same* underlying data — a child JSON
document that points into its parent's tree, a view over a parent buffer —
giving the child its own lock means two locks guarding one structure, and
writers through parent and child never see each other. Neither compiler nor
test notices; only a race in production does.

`TAbstractLockable` therefore routes every lock method through a **virtual**
`GetLock: PRadLock`. A child overrides it to return the root's lock and holds
an interface reference to the root so the pointer cannot dangle. Anything that
does not share data overrides nothing.

Two regression assertions in this kit exist purely to keep that honest
(`rad_jsonthread` 11 and 14, `rad_jsoncontract` 05): with the override removed,
a writer going through the child stops blocking on the root's held write lock,
and a child of a thread-safe root starts reporting `ThreadSafe = False`. Both
were verified to fail before passing.

## Interfaces: a contract can inherit a lock surface (verified)

`IJson = interface(ILockable)` works and costs the implementer nothing: a class
descending from a base that already implements `ILockable` satisfies the derived
interface without redeclaring a single lock method. A property whose read
specifier is a method of the *ancestor* interface (`property ThreadSafe: Boolean
read IsThreadSafe;`) also compiles. Both were compiled and run before being
relied on.

Prefer this over making callers discover the capability through
`Supports(X, ILockable, ...)` when locking is part of what the type is for —
grouping several calls under one lock is otherwise invisible in the API.

## `Format`: an indexed specifier restarts the sequence (verified by execution)

After an indexed specifier such as `%0:s`, every following *unindexed* `%s`
continues from that index + 1, not from where the sequential count left off:

```pascal
Format('create table %s (... constraint uq_%0:s unique (a), ' +
       'constraint fk foreign key (g) references %s (id))', [T, IdDdl, ..., G]);
//                                           ^ takes argument 1 (IdDdl), not G
```

Measured in this kit: the FK clause received the identity-column DDL instead of
the referenced table name, and `CREATE TABLE` failed on PostgreSQL, SQL Server
and Firebird with three different syntax errors that all pointed at the wrong
place. Once one specifier carries an index, index the ones after it explicitly
(`%16:s`) — or avoid mixing the two forms in one format string.

## Few units: merge small helpers (user rule 2026-11-05)

The user does not want a system spread over many small files. Before adding a unit, and when
reviewing one, merge what can be merged:

- **Into the main class.** A helper used only by one class, small, and with no state or lifetime of
  its own (a picture loader, a colour converter) becomes private methods of that class.
- **Into the main class's unit, as its own class.** When the main class is already large (the view of
  `rad.desktop` is ~2,400 lines), do not grow it further: that breaks the God-class and 20-line rules.
  Put the helper class in the same unit instead.
- **Small helper units of one system into one unit per concern.** Same layer, same dependencies, a
  few hundred lines each: `rad.desktop.paint` + `skin` + `palette` + `picture` became
  `rad.desktop.theme`; `core` + `widgets` + `store` became `rad.desktop.core`.

Keep apart only what has a reason to be apart, and say the reason in the unit header:

- A form, frame or data module: one DFM per unit is a Delphi limit. Merge dialogs as pages of one form
  instead (the palette editor is a page of the look dialog).
- A unit another system uses (`rad.desktop.commands` is also the search's catalogue).
- A package boundary: units that must go in different packages (runtime vs design-time, or a
  package that does not require the vendor the unit uses). Folder alone is no reason: placement is
  free (`vendor-integration.md`).

When merging, watch identifier shadowing: a later unit in `uses` hides an earlier one's names.
Measured here: `dxGDIPlusClasses` (needed for SVG pictures) hid `Winapi.GDIPAPI.FontStyleBold`
with a different type (E2010); the merged unit qualifies the GDI+ constants.

## Library code must survive `{$Q+}` and `{$R+}` hosts (measured)

Hosts such as ERPPlus build with overflow and range checks on. A `Cardinal` expression that
wraps raises `EIntOverflow` there, and an explicit cast around it does not help. A probe compiled
with `{$Q+}` on Delphi 37.0 raised on Win32 and on Win64 for all four of these:

```pascal
Integer(LDue - LNow)            // LDue < LNow: the subtraction itself raises
C := A - B;                     // same
LNow + Cardinal(MaxInt)         // LNow above 2^31
LSeed * 1664525 + 1013904223    // an LCG that relies on wraparound
```

The bug hid twice in this kit because the kit's own tests built without checks: a dithering LCG
failed on every paint, and a widget timer failed on every tick once the due time passed.

- Ticks: use `TThread.GetTickCount64` and compare (`LDue > LNow`); never subtract `GetTickCount` values.
- Intended wraparound: compute in `UInt64` and mask (`Cardinal((UInt64(X) * K + C) and $FFFFFFFF)`).
- Message words: read `Message.LParamHi`/`LParamLo` (and `WParam...`), never `HiWord(Message.LParam)`. A mouse
  `WM_APPCOMMAND` sets bit 15 of the high word, `LParam` is negative on Win32 and passing it to `HiWord(DWORD)`
  raised `ERangeError` in ERPPlus on every mouse back-button press (2026-12-07).
- Tests build with `-$Q+ -$R+` (`src/test/scratch/rad_desktop/build_and_run.bat`), so a library
  test sees what the host sees.
- A VCL test sets `Application.OnException` and asserts nothing was recorded. Otherwise an
  exception in a timer or paint handler opens a dialog and hangs the unattended run.

## Public functions live in static classes

A routine that a unit exposes in its interface section is a `class function` or
`class procedure` of a class named for its subject, marked `static`. Use an
existing class when the routine belongs to it (`TSmartCache.New`), otherwise a
dedicated one:

```pascal
TRadFluent = class abstract
public
  class function GenerateUnit(AClass: TClass; const AOutputPath: string): string; static;
end;
```

- One subject, one class: `rad.utils` holds `TRadFluent` and `TRadDate`. A catch-all
  `TUtils` is a God Class and is rejected.
- Do not repeat the class name in the member: `TRadFluent.GenerateUnit`, not
  `TRadFluent.GenerateFluentUnit`.
- Use the `TRad` prefix, or the vendor alias in a `help.{vendor}` unit (`TDev`,
  `TMormot`). These members take no `_` prefix.
- `static` lets the routine be passed as a plain function; without it that fails
  (E2009). A static member works as a callback and as a typed constant
  (`Cache: function: ISmartCache = TSmartCache.Global`). A `reference to` type accepts
  both forms.
- A class method stays non-static only where `static` breaks it. Compiled with
  Delphi 37.0 (Win32) on 2026-11-02:

  | Case | With `static` |
  |---|---|
  | Uses `Self` (metaclass dispatch) | E2003 |
  | Is `virtual` | E2376 |
  | Is assigned to an `of object` event such as `TNotifyEvent` | E2009 |

- `class abstract` states intent only: `TX.Create` still compiles and runs, and
  W1020 appears only when the class has an abstract method. A class of such routines
  has no instance fields and is never instantiated; `class var` is for state it
  really needs (a facade's setup handle).
- Avoid a member name that hides what its body calls: inside the class it wins over
  `System.Classes.RegisterClasses` or `System.New`.
- If the routine extends one type, prefer a class or record helper
  (`helper-patterns.md`).
- A public class must be declared in the interface section: a factory for a class
  private to the implementation needs its own class (`TRadCmds.New`, not `TCmds.New`).

Exceptions:

- `procedure Register`: the IDE requires this name as a plain routine.
- Routines private to the implementation section.
- Deprecated wrappers: a renamed public routine stays as a plain function marked
  `deprecated 'Use TX.Y'` for one minor release (`library-packaging.md`).

## Prohibitions

- ❌ `with` statement
- ❌ Global variables
- ❌ Generic Catch (`except on E: Exception`) in business/domain code — allowed only at top-level boundaries (thread roots, request handlers, application-level last-resort handlers) where it must log and re-raise or translate, never swallow
- ❌ Magic numbers — use constants
- ❌ Hardcoded strings — use `resourcestring` or constants
- ❌ Methods > 20 lines

<!-- AUTO-GENERATED from .agents/rules/delphi-conventions.md — do not hand-edit, regenerate via `pwsh tools/generate-ai-configs.ps1` -->
