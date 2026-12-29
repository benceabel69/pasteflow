# Changelog

PasteFlow updates itself, so you normally don't need to download these by hand.

# Windows

## 0.3.1 beta (28 December 2026)
- Blur (Ctrl+B) also finds PINs, security codes, long bank account numbers, passwords in commands such as curl -u, and numbers and keys that go on in the next line. It can miss one, so look at the picture before you share it.
- A slow disk no longer holds the window up while a setting or a reminder is saved.
- Deleting your whole history is finished even if the PC turns off in the middle of it.

## 0.3.0 beta (24 December 2026)
- The Mac app's features, in the same window, with the same tabs and the same look.
- Hold Ctrl+V to open PasteFlow. A quick Ctrl+V pastes as always. You can turn it off in Settings.
- Blur: Ctrl+B looks for API keys, passwords, email addresses, phone and card numbers in a screenshot and blurs them. It can miss one, so look at the picture before you share it.
- Calendar: this week from several Google accounts, a notification 30 seconds before a meeting, and Enter joins Meet, Zoom or Teams.
- Reminders with a notification when they're due, a time converter (type “3pm EST”) and a weekly recap of the time you saved.
- In a terminal, Ctrl+V on a picture types its path, and Ctrl+Z right after a paste takes one line back.
- Screenshots: choose the folder, move the files to the Recycle Bin once PasteFlow has them, and leave out screenshots of apps that are never saved.
- Settings, the guide and the welcome tour are inside PasteFlow's window now.
- A short how-to video plays inside PasteFlow, from the welcome tour, the guide and the sign-in screen.
- What you copy in a password manager's extension in Chrome, Edge and other Chromium browsers isn't saved. Firefox doesn't say which extension a copy comes from.
- With PowerToys installed, tapping Ctrl twice opens only PasteFlow, not Find My Mouse as well.
- A shorter history limit asks before it deletes anything.
- If the file with your history gets damaged, PasteFlow keeps everything it can still read and tells you. It also tells you when it can't save what you copy, for example because the disk is full.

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

## 0.3.13 (29 December 2026)
- Files and folders you copy in Finder are in your history now, with a Files tab of their own. ↩ puts the files themselves on the clipboard, ⇧↩ their paths. You can open them or show them in Finder from there.
- Text keeps its formatting: bold, links, lists and tables come back the way you copied them. ⇧↩ pastes plain text instead.
- Fixed: now and then, something you copied didn't get into the history, because PasteFlow looked before the other app had finished writing it.
- Fixed: after you allowed PasteFlow to paste for you, it could quit without opening again.
- Fixed: on a slow Mac, some questions in Settings could take very long to appear.

## 0.3.12 (28 December 2026)
- Works without any permission, and without an account to start: double-tap ⌘, pick an item with ↩ and press ⌘V. Letting PasteFlow press ⌘V for you is a choice now, in Settings → General.
- For that choice, macOS 27.3 has a new permission called System & App Protection Override. PasteFlow shows the steps next to System Settings.
- Opened straight from the download, PasteFlow offers to move itself to Applications.
- PasteFlow starts with your Mac, so your history has no gaps. You can turn that off in Settings → General.
- On macOS 15 and 26, two taps of ⌘ open PasteFlow and not Siri as well. Siri gets its shortcut back when PasteFlow quits.
- Updates go in by themselves once nobody has used the Mac for five minutes.
- Fixed: holding ⌘V could fail to open PasteFlow.
- Fixed: PasteFlow’s window could freeze while macOS was still getting the icons of other apps.
- Fixed: the Mark Up editor could crash on a Mac without a graphics card, such as a virtual one.

## 0.3.11 (28 December 2026)
- Fixed: PasteFlow could close by itself when macOS failed to read the text in a picture.
- If the file with your history gets damaged, PasteFlow repairs it, keeps everything it can still read and tells you. It always starts.
- It tells you when it can't save what you copy, for example because the disk is full.
- Deleting your whole history is finished even if the Mac turns off in the middle of it.
- Blur (⌘B) also finds PINs, security codes, long bank account numbers, passwords in commands such as curl -u, and numbers and keys that go on in the next line. It can miss one, so look at the picture before you share it. When it couldn't search a picture, it says so.
- In JetBrains editors and Android Studio two taps of ⇧ stay with their own search. Pick a color from PasteFlow's menu bar icon there.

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
