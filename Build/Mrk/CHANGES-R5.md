# MRK Platform 10.4.1.5 (R5): password security, security headers, cookies and CSP reports

Date: 2026-12-16. Reason: GDPR Art. 32 (state-of-the-art security), compliance plan items G8 and G10.

## 1. Argon2id password hashing (G8)
- New assembly `Mrk.Security.Membership` 1.0.0 (pure managed C#, no NuGet dependencies):
  - `Argon2id` + `Blake2b` (RFC 9106). Verified against the RFC test vector and 41 random vectors from argon2-cffi 25.1.0.
  - `PasswordHasher`: Argon2id, m=19 MiB (19456 KiB), t=2, p=1 (OWASP), 16-byte salt, 32-byte hash, PHC string `$argon2id$v=19$m=19456,t=2,p=1$salt$hash` (fits `aspnet_Membership.Password` nvarchar(128)).
  - `Argon2SqlMembershipProvider` (extends `SqlMembershipProvider`): new users, changes and resets are stored as Argon2id. Old SHA1/SHA256 hashes still sign in and are re-hashed on the next successful sign-in. Lockout, counters, approval, question/answer behave as before.
  - Optional provider attributes: `argon2Enabled`, `argon2MemoryKiB`, `argon2Iterations`, `argon2Parallelism`.
- DNN password history: new entries Argon2id (salt column `argon2id`); old SHA1 entries still checked.
- Install web.config and release.config use the provider; PanelUpdate switches the web.config type (XmlMerge `updateattribute`; uninstall does NOT switch back). Plain Upgrade/CoreUpgrade zips ship the DLL only: change the provider type by hand or use PanelUpdate.

## 2. Minimum length 8 and breached-password check (G8, NIST SP 800-63B / NCSC)
- Minimum length 8: the provider raises any configured `minRequiredPasswordLength` below 8 to 8 (higher site values kept). No composition rules; up to 128 characters, spaces allowed.
- Have I Been Pwned range API (k-anonymity: only the first 5 hex characters of the SHA-1 are sent, `Add-Padding: true`), 3 s timeout, 15 min prefix cache. Runs when a password is set: CreateUser, ChangePassword (incl. admin reset), Register, Change password, Password reset link, reset-by-token API. Default ON. Fail-open: if the API is unreachable the password is allowed and a warning is logged.
- Message `PasswordBreached.Text`: "This password has appeared in a data breach, please choose another." (en, en-GB, en-AU, fa-IR, ar-SA; other languages fall back to English). New statuses `PasswordUpdateStatus.PasswordBreached` (9), `UserCreateStatus.PasswordBreached` (23).
- Switch off: host setting `MrkBreachedPasswordCheck` = False, or provider attribute `breachedPasswordCheck="false"`.
- Persona Bar admin user edit is blocked by the provider too, with DNN's generic "reset failed" text (Persona Bar package not rebuilt).

## 3. Security headers (G10)
- `Strict-Transport-Security: max-age=31536000; includeSubDomains` on pages, only over HTTPS or DNN SSL offload. Never on plain HTTP. Preload off.
- `Permissions-Policy: camera=(self), microphone=(self), geolocation=(self), payment=(self "https://js.stripe.com"), usb=(), browsing-topics=()`.
- Site settings: `MrkHsts` (True/False), `MrkHstsMaxAge`, `MrkHstsIncludeSubDomains`, `MrkHstsPreload` (False), `MrkPermissionsPolicy` (value or OFF). web.config appSetting `DisableMrkSecurityHeaders=true` turns both off.
- CSP: DNN's own CSP feature now defaults to **Report-Only** (was Off) with an MRK default policy: own site, Stripe, Google (reCAPTCHA, Maps, Fonts, Analytics, Tag Manager), YouTube/Vimeo/Aparat embeds, Hub tags (Meta, Clarity, Bing, LinkedIn, TikTok), `frame-ancestors 'self'`, `object-src 'none'`, `base-uri 'self'`. A site that already saved a CSP mode keeps it. Switch to enforcing in Persona Bar > Security after a clean week.

## 4. Cookies and anonymous ID (G10, PECR)
- `anonymousIdentification enabled="false"` by default (release.config, Install web.config, and PanelUpdate switches it off on upgrade). DNN no longer sets the 70-day `.ASPXANONYMOUS` cookie on the first visit. Nothing in DNN core or Eliaweb modules uses AnonymousID (checked).
- Over HTTPS (or DNN SSL offload) every cookie the server sets gets `Secure`, and `SameSite=Lax` when it has none (`.ASPXAUTH` stays HttpOnly + Secure). Tied to the HSTS switch: `MrkHsts=False` or plain HTTP leaves cookies as stock, so HTTP test sites keep working. `DisableMrkSecurityHeaders=true` turns it off too. Cookies set from JavaScript (e.g. consent/language in the Skin) are not covered.

## 5. CSP reports and payment hosts (G10, before enforce)
- Default CSP `form-action` now also allows PayPal (`www.paypal.com`, `www.sandbox.paypal.com`), GoCardless (`pay.gocardless.com`, `pay-sandbox.gocardless.com`) and ZarinPal (`www.zarinpal.com`, `sandbox.zarinpal.com`), the hosts the Store's payment providers use. Klarna runs through Stripe (already allowed). The Store's checkout itself moves to the provider by a page redirect, which form-action does not cover.
- Violation reports: the default policy ends with `report-to mrk-csp`, and the default `CspReportingHeader` is `mrk-csp="/API/MrkCspReport"` (sent as the `Reporting-Endpoints` header). Chrome and Edge post violations there; the endpoint accepts both report formats. Each distinct violation (directive + blocked host + page path) goes to the Admin Log as an "Admin Alert" titled "MRK CSP report" at most once an hour, with a repeat count. No personal data: query strings and fragments are dropped, blocked addresses are cut to scheme + host, no IP, user, cookie or user agent is kept. Limits: 16 KB per report (413), 30 a minute per address and 300 a minute in all (429), 500 distinct violations tracked. web.config appSetting `DisableMrkCspReports=true` turns it off. A site that saved its own CSP keeps it (add `report-to mrk-csp` there to get reports).
- To switch to enforce: Admin Log filtered on Admin Alert shows no "MRK CSP report" for a week, then Persona Bar > Security > CSP mode On.

## 6. Google Analytics 4 / Tag Manager without slowing the page (PageSpeed, PECR)
- The stock GA4 and GTM connectors (Persona Bar > Connectors) used to put Google's script straight in the page head. `AnalyticsModule` now swaps the stock snippet for a small inline loader (`MrkDeferredTags`, under 5 KB): Google's script loads only after the visitor's first interaction (tap, key, scroll) or a consent event, never during page load.
- Google Consent Mode v2: every category starts as **denied**. If the site has the Eliaweb cookie notice (`ew-ck` cookie / `EwConsent`), only the categories the visitor accepted are granted: analytics -> GA4, marketing -> GTM. With no cookie notice, the tags load after interaction with consent denied (cookieless pings only).
- The GTM `<noscript>` iframe stays. Stored connector settings and the connector screens are unchanged. A custom snippet (anything that is not the stock template) is left untouched.

## 7. Close the Persona Bar on every site
- New platform button beside the Persona Bar (ported from the Eliaweb Skin): click = hide for this sign-in (back at next sign-in); its menu also offers "hidden always", saved in the user's DNN profile (`MRKPlatform/pbHidden`, still reads the Skin's old key) through `POST /API/InternalServices/MrkPersonaBar/Mode` (signed-in users, anti-forgery token, `always` or `shown`).
- Shown only to people who see the Persona Bar (hosts, admins, page editors); nothing is added for visitors or plain members. Texts in English, Persian and Arabic.
- The Skin (02.39.46+) hides its own button when the platform button is present (`window.MRKPlatformPbt`).
- Turn off: site setting `MrkPersonaBarToggle=False`, or web.config appSetting `DisableMrkPersonaBarToggle=true`.

## 8. Eliaweb group in the Persona Bar
- New Persona Bar group "Eliaweb" (ایلیاوب / إيلياوب) after Settings (above Log out) with: Hub, Agent, Store dashboard, Theme settings. Created on the first page view by a host or admin after install or upgrade (no SQL script, no module reinstall); admins of each site get view permission.
- Each item appears only when its module is installed on the site (Theme settings: when the site uses the MRKeliawebModern skin). The platform finds the pages each module sits on: one page = the item opens it directly (Store opens its `#/admin` dashboard, Theme settings opens `#ew-theme-settings` on the home page); several pages = a tidy chooser in the Persona Bar; none = a short hint on how to add the module to a page. Store widget modules are ignored; only the main Store module counts.
- Nothing in DNN's own menus changes.

## Rollback warning
Users already on Argon2id cannot sign in with the stock `SqlMembershipProvider`; rolling back means a password reset for them.

## Tests (2026-12-16)
- Provider harness 26/26 on 8085 (DNN 10.4.1, SHA256) and 8086 (DNN 9.13.7, SHA1).
- Breach probe 16/16 and header check 13/13 on every run: R5 install fa-IR, R5 install en-GB (Lighthouse 96, unchanged), R4 -> R5 PanelUpdate fa-IR (provider switched, host SHA hash became Argon2id after sign-in).
- Cookie check 12/12 on all 3 runs (real sign-in through the DNN Login page each time): plain HTTP = sign-in works, no cookie forced Secure, no `.ASPXANONYMOUS`; HTTPS offload = every Set-Cookie Secure + SameSite (Lax), sign-in cookie `.DOTNETNUKE` Secure + HttpOnly; `MrkHsts=False` = stock cookies. R4 -> R5 PanelUpdate switched `anonymousIdentification` off. en-GB Lighthouse still 96.
- CSP report check 15/15 on all 3 runs: payment hosts in form-action, `report-to` + `Reporting-Endpoints`, both report formats answer 204, GET 405, over 16 KB 413, rate limit 429, two distinct violations logged once each, no query strings or personal data in the log.

## Tests (2026-12-17, sections 6-8)
- Analytics check 12/12 on all 3 runs (R5 install fa-IR, R5 install en-GB, R4 -> R5 PanelUpdate): loaders in head, no Google script before interaction, Consent Mode default denied, cookie-notice categories respected, GTM noscript kept, no duplicate loads. en-GB Lighthouse still 96, CLS 0.
- Persona Bar check 14/14 on all 3 runs (real sign-in): button and code only for people who see the Persona Bar, hide/show for this sign-in, "always" kept on the server, API refuses unknown modes and anonymous calls, Eliaweb group rows + admin permission created after install and after upgrade.
- 8085 (Hub, Agent, Store, MRK Skin installed, multi-language site): Eliaweb group shows Hub, Agent, Store dashboard, Theme settings; Hub and Agent open their page directly (language copies counted as one page, link right on /en-us/), Store (3 pages) opens the chooser, Theme settings opens `#ew-theme-settings`; one close button only (the Skin hides its own).
