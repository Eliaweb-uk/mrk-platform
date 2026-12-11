# MRK Platform (DNN) 10.4.1.3 · R3

2026-11-25 · Eliaweb

## Languages and URLs
- The language chosen in the installer (en-US, en-GB, fa-IR, ar-SA or any bundled culture) is the site default, and its pages use the bare domain. No `/en-gb/` segment is added.
- Adding another language from Site Settings → Languages gives only that language a culture alias, for example `domain/fa-ir`. DNN no longer creates the `domain/<default>` twin alias for the default language (`Localization.AddLanguageToPortal`).
- The installer removes any culture alias left for the selected default language (`InstallSiteStep`).
- `EnableUrlLanguage` and `EnableBrowserLanguage` are read from the portal settings again. The default is still false, and the host-level default (true) is not inherited.
- Sub-site language editions (for example `/fa` built as its own section) are unaffected.

## Persian formats
- Day names use plain Persian letters (`سه‌شنبه` instead of presentation forms).
- 24-hour time (`HH:mm`, `HH:mm:ss`). Long date `dddd d MMMM yyyy`, year-month `MMMM yyyy`, month-day `d MMMM`.

## Packages
- Packaging, hotfix and QA scripts read the version from `Build/Mrk/upstream.json` (no hard-coded revision).
- The install `web.config` adds `urlCompression` (static and dynamic), `X-Content-Type-Options: nosniff` and `Referrer-Policy: strict-origin-when-cross-origin`. Existing sites keep their own `web.config`.
- New QA probe `verify-languages.aspx`: in the en-GB install test it adds fa-IR and checks that the default language keeps the bare domain and the extra language answers on its own alias.

## Installer and upgrade pages
- New look for `InstallWizard.aspx` and `UpgradeWizard.aspx` (`Install/MrkWizard.css`): Eliaweb palette (violet #8121DD, blue #1536F1, magenta #D611CE), a white header with logo, release badge and language picker, a horizontal stepper with done/current states, labels above full-width fields, radio groups as selectable pills, a light progress card with a step timeline, and a calm note box for the upgrade checklist.
- Dark theme by default, with a light/dark button in the header. The choice is remembered in the browser (`localStorage`, key `mrk-wizard-theme`). RTL (fa, ar, he, ur, ps) uses logical CSS. Phone, tablet and desktop layouts have no horizontal scroll. Reduced-motion and forced-colours modes are respected.
- Fonts: Inter (Latin) and Vazirmatn (Arabic script), both OFL, shipped in `Install/fonts` with their licences and a `web.config` that maps `.woff2` for older IIS. They load only on the two wizard pages; public pages are unchanged.
- Fix: the template list showed "Blank Website" and "Default Website" once per bundled language (56 entries). The wizard now lists each template once (`InstallWizard.aspx.cs`).
- PanelUpdate manifest name and release notes now follow `upstream.json` (they said R2).

## Tests (IIS Express, SQL Server LocalDB, Edge)
| Test | Result |
| --- | --- |
| Clean install fa-IR | passed · PersianCalendar · `1405/09/02` |
| Clean install en-GB | passed · Gregorian · `23/11/2026` · Lighthouse mobile 96, LCP 2.6 s, CLS 0 (after the installer redesign: 97, LCP 2.5 s, CLS 0) |
| Clean install ar-SA | passed · UmAlQura · `13/06/48` |
| en-GB + fa-IR added | default alias `localhost` (no culture), extra `localhost/fa-ir` → 200 |
| Installer redesign, full install fa-IR / en-GB / ar-SA | passed, 0 browser errors, no horizontal scroll at 390 px and 1280 px |
| R2 → R3 from Extensions (PanelUpdate) | ParsePackage and InstallPackage succeeded, DLL 10.4.1.3, 4,373 files verified, 0 errors |

The site logs only show `ThreadAbortException` or `TaskCanceledException` entries written while the installer restarts the application. These are the same events the R2 report describes, and the pages themselves showed no errors.
