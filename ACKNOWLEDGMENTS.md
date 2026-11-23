# Acknowledgments

RAD Library AI Spec-Kit is derived from **Delphi Library AI Spec-Kit**
(`delphi-library-expert`) at commit
`b9795465c997ea841a8b319a9931256a7f35bd5c`, preserving its MIT license and
its upstream attributions.

The kit names UniDAC, DevExpress, TMS, FastReport, JEDI JCL/JVCL and mORMot2
only as optional interoperability targets. Their trademarks, licenses and
source remain with their respective owners; no proprietary vendor content is
redistributed.

## Library source (`src/`)

The code under `src/` is imported from **Rad Core | Enterprise Delphi
Framework**, a separately maintained working repository. This kit's own
rules — `help.*` unit naming, `TRAD` component prefixing, the
isolated-vendors stance — were originally
modeled on that project's real, in-production conventions before being
formalized here. Ownership and any further changes to the working
repository remain independent of this kit.

## Third-party source in `src/vendor/`

- `src/vendor/ArrayHelper.pas` — ArrayHelper 1.3, Copyright (c) 2017 Willi Commer. The file header says only
  "Licence GNU"; which GNU license (GPL or LGPL) is unverified. Committed on the owner's decision (2026-11-23)
  because `Entegre.Banka` uses it; confirm the license before distributing a binary built with it.

- `src/vendor/restrequest4d/` — RESTRequest4Delphi, Copyright (c) 2018 HashLoad, MIT (`LICENSE` in that folder).
  Seven units of the default Delphi client path, copied unchanged from upstream commit `6f42c43` (2026-11-02);
  the Indy, Synapse, ICS, NetHTTP and FPC adapters are not copied. Used by the e-Belge HTTP transport
  (`docs/specs/e-belge/faz4-provider.md` Section 3).
