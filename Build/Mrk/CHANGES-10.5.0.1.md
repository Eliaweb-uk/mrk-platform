# MRK Platform 10.5.0.1 (R1 on DNN 10.5.0)

This is DNN Platform 10.5.0 (commit `b1fc1482`) with every Eliaweb change of MRK Platform 10.4.1.8 kept. All fixes and features of DNN 10.5.0 are in it. The full upstream list is in the [DNN 10.5.0 release notes](https://github.com/dnnsoftware/Dnn.Platform/releases/tag/v10.5.0).

## From DNN 10.5.0
- Image handler: the requested file is resolved once and must really be inside the allowed folders.
- API tokens of deleted or locked users no longer work.
- The script filter (`InputFilter`) now finds event attributes such as `onclick`; before, those patterns never matched.
- Safer private messages, editor image processing and theme settings.
- Users can be added to and removed from portals in the Persona Bar; links can open a Persona Bar page directly (`?personabar=ID`); log files can be downloaded; the time zone list can be searched; module start and end dates can have a time; the Google Tag Manager connector accepts more kinds of ids.

## Changed for this release
- **Module dates.** The Persian calendar has hour and minute, and the server check accepts date with time. The value is read the same way in every site language.
- **Google tags and consent.** `AW-` and `DC-` ids wait for marketing consent, `G-` ids for analytics consent, `GT-` and `GTM-` ids for either.
- **Mail links.** In about 20 languages an old machine translation had broken the links of the password mails, and 15 languages had the old address of the verification link. Both are corrected.
- **Texts.** The new and changed texts of 10.5.0 are translated in the language packs.
- **Upgrade from 10.4.1.** Every upgrade route now switches on Argon2id passwords and switches off the anonymous id cookie. Before, the file upgrade (`Upgrade.zip`) did not.
- **Settings of a cached module** (fault in DNN 10.4.1 and 10.5.0). With output caching on, a module's settings page could show the cached content of the module instead of the settings. It now always shows the settings.
- **"See logs" in the upgrade wizard** (fault in DNN 10.4.1 and 10.5.0). The wizard looked for the log under a wrong file name on days and months below 10. It now uses the same name as the installer. When the site restarts at the end of the upgrade, the wizard can still answer "No Installation Log"; the file `InstallerLog<date>.resources` is in `Portals/_default/Logs`.
- **Packages** are built from the official 10.5.0 packages plus the files in `Build/Mrk/Overlay`. The old seed packages are no longer used.

## Upgrading
1. Back up the files and the database.
2. From 10.4.1 (DNN or MRK): *Settings > Servers > Upgrades*, upload `CoreUpgrade.zip`, start it, and finish the upgrade wizard as superuser. This is the recommended way.
   By hand with `Upgrade.zip`: stop the site, copy the files over it, run `powershell -ExecutionPolicy Bypass -File Install\Update-WebConfig.ps1`, start the site and open `/Install/UpgradeWizard.aspx`. Without the script the site answers "Could not load file or assembly", because the old `web.config` still points at older library versions. The official DNN package has the same gap.
3. `PanelUpdate.zip` is only for sites that already run 10.5.0.
