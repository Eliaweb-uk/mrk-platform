# MRK Platform 10.4.1.6 (R6): install wizard

Only the install wizard changed. The database, the settings and the public pages are the same as in 10.4.1.5.

## Fixed
- **Continue button.** It was switched on only when the cursor left a password box, so a form filled in from top to bottom kept a grey button. It now follows the whole form: every visible required box has a value, the two passwords are equal, and the server accepts the password. The order does not matter, and emptying a box or changing a password switches it off again.
- **Dark mode.** Checked boxes turned white with pale text. They keep the dark surface and the green or red mark. Boxes filled in by the browser follow the theme too.
- **Password policy.** The policy opened on top of the user name box. It now opens under the password box.
- **Marks in left-to-right languages.** The mark sat on the left of the confirm box, over the text. It is now at the end of the box in every language.
- Messages about a missing value disappear as soon as the box is filled in.
- If the server does not answer during the check, the button comes back so you can try again.

## Files
- `DNN Platform/Website/Install/InstallWizard.aspx`
- `DNN Platform/Website/Install/MrkWizard.css`

## Upgrading
Sites on 10.4.1.5 do not need this release for their visitors or admins. New installations should use 10.4.1.6. The five package types are the same as before.
