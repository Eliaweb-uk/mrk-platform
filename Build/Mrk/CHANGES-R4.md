# MRK Platform (DNN) 10.4.1.4 · R4

2026-11-28 · Eliaweb

## Fix: module Settings page (CS1061)
- Every earlier MRK package (10.4.1 to R3 10.4.1.3) shipped the Persian-calendar `admin/Modules/Modulesettings.ascx`, which calls the server handler `ValidateModuleDates`, while `bin/DotNetNuke.Website.dll` was built from source without that handler. Opening **Settings** from any module's menu failed with `CS1061: 'admin_modules_modulesettings_ascx' does not contain a definition for 'ValidateModuleDates'`.
- `Modulesettings.ascx.cs` now contains `ValidateModuleDates` (dates must be `yyyy-MM-dd` in the invariant culture and the end date must follow the start date). The packaged DLL and the packaged control match again.
- Sites already on R3 can upgrade with `_PanelUpdate.zip` or apply `_ManualHotfix.zip`. The one-file emergency hotfix (the control without `OnServerValidate`) also keeps working with the R4 DLL.

## QA
- New probe `verify-modulesettings.aspx` (local requests only), called by `verify-install.ps1` after install and after upgrade. It compiles `admin/Modules/Modulesettings.ascx` against the deployed DLL and checks the handler exists.
