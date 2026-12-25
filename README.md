# MRK Platform (DNN) · 10.4.1.8 · R8

**MRK Platform** is Eliaweb's free adaptation (fork) of the open-source **[DNN Platform 10.4.1](https://github.com/dnnsoftware/Dnn.Platform/releases/tag/v10.4.1)** content management system. It is DNN 10.4.1 with corrective fixes, full right-to-left (RTL) and Persian (Jalali) calendar support, 28 ready-made interface languages, a redesigned installer and safer defaults for new sites.

MRK Platform is part of a larger project: **continuing the development of DNN under the new name MRK Platform**, as an AI-first base on which Eliaweb builds professional, high-quality systems: learning platforms, CRM, the first smart online stores, a smart theme, smart form and blog builders, and the first AI agent built on DNN, **Eliaweb AI Agent**.

Built on DNN · Licensed by Eliaweb · Developed by Mohsen Amirifakhr and Mohammad Kiani

| | |
| --- | --- |
| Upstream base | DNN Platform `v10.4.1`, commit [`b4e317a`](https://github.com/dnnsoftware/Dnn.Platform/tree/b4e317ad503dac0a6be85bb38ca76a6c42c41df5) |
| Eliaweb revision | **R8** · file version `10.4.1.8` (released 2026-12-25) |
| Assembly identity | `10.4.1.0`, unchanged, so every extension built for DNN 10 loads without changes |
| Platform detection | `Application.Description` = `MRK Platform (DNN)` |
| Runtime | .NET Framework 4.8, IIS, SQL Server (same requirements as DNN 10.4.1) |
| Downloads | [Releases](../../releases): Install, Upgrade, PanelUpdate, CoreUpgrade, ManualHotfix, 27 language packs, source ZIP · [eliaweb.co.uk/mrk-download](https://eliaweb.co.uk/mrk-download) |
| User guide | [About MRK Platform](https://eliaweb.co.uk/about-us/platform) · [MRK Platform courses](https://eliaweb.co.uk/courses) · [What is MRK Platform?](https://eliaweb.co.uk/blog/what-is-mrk-platform-free-dnn-10) |

## Why we made a free adaptation of DNN 10.4.1

DNN is a mature, MIT-licensed .NET CMS, and every Eliaweb product is built on it. Running real client sites on stock DNN 10.4.1 showed gaps that matter to us and to our customers:

1. **Persian and other RTL languages were not first-class.** The admin panel (Persona Bar, Edit Bar), the installer and the default skin were left-to-right only, and the Persian calendar was not used in the admin date pickers.
2. **Multilingual URLs did not fit our sites.** DNN added a culture segment (for example `/en-gb/`) to the default language and created a duplicate alias for it, which hurts SEO and breaks the "default language on the bare domain" rule our sites use.
3. **Defaults for new sites needed work:** WebP uploads blocked, mixed-case URLs, a small upload limit, missing security headers and compression.
4. **Bugs that blocked daily work,** such as the module Settings page error described under R4 below.
5. **An AI-first future needs a stable, owned base.** Our modules and the Eliaweb AI Agent need one platform version that we maintain, test and upgrade ourselves.

Instead of patching each live site by hand, we keep one maintained edition with one version number, one set of install and upgrade packages, and a repeatable build and QA process. The fork stays as close to upstream as possible so that future DNN releases can be ported in the same way (`Build/Mrk/upstream.json` pins the base).

## The MRK Platform ecosystem

MRK Platform itself is free and open source (MIT): anyone can download the source and the ready-built packages from this repository. On top of it Eliaweb develops a family of commercial products. **All products below are licensed** (each site needs a licence from Eliaweb; modules ship with a licence check), and **public demos are coming soon**.

| Product | What it does |
| --- | --- |
| [MRK Platform](https://eliaweb.co.uk/store/list/mrk-platform) | This repository: the free DNN 10.4.1 edition all products run on |
| [Eliaweb AI Agent](https://eliaweb.co.uk/store/list/mrk-agent) | The first AI agent on DNN: runs content, design, SEO and day-to-day business tasks through the modules' own APIs, with approval for risky actions |
| [AI Hub](https://eliaweb.co.uk/store/list/mrk-hub) | Central AI connections (cloud models, local models, bridge, MCP), shared by all modules |
| [Smart Store](https://eliaweb.co.uk/store/list/mrk-store) | Online store with courses and learning (LMS), bookings, digital products, licences and AI help |
| [Smart Skin + Content Builder](https://eliaweb.co.uk/store/list/mrk-skin) | Fast, responsive smart theme with a visual page builder |
| [Smart Blog](https://eliaweb.co.uk/store/list/mrk-blog) | AI-assisted blog builder with SEO, GEO and AEO built in |
| [Form Builder](https://eliaweb.co.uk/store/list/mrk-form-builder) | Smart form builder |
| [Desk (CRM)](https://eliaweb.co.uk/store/list/mrk-desk) | CRM and staff desk |
| [Support](https://eliaweb.co.uk/store/list/mrk-support) | Live chat and support centre |
| [Laundry](https://eliaweb.co.uk/store/list/mrk-laundry) · [Laundry apps](https://eliaweb.co.uk/store/list/mrk-laundry-apps) | Laundry and dry-cleaning system with till, driver and customer apps |
| [MRK Apps](https://eliaweb.co.uk/store/list/mrk-apps) | Windows and Android apps to manage the site |
| [Updates Plan](https://eliaweb.co.uk/store/list/updates-plan) | Ongoing updates for owned licences |

All products: [eliaweb.co.uk/store](https://eliaweb.co.uk/store?category=dnn-modules) · Bundles: [eliaweb.co.uk/store?category=bundles](https://eliaweb.co.uk/store?category=bundles)

### Learning MRK Platform

Free courses at [eliaweb.co.uk/courses](https://eliaweb.co.uk/courses), including:
[Installing MRK Platform](https://eliaweb.co.uk/course?course=mrk-platform-install) ·
[Upgrading](https://eliaweb.co.uk/course?course=mrk-platform-upgrade) ·
[Beginner](https://eliaweb.co.uk/course?course=mrk-platform-beginner) ·
[Essentials](https://eliaweb.co.uk/course?course=mrk-platform-essentials) ·
[Advanced](https://eliaweb.co.uk/course?course=mrk-platform-advanced) ·
[Site settings](https://eliaweb.co.uk/course?course=mrk-platform-settings-site) ·
[Host settings](https://eliaweb.co.uk/course?course=mrk-platform-settings-host) ·
[AI on MRK Platform](https://eliaweb.co.uk/course?course=ai-mrk-platform) ·
[How Eliaweb AI Agent works](https://eliaweb.co.uk/course?course=eliaweb-agent-how-it-works).

### What we do on this platform

- Design and build business websites, online shops, online academies and laundry systems on MRK Platform for UK and international clients.
- Develop the modules above as one connected system: each module works on its own, and with the AI Hub they share AI, data and settings.
- Make every site fast (PageSpeed 90+ on mobile and desktop), multilingual and ready for Google and for AI answers (SEO, GEO, AEO, `llms.txt`).
- Train the Eliaweb AI Agent with rules and knowledge cards so it can run real site work safely.
- Ship upgrades as tested install, upgrade and content packages, and teach owners through the free courses.

### Our final goal

Our goal is that a business owner can run the whole website and much of the business, including pages, products, courses, blog, SEO, customer support, orders and CRM, by talking to an AI agent in plain language, in their own language. The agent works through the platform's own tools, every change is recorded and can be undone, and anything involving money, prices or deletion waits for the owner's approval. MRK Platform is the stable, open base that makes this possible.

## What MRK Platform changes compared with DNN 10.4.1

The commit history keeps the untouched upstream source as the first commit, so comparing the first commit with any later one shows every Eliaweb change.

### E-mail, admin panel and restarts (R7, R8)

- HTML e-mails have one readable text part and one HTML part. Before, the whole HTML code was sent as an extra text part.
- The Prompt help shows its texts instead of text keys, and *Servers > Logs* opens today's log.
- *Extensions*: the "Upgrade?" column stays empty for Eliaweb packages, and nothing about them is sent to the DNN update service.
- After a restart the old copy of the application leaves the memory at once (R7).

Full notes: [`Build/Mrk/CHANGES-R7.md`](Build/Mrk/CHANGES-R7.md) and [`Build/Mrk/CHANGES-R8.md`](Build/Mrk/CHANGES-R8.md).

### Install wizard (R6)

- The Continue button follows the whole form, in whatever order it is filled in.
- Checked boxes stay readable in dark mode, and the password policy no longer covers the user name.

Full notes: [`Build/Mrk/CHANGES-R6.md`](Build/Mrk/CHANGES-R6.md).

### Security, privacy and admin (R5)
- **Argon2id passwords.** New `Mrk.Security.Membership` provider (OWASP settings: 19 MiB, 2 passes). Older SHA hashes are upgraded at the next successful sign-in; password history uses Argon2id too. This is one-way: going back to the stock provider means affected users reset their password.
- **Password policy.** Minimum 8 characters (up to 128, no forced composition rules) and a breached-password check (Have I Been Pwned range API, k-anonymity, fails open). Turn it off with the host setting `MrkBreachedPasswordCheck=False`.
- **Security headers.** HSTS on HTTPS sites, `Permissions-Policy`, and a default Content Security Policy in report-only mode with a built-in report endpoint (`/API/MrkCspReport`, admin alert at most once an hour per violation, no personal data).
- **Cookies.** `Secure` and `SameSite=Lax` over HTTPS; anonymous identification cookie off.
- **Deferred Google tags.** The stock GA4 and GTM connectors now load after the visitor's first interaction or consent, with Consent Mode v2 defaults set to denied.
- **Persona Bar.** A close/show button for the admin bar on every site (kept per user), and an *Eliaweb* menu group that links to the pages where the Hub, Agent, Store dashboard and theme settings modules are placed.

Full notes: [`Build/Mrk/CHANGES-R5.md`](Build/Mrk/CHANGES-R5.md). Live sites should upgrade with the PanelUpdate package, which also switches `web.config` to the new provider.

### Corrective fixes
- **Module Settings error (R4).** Opening *Settings* on any module failed with `CS1061 … ValidateModuleDates`, because the Persian-calendar control and the compiled `DotNetNuke.Website.dll` were out of step. The handler now exists in source (`admin/Modules/Modulesettings.ascx.cs`), validates dates in the invariant culture and checks that the end date follows the start date. A new QA probe compiles the control against the deployed DLL after every install and upgrade.
- **Language URLs (R3).** The language chosen in the installer becomes the site default and keeps the bare domain (no `/en-gb/`). Extra languages get their own prefix such as `/fa-ir` or `/ar-sa`. No duplicate default-culture alias is created, and `EnableUrlLanguage` / `EnableBrowserLanguage` are read per portal again (default off). Sub-site language editions such as `/fa` keep working.
- **Installer template list (R3).** "Blank Website" and "Default Website" were listed once per bundled language (56 entries); each template is now listed once.
- **Persian formats.** Plain Persian day names, 24-hour time and correct long and short Persian date patterns.
- **Persian resource repairs.** Broken Prompt resources were rebuilt as valid XML, Persian characters were normalised, and the new 10.4.1 keys were translated.

### RTL and calendars
- Aperture skin, core CSS, classic controls, Edit Bar, Persona Bar and the admin modules adapted for RTL (fa, ar, he, ur, ps), with direction chosen from the active culture.
- Jalali (Persian) calendar in module settings, page settings and the shared admin date picker. Dates are still stored in Gregorian form, so data stays compatible with DNN. `ar-SA` uses Umm al-Qura and `ps-AF` uses the Persian calendar.
- Vazirmatn (Persian/Arabic) and Inter (Latin) fonts are bundled under the SIL OFL.

### Installer and upgrade wizard
- Redesigned `InstallWizard.aspx` and `UpgradeWizard.aspx` (Eliaweb palette, stepper, progress timeline, dark and light theme, logical CSS for RTL, no horizontal scroll on phones, reduced-motion support). The fonts load only on these two pages.
- Any bundled language can be picked for the installation.

### New-site defaults and hardening
- WebP allowed for hosts and user uploads.
- *Convert URLs to Lowercase* and *page-level sitemap priorities* on by default.
- Max upload size 200 MB (also set in the IIS and ASP.NET request limits).
- `web.config` for new installs adds static and dynamic compression, `X-Content-Type-Options: nosniff` and `Referrer-Policy: strict-origin-when-cross-origin`. Existing sites keep their own `web.config`.
- *Check for Software Upgrades* off for new installs (updates come from Eliaweb packages).

### Branding and packaging
- Eliaweb logo in the Persona Bar, the About panel and the starter templates. The About panel states that this edition is upgraded by Eliaweb and links to [eliaweb.co.uk](https://eliaweb.co.uk/). Upgrades keep each portal's own logo and favicon.
- Release tooling in `Build/Mrk`: package builders, language-pack builder, translation audits and the install, upgrade, language and Lighthouse QA scripts.

## Languages

MRK Platform ships **28 interface languages**: `en-US` (built in) plus 27 language packs.

| Group | Cultures |
| --- | --- |
| Fully tested end to end (install, admin, dates, URLs, Lighthouse 96) | **fa-IR** Persian · **en-GB** English (UK) · **ar-SA** Arabic · en-US |
| Right-to-left | fa-IR, ar-SA, he-IL, ur-PK, ps-AF |
| Other packs | en-AU, cy-GB, de-DE, es-ES, fr-FR, it-IT, nl-NL, pt-PT, da-DK, sv-SE, nb-NO, fi-FI, ru-RU, uk-UA, tr-TR, az-Latn-AZ, uz-Latn-UZ, hi-IN, zh-CN, ja-JP, ko-KR |

Each pack (`MRK_Language_<culture>_10.4.1.8.zip`) installs from *Settings → Extensions*. Persian is the most complete translation. The other packs cover the installer, the starter templates and the main admin interface; packs outside the tested group are ready to use but have had lighter review.

## Packages (see Releases)

| File | Use |
| --- | --- |
| `MRK_Platform_DNN_10.4.1.8_Eliaweb_Install.zip` | New site: extract to an empty IIS application and run the installer against an empty database. |
| `MRK_Platform_DNN_10.4.1.8_Eliaweb_PanelUpdate.zip` | Recommended upgrade for an existing MRK 10.4.1 site: *Settings → Extensions → Install Extension* as superuser. |
| `MRK_Platform_DNN_10.4.1.8_Eliaweb_Upgrade.zip` | Classic file upgrade (DNN 10.x or MRK): take the site offline, back up files and database, merge the ZIP into the site root, then open the upgrade wizard. |
| `MRK_Platform_DNN_10.4.1.8_Eliaweb_CoreUpgrade.zip` | DNN's native *Servers → System Info → Upgrades* format. For R1 sites use PanelUpdate instead. |
| `MRK_Platform_DNN_10.4.1.8_Eliaweb_ManualHotfix.zip` | Maintenance files to apply by hand if an older installer kept an old DLL. |
| `MRK_Language_<culture>_10.4.1.8.zip` | One language pack. |

Always back up the site and database before upgrading. Step-by-step instructions are in the next section.

## Installation and upgrade guide

### Requirements
Windows Server or Windows 10/11 with IIS and ASP.NET (.NET Framework 4.8), plus SQL Server (Express and LocalDB work for testing). The requirements are the same as [DNN 10.4.1](https://github.com/dnnsoftware/Dnn.Platform/releases/tag/v10.4.1). A Plesk or IIS host that runs DNN 10 runs MRK Platform.

### New site
1. Download `MRK_Platform_DNN_10.4.1.8_Eliaweb_Install.zip` from [Releases](../../releases).
2. Create an empty IIS website or application (.NET CLR v4, integrated pipeline) and extract the ZIP into its root folder.
3. Give the application pool identity **Modify** permission on that folder.
4. Create an empty SQL Server database and a SQL login with `db_owner` on it.
5. Open the domain in a browser. The installer starts automatically.
6. Pick the installer language and the **site default language** (any of the 28 languages). This language keeps the bare domain, for example `https://example.com/`.
7. Enter the superuser account, the database connection and the site template: **Default Website** for sample content, **Blank Website** for an empty site.
8. Finish the installer and sign in. Check *Settings → Site Settings → Languages → Site Default*.

### Upgrade an existing MRK Platform site (recommended)
1. Back up **both** the site files and the database at the same time.
2. Sign in as superuser and open *Settings → Extensions → Install Extension*.
3. Upload `MRK_Platform_DNN_10.4.1.8_Eliaweb_PanelUpdate.zip`, check that the package name says MRK Platform R8, read the licence page and finish.
4. Reload the admin panel. In the host file manager, `bin/DotNetNuke.dll` should show file version `10.4.1.8` (some panel pages show only `10.4.1`).

If you uploaded a CoreUpgrade package earlier through *Servers → System Info → Upgrades* and the core still shows an older revision, install the PanelUpdate package from Extensions as above.

### Upgrade by file copy (stock DNN 10.x or MRK, with FTP / IIS access)
1. Back up the site files and database.
2. Stop the site's application pool, or put an `app_offline.htm` file in the site root.
3. Extract `MRK_Platform_DNN_10.4.1.8_Eliaweb_Upgrade.zip` into the site root (next to `web.config`), merging folders and replacing files. Your `web.config` and database are not touched.
4. Start the application pool (or remove `app_offline.htm`) and open `/Install/UpgradeWizard.aspx`. Sign in as superuser if asked and complete the steps.
5. Open the home page in a private window, sign in, save a page change and check your second language.

### Manual hotfix
If a host kept an old DLL after an earlier upgrade (for example the module *Settings* error `CS1061 … ValidateModuleDates`), back up, stop the application pool, extract `MRK_Platform_DNN_10.4.1.8_Eliaweb_ManualHotfix.zip` into the site root, accept the replacements and start the pool again. It does not change `web.config` or page data.

### Add a language
Download `MRK_Language_<culture>_10.4.1.8.zip` (or all of them in `MRK_Language_All_10.4.1.8.zip`), install it from *Settings → Extensions → Install Extension*, then enable it in *Site Settings → Languages*. Extra languages answer on their own prefix, for example `https://example.com/fa-ir/`.

### After any install or upgrade
- Open the site in a private window and check the home page, admin sign-in and saving a page.
- Application errors are in the newest `Portals/_default/Logs/log*.resources` file.
- Old single-language sites whose home page still redirects to `/en-gb/` can run `Artifacts-MRK/Repair-MRK-Home.sql` on their database (after a backup, with the application pool stopped).
- Rollback: restore the matching file and database backups together.

**How to use MRK Platform:** the user guide and free courses are on our website: [MRK Platform guide](https://eliaweb.co.uk/about-us/platform) · [All courses](https://eliaweb.co.uk/courses) · [Beginner](https://eliaweb.co.uk/course?course=mrk-platform-beginner) · [Managing menus](https://eliaweb.co.uk/course?course=mrk-platform-manage-menu) · [Content menu](https://eliaweb.co.uk/course?course=mrk-platform-content-menu) · [Site settings](https://eliaweb.co.uk/course?course=mrk-platform-settings-site) · [Host settings](https://eliaweb.co.uk/course?course=mrk-platform-settings-host).

A Persian version of this guide is in [`Artifacts-MRK`](<Artifacts-MRK/راهنمای نصب و ارتقا.html>), and free courses are at [Installing MRK Platform](https://eliaweb.co.uk/course?course=mrk-platform-install) and [Upgrading MRK Platform](https://eliaweb.co.uk/course?course=mrk-platform-upgrade). More detailed installation tutorials will be added to the [Eliaweb courses page](https://eliaweb.co.uk/courses).

## Repository layout

| Path | Contents |
| --- | --- |
| `DNN Platform/` | Runtime, installer, Aperture skin and website project (with Eliaweb changes) |
| `Dnn.AdminExperience/` | Persona Bar and Edit Bar |
| `Localization/MRK-10.4.1.2/` | Localised interface resources and starter templates for all 27 packs |
| `Build/Mrk/` | MRK packaging, translation and QA tooling; `upstream.json`, `CHANGES-R3.md`, `CHANGES-R4.md`, `CHANGES-R5.md`, `CHANGES-R6.md`, `CHANGES-R7.md`, `CHANGES-R8.md` |
| `Artifacts-MRK/` | QA reports and the operator guide (packages are in Releases, not in git) |
| `10.4.1/` | The original Persian port workspace of 10.4.1 (R1 era), kept for reference |
| `README.upstream.md` | The original DNN README |

## Building

Build the .NET Framework 4.8 projects in Release (Visual Studio 2022+ MSBuild, the SDK in `global.json`, Yarn for the client side), rebuild the WebControls, Website and Persona Bar Extensions projects, then run the packaging scripts with PowerShell 7 and Python 3:

```powershell
./Build/Mrk/Build-MrkPackages.ps1
./Build/Mrk/Build-MrkManualHotfix.ps1
```

Versions are read from `Build/Mrk/upstream.json`. Upstream build notes: [.github/BUILD.md](.github/BUILD.md).

## Acknowledgements

- **The DNN Platform team, the .NET Foundation and all DNN developers and contributors**, for building and maintaining DNN for over two decades and releasing it as open source. MRK Platform exists only because of their work. [dnncommunity.org](https://dnncommunity.org/) · [dnnsoftware/Dnn.Platform](https://github.com/dnnsoftware/Dnn.Platform)
- **Eng. Mohsen Amirifakhr** and **Eng. Mohammad Kiani**, for their work designing and developing MRK Platform: the fixes, RTL and calendar work, installer, language packs, packaging and testing.
- **Eng. Nouraei**, for developing Persian DNN. His Persian edition ([Persian-DnnSoftware](https://github.com/Persian-DnnSoftware/Dnn.Platform/releases/tag/v10.4.0-persian)) helped us develop the software in Persian; code taken from it is marked `START/END Persian-DnnSoftware`.
- The Vazirmatn and Inter font authors (SIL OFL) and jalaali-js (MIT); licences are in the respective folders.

## Licence and copyright

DNN Platform is © .NET Foundation and DNN contributors and is licensed under the **MIT licence**; see [LICENSE](LICENSE) and the third-party notices in [NOTICE.md](NOTICE.md). These notices are kept unchanged and apply to all DNN code in this repository, including modified files.

**MRK Platform is open source.** Eliaweb's changes and additions in this repository are © Eliaweb.co.uk and Mrkiani.com and are released under the same MIT licence, so anyone may use, modify and redistribute MRK Platform under those terms (keep the copyright and licence notices). The Eliaweb products listed above are separate, licensed software and are not part of this repository. "DNN" is a trademark of its owners; MRK Platform is an independent edition and is not endorsed by the DNN project.

Contact: eliawebco@gmail.com · [eliaweb.co.uk](https://eliaweb.co.uk/)
