# MRK Platform 10.4.1.8 (R8): Prompt help, today's log, the "Upgrade?" column and clean e-mail text

Each fault was reproduced on a fresh 10.4.1.7 site and was gone after the change (`_persian-build-tools/run-r8-fixes-qa.ps1`).

- **Prompt help showed text keys.** The help screen reads the resource file of the Persona Bar module, but ten of its texts were only in `App_GlobalResources/Prompt.resx`, and `SessionHistoryCleared` and three texts of `list-services` were nowhere. They are in the right files now, for English and the 27 languages (the texts of `list-services` in English and Persian only; other languages show the English ones). Nine Persian help texts had translated HTML tag names; eight are corrected, and the ninth is valid HTML.
- **Settings > Servers > Logs could not open today's log** (error 500, file in use). The reader now allows the logger to keep the file open.
- **Extensions, column "Upgrade?".** The image comes from the DNN update service, which does not know Eliaweb packages. For these the column stays empty, and their names and versions are not sent to that service any more. Packages of DNN and other makers work as before.
- **HTML e-mails carried their HTML code as a text part.** `CoreMailProvider` set `MailMessage.Body` and also added two alternate views; .NET then sends the body as a third part, marked `text/plain`. DNN 10.4.1 has the same code. HTML mails now have exactly one text part and one HTML part, and plain mails have one text part. The text part has real lines, without styles, tags and HTML entities, also with the MailKit provider. `Mail.ConvertToText` is unchanged for modules that call it. Tests: `MailTests` and `_persian-build-tools/run-r8-mail-qa.ps1` (mails are saved in a folder, never sent).
- **English texts in the packages.** The packages took the base English files from the DNN release, so texts added by MRK were missing in them. The builder now takes `Prompt.resx` (two files) and `SharedResources.resx` from this source. This also brings the English text of the "password found in a breach" message, which was missing in the packages since 10.4.1.5.

The database and the settings are the same as in 10.4.1.7.

## Upgrading
Sites on 10.4.1.6 or 10.4.1.7 need only the PanelUpdate package. The site restarts once. The five package types are the same as before.
