# PasteFlow Screenshots

Say "look at my screenshot" in Claude Code, and Claude opens the newest screenshot on your computer. There's nothing to drag, copy or type a path for. It works on macOS, Windows, WSL and Linux.

## Install

In a Claude Code session:

```
/plugin install pasteflow --marketplace benceabel69/pasteflow
```

That needs Claude Code 2.1.275 or later. On an older version, run these two instead:

```
/plugin marketplace add benceabel69/pasteflow
/plugin install pasteflow@pasteflow
```

## Try it

Take a screenshot the way you always do. Then type one of these:

- "Look at my screenshot. Why does the header overlap?"
- "Compare my last 2 screenshots and list what changed."
- `/pasteflow:shot 3 write a bug report from these`

The command takes an optional number, 1 to 10, and then anything you want done. With no number, Claude opens the newest one.

## How it works

The plugin is one skill and two short scripts that you can read in `skills/shot/scripts`. When you ask about a screenshot, Claude runs the script, gets back the age and the path of the newest ones, and opens them the way it opens any file.

- **macOS:** the folder that macOS saves screenshots to, and other screenshots from the last 30 days that Spotlight knows about. macOS marks every screenshot it takes, so ordinary photos are skipped. If you use PasteFlow, the screenshots in its history count too, because PasteFlow moves them off your Desktop. One you marked Sensitive there comes as the blurred copy.
- **Windows and WSL:** `Pictures\Screenshots`, where Windows saves what you take with Win+PrtScn or the Snipping Tool, even when that folder was moved to OneDrive.
- **Linux:** `Pictures/Screenshots`, and files with a screenshot name in `Pictures` and on the desktop.

If yours are saved somewhere else, set the `SCREENSHOT_DIR` environment variable to that folder before you start Claude Code.

## Privacy

The scripts read file names and dates, and compare pictures only to leave out doubles. From PasteFlow's history they read the list of screenshots, never what you copied. They send nothing anywhere and install nothing. The screenshots Claude opens are sent to Claude, just like a picture you attach yourself, so don't point it at one you wouldn't attach.

On a Mac, a HEIC or TIFF screenshot is turned into a PNG copy first, and one with special characters in its name is copied under a plain name. Those copies go in a private temporary folder and are removed after a day, the next time a copy is made.

## If something doesn't work

- **"No screenshots found":** the message says which folder it looked in. If yours go somewhere else, set `SCREENSHOT_DIR`.
- **It opened an old one:** your screenshot probably went to the clipboard only. On a Mac, take it without holding Control. On Windows, use Win+PrtScn, or turn on "Automatically save original screenshots" in the Snipping Tool.
- **Claude asks before it opens the picture:** the file is outside your project folder, so Claude Code checks with you first. That's expected.

Still stuck? Write to us at https://pasteflow.ai/support, or [open an issue](https://github.com/benceabel69/pasteflow/issues).

## Who makes it

Huftek Software, the makers of [PasteFlow](https://pasteflow.ai/claude-code?utm_source=github&utm_medium=referral&utm_campaign=plugin), a clipboard and screenshot history app. The plugin works without the app. It isn't affiliated with Anthropic.

MIT license.
