# GUIDE: MRK Platform (DNN 10.4.1 fork) (repo folder `MRK Platform`)

> **خلاصه فارسی:** MRK Platform نسخه رایگان و متن‌باز ایلیاوب از DNN 10.4.1 (نسخه فعلی R5 = 10.4.1.5). امنیت (Argon2id، بررسی رمزهای لو رفته، هدرهای امنیتی، CSP)، حریم خصوصی، زبان فارسی و en-GB، نصب‌کننده جدید، دکمه بستن Persona Bar و منوی Eliaweb. مخزن عمومی github.com/Eliaweb-uk/mrk-platform (MIT).

## What this is
Eliaweb's free edition of **DNN Platform 10.4.1** (upstream commit b4e317a). Assembly version stays 10.4.1.0 so DNN 10 modules load unchanged; file version 10.4.1.R (R5 = 10.4.1.5). `Application.Description` = "MRK Platform (DNN)".
Main changes: Persian (fa-IR, Jalali/PersianCalendar) and en-GB as first-class languages with a URL rule (default language keeps the bare domain), 28 language packs, redesigned install wizard (Eliaweb palette, dark/light), R4 module-settings fix, **R5 security/privacy**: Argon2id password provider (`Mrk.Security.Membership`, legacy hashes rehash on sign-in, one-way), min password length 8 + HIBP breached-password check, HSTS/Permissions-Policy headers, CSP report-only + `/API/MrkCspReport` collector, secure/SameSite cookies, anonymousIdentification off, deferred GA4/GTM with Consent Mode v2, platform-wide Persona Bar close button, "Eliaweb" Persona Bar group (Hub/Agent/Store/Theme).

## Identity
| Item | Value |
|---|---|
| Current | R5, 10.4.1.5 (released 2026-12-20) |
| Public repo | github.com/Eliaweb-uk/mrk-platform (tag v10.4.1.5) |
| Private mirror tag | mrk-platform-v10.4.1.5 in eliaweb-modules |
| Licence | MIT (DNN Foundation + Eliaweb changes) |

## History and key versions
R1 10.4.1.1 / R2 10.4.1.2 (Nov 2026, Persian + 28 languages, Lighthouse 96) → R3 10.4.1.3 (URL language rule, new installer) → R4 10.4.1.4 (module settings CS1061 fix) → R5 10.4.1.5 (security, privacy, admin; Dec 2026). Notes: `Build/Mrk/CHANGES-R5.md`, `README.md`.

## Technology
ASP.NET Web Forms/MVC on .NET Framework 4.8, C#, SQL Server, React Persona Bar, MSBuild + Cake/PowerShell packaging, Roslyn analyzers/StyleCop (errors fail the build).

## Folder layout
- Standard DNN Platform tree (`DNN Platform\`, `Dnn.AdminExperience\`, `Build\`).
- `Build\Mrk\` Eliaweb build scripts (`Build-MrkPackages.ps1`, `Build-MrkManualHotfix.ps1`, `upstream.json`, verify scripts, CHANGES-R*.md).
- Local test sites (`Website`, `_persian-*`, `_mrk-*`) are not in the repo.

## Build
On Windows with Visual Studio 2022+/VS18 MSBuild and a .NET SDK:
1. Build `DNN Platform\Website` (MSBuild, Release) — the Eliaweb PC uses a private SDK and Roslyn from `_persian-build-tools`.
2. Run `Build\Mrk\Build-MrkPackages.ps1` (pwsh) → Install / Upgrade / CoreUpgrade / PanelUpdate zips + language packs in `Artifacts-MRK`.
3. QA: `verify-install.ps1` / `verify-matrix.ps1` (fresh install fa-IR + en-GB, upgrade from previous R, Lighthouse).

## How to install / upgrade
- New site: unzip `MRK_Platform_10.4.1.5_Install.zip` into an IIS site, browse to it, follow the wizard.
- Upgrade a live MRK/DNN 10.4.1 site: install the **PanelUpdate** zip via Extensions (it also switches web.config to the Argon2 provider), or copy the Upgrade zip and edit web.config by hand.
- Warning: after switching to Argon2id, rolling back to the stock provider locks out migrated users (password reset needed).
- Release zips: GitHub Releases on github.com/Eliaweb-uk/mrk-platform.

## Related parts
Every Eliaweb module runs on it; Skin (Persona Bar button), Hub/Agent/Store (Eliaweb menu).

## Where this fits: the Eliaweb / MRK suite
Eliaweb (eliaweb.co.uk, London) builds a family of commercial modules for **DNN Platform** (DotNetNuke, ASP.NET Web Forms/MVC on .NET Framework 4.8, SQL Server) and its own free DNN 10.4.1 fork, **MRK Platform** (public repo github.com/Eliaweb-uk/mrk-platform, MIT).
All suite parts live in the private monorepo `Eliaweb-uk/eliaweb-modules`:

| Folder | Part |
|---|---|
| `platform` / `MRK Platform` | MRK Platform (DNN 10.4.1 fork) source |
| `skin` | MRKeliawebModern theme + Content Builder (page builder) |
| `blog` | MRK Blog |
| `store` | MRK Store (commerce + LMS + bookings) |
| `hub` / `apps` | MRK AI Hub module + MRK Dashboard apps (Windows/Android/TV) |
| `automation` | MRK Agent (site AI agent) |
| `support` | Support (tickets, live chat) |
| `desk` | MRK Desk / MRK CRM |
| `form-builder`, `laundry`, `license-manager`, `clinic`, `restaurant`, `stays`, `verify` | other modules |
| `sitepack` | Site pack engine (client content packs) |
| `tools/*` | in-house tools (runner, video, photo, knowledge) |
| `Websites/Eliaweb`, `Websites/Clients/<domain>` | websites built on the suite |

Shared rules for every module: each works stand-alone; when the Hub is installed, central connections (AI routes, e-mail/SMS, app pairing) live in the Hub. Every module ships with the shared Eliaweb licence gate (`Eliaweb.Licensing.Dnn`, Ed25519-signed tokens issued by the License Manager, Enforce=true since 2026-12-07). Switches for new features default OFF unless the owner decided otherwise. UI supports Persian (RTL, Jalali dates) and English (en-GB/en-US), dark mode, and takes fonts/colours from the Skin.

## Rules and cautions
- No secrets in this repo: API keys, passwords, signing keys (except the owner's `app-keys` folder), `web.config` of real sites, `*.sql.out*` test dumps and Plesk keys are excluded by `push-monorepo.ps1`, which also runs a secret scan before every push.
- Build outputs (`bin`, `obj`, `node_modules`, `target`), install zips and files over 50 MB are not stored here; they are rebuilt from source. Large items left out are listed in `github-move\skipped-large-files.txt` on the owner's PC.
- Test sites used during development: `localhost:8085` (MRK Platform 10.4.1.5) and `localhost:8086` (DNN 9.13.7) on the owner's PC.


---
Guide written 2026-12-20 for the full GitHub backup. Source of truth for the newest details: the `docs/` folder (LATEST-FEATURES.md, CHANGES-*.md) next to this file when present.
Contact: Eliaweb, eliaweb.co.uk, eliawebco@gmail.com. © Eliaweb.co.uk + Mrkiani.com.
