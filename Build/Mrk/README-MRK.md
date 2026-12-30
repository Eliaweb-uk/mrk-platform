# MRK Platform (DNN)

Built on DNN and developed by Eliaweb.

This edition tracks DNN Platform **10.5.0**. The Eliaweb revision is **R1**. The CLR assembly identity is `10.5.0.0`. The four-part file version `10.5.0.1` identifies the maintenance build. [Upstream release](https://github.com/dnnsoftware/Dnn.Platform/releases/tag/v10.5.0) · [Pinned source](https://github.com/dnnsoftware/Dnn.Platform/tree/b1fc1482df48d77656b798a54f62147dc9511c22)

## Installation and upgrades

The Persian operator guide covers new installations, existing sites, verification, language packs and rollback. [راهنمای نصب و ارتقا](<Artifacts-MRK/راهنمای نصب و ارتقا.html>)

| Package suffix | Use |
| --- | --- |
| `_Install.zip` | Extract to an empty IIS application and install against an empty database. |
| `_PanelUpdate.zip` | Only for a site that already runs 10.5.0: install through Settings → Extensions → Install Extension as a superuser. This system library uses DNN’s native assembly repair support. |
| `_CoreUpgrade.zip` | Recommended from 10.4.1 (MRK or DNN): Settings → Servers → Upgrades, then the upgrade wizard. |
| `_Upgrade.zip` | Take the application offline, back up its files and database, and merge the ZIP contents into the application root. Run `Install\Update-WebConfig.ps1`, which points the old `web.config` at the new library versions. Open the upgrade wizard when the site comes online. |
| `_ManualHotfix.zip` | Apply the maintenance files explicitly when a previous revision’s assembly installer retains an old DLL. |
| `MRK_Language_<culture>_10.5.0.1.zip` | Install a specific language from Settings → Extensions. |

## Sources and packaging

`DNN Platform` contains the runtime, installer and Aperture skin. `Dnn.AdminExperience` contains Persona Bar and Edit Bar sources. `Localization/MRK-10.4.1.2` contains the localized interface and both starter templates. The private translation tools run at build time. The public website needs the generated resource files only.

Build the DNN .NET Framework 4.8 projects in Release configuration using the SDK and dependencies specified by this source revision. Rebuild the WebControls, Website and Persona Bar Extensions projects before packaging. The packaging scripts use PowerShell 7 and Python 3. They combine the built assemblies with the pinned upstream distribution and the Eliaweb package overlays. Put the official DNN 10.5.0 Install and Upgrade ZIPs in `_upstream`; their SHA-256 values are checked against `upstream.json`. `Build/Mrk/Overlay` holds the Eliaweb files that have no other source in this repository.

```powershell
./Build/Mrk/Build-MrkPackages.ps1
./Build/Mrk/Build-MrkManualHotfix.ps1
```

`Build/Mrk/upstream.json` records the baseline and revision. For a future DNN release, compare its tagged source with the pinned commit, port the Eliaweb changes, refresh the catalog against the installed upstream extensions and verify every selected culture. The install and upgrade tests exercise IIS Express, SQL Server LocalDB and Edge. Confirm the core file version after a panel upgrade and compare anonymous-page Lighthouse runs under the same settings.

The upstream licence, third-party notices and notices accompanying the Persian resources apply to the respective components. [DNN licence](LICENSE) · [Third-party notices](NOTICE.md)

