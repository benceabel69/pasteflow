# Changelog

PasteFlow updates itself, so you normally don't need to download these by hand.

# Windows

## 0.2.1 beta (24 December 2026)
- Fixed: after one of the first copies since the start, a hidden window of PasteFlow could take the keyboard. The next Ctrl+V then did nothing.
- Fixed: pasting into Linux (WSL) in a classic console window. On Windows 10 that's where it opens.

## 0.2.0 beta (24 December 2026)
- Mark Up: press Ctrl+D on a picture, or right after you take a screenshot. Arrows, boxes, text, numbered steps, a highlighter, blur and crop, and a border you can write in. Enter pastes the picture, Ctrl+S saves and copies it, and your original stays.
- Color picker: tap Shift twice, point with the magnifier and click. The color's code is copied and kept in your Colors folder.
- Fixed: PasteFlow could open too large right after the scale of the screen changed.
- When an app is still busy copying, PasteFlow waits for it instead of reading too early.

## 0.1.0 beta (24 December 2026)
- The first public version for Windows 10 and 11: clipboard and screenshot history, opened by tapping Ctrl twice.

# Mac

## 0.3.10 (24 December 2026)
- Screenshots of apps you never save from now also stay out when they reach PasteFlow late: after the thumbnail in the corner is gone, after you switched to another app, or after a restart. Files you download from those apps stay out too.
- When blurring finds nothing (⌘B), a Return you had already pressed no longer pastes the picture before you could read that.

## 0.3.9 (24 December 2026)
- What you copy in a password manager's extension in Chrome, Edge and other Chromium browsers isn't saved. Safari and Firefox don't say which extension a copy comes from.
- A shorter history limit asks before it deletes anything.
- A picture that finishes downloading no longer replaces something you copied in the meantime.

## 0.3.8 (24 December 2026)
- Screenshots of apps you never save copies from stay out of PasteFlow too. While capture is paused, so do screenshot files and downloads.
- Pasting the text of a blurred screenshot reads the blurred copy, so nothing hidden in the picture is left in the text.
- Blur finds more in small print.
- ⌘1 to ⌘9 also works in Saved.

## 0.3.7 (24 December 2026)
- Return right after ⌘B waits until the blur is done, so the picture never leaves as it was. The same goes for copying, downloading and saving it.
- Blur also finds phone and card numbers at the end of a sentence.

## 0.3.6 (24 December 2026)
- Report a problem from PasteFlow's menu, from Settings › About or from the sign-in screen.
- Blur (⌘B) finds more passwords and keys: in .env files, in connection strings and beside or below a label such as “Client Secret”. Its blocks are wider, so nothing shows at the edges. Check a screenshot before you share it.
- CSV files made from copied contacts can't start a formula when you open them in a spreadsheet.

## 0.3.5 (10 December 2026)
- You can use every feature with no account for 2 days or 10 pastes. After that a free account keeps it going.

## 0.3.4 (10 December 2026)
- Silent screenshots work even when another app has left secure input switched on.

## 0.3.3 (3 December 2026)
- New install window.

## 0.3.1 and 0.3.2 (3 December 2026)
- Meeting alerts: a notification 30 seconds before a meeting. Click it to join.
- A short setup video on the welcome screen and in Settings › Guide.

## 0.3.0 (3 December 2026)
- Setup is two clicks: Allow Pasting and Set Up Screenshots.
- PasteFlow opens on the screen your mouse is on and remembers where you dragged it on each display.
