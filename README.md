<p align="center"><a href="https://pasteflow.ai/?utm_source=github&utm_medium=referral"><img src="images/icon.png" width="104" alt="PasteFlow icon"></a></p>

<h1 align="center">PasteFlow</h1>

<p align="center">Clipboard and screenshot history for Mac.<br>Double-tap ⌘, type a word, press ↩.</p>

<p align="center">
  <a href="https://pasteflow.ai/download?utm_source=github&utm_medium=referral"><b>Download for Mac</b></a> &nbsp;|&nbsp;
  <a href="https://pasteflow.ai/?utm_source=github&utm_medium=referral">Website</a> &nbsp;|&nbsp;
  <a href="https://pasteflow.ai/guides?utm_source=github&utm_medium=referral">Guides</a> &nbsp;|&nbsp;
  <a href="https://github.com/benceabel69/pasteflow/issues/new/choose">Report a bug</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/history-dark.png">
  <img src="images/history-light.png" alt="The PasteFlow window: a searchable list of recently copied text, links and screenshots, with a preview on the right">
</picture>

## Install

```sh
brew install --cask benceabel69/tap/pasteflow
```

Or [download the DMG](https://pasteflow.ai/download?utm_source=github&utm_medium=referral). You need macOS 14 Sonoma or later, on Apple silicon or Intel. The app is notarized by Apple and updates itself.

## What it does

- **Finds what you copied.** Text, links, images and screenshots, searchable as you type. `invoice @chrome tuesday` finds what you copied in Chrome on Tuesday.
- **Searches the words inside screenshots.** The text recognition runs on your Mac.
- **Marks screenshots up.** ⌘D for arrows, boxes, text, numbered steps, a highlighter, blur and crop. ⌘B blurs API keys, tokens and email addresses.
- **Pastes pictures into a terminal.** See below.
- **Does small jobs with ⌘K.** Format or validate JSON, turn a pasted list of contacts into a CSV, clean up or sort lines, change case.
- **Joins your next meeting.** Your Google calendars in one list. ↩ joins Meet, Zoom or Teams.

## Screenshots in Claude Code and other terminal tools

<a href="https://pasteflow.ai/claude-code?utm_source=github&utm_medium=referral"><img src="images/claude-code.png" width="720" alt="A terminal prompt that reads: the header overlaps, fix it, followed by Image 1"></a>

In Terminal, iTerm, Warp, Ghostty, kitty, Alacritty, WezTerm, Hyper, Rio and Tabby, ⌘V on a picture pastes its file path, so a command-line tool can open it. Claude Code shows it as `[Image #1]`. In every other app ⌘V still pastes the picture.

You don't need PasteFlow to paste an image into Claude Code: Control-V does it. PasteFlow adds ⌘V, every older screenshot, and markup before you paste. [Try the demo](https://pasteflow.ai/claude-code?utm_source=github&utm_medium=referral), or read [every way to paste an image into Claude Code](https://pasteflow.ai/guides/paste-images-into-claude-code?utm_source=github&utm_medium=referral).

### Free Claude Code plugin

Type "look at my screenshot" and Claude opens the newest one on your computer. Works on macOS, Windows, WSL and Linux, with or without PasteFlow.

```
/plugin install pasteflow --marketplace benceabel69/pasteflow
```

[What it does and how it works](plugins/pasteflow/README.md)

## Shortcuts

| Press | To |
|---|---|
| ⌘ twice | Open PasteFlow over any app |
| ↩ | Paste the selected item |
| ⌘1 to ⌘9 | Paste one of the first nine |
| ⌘K | See what you can do with an item |
| ⌘D | Mark up a screenshot |
| ⌘B | Blur sensitive details in it |
| ⌘⇧V | Paste the text in the latest screenshot |
| ⌘Z | Undo the paste you just made |

## What it costs

Every feature is free. The free plan shows two small sponsored rows in the window. Pro ($4.99 a month or $39 a year) and Lifetime ($79 once) remove them. You can use it with no account for 2 days or 10 pastes, whichever comes first. After that it asks for a free account.

## Privacy

Your history, images and search index stay on your Mac, in `~/Library/Application Support/PasteFlow`. Password managers are ignored by default, and passwords you choose to save go in the macOS Keychain. The app sends anonymous usage stats, such as how often you open it and which apps you copy from, and never what you copied. You can turn that off in Settings › Privacy.

## What it doesn't do

There's no sync between Macs, no iPhone app and no paste stack. Text is pasted without formatting, and files copied in Finder aren't kept. A Windows version is in development: [join the list](https://pasteflow.ai/register?waitlist=windows&utm_source=github&utm_medium=referral) to hear when it's out. If you want something open source, have a look at [Maccy](https://github.com/p0deje/Maccy) or [CopyQ](https://github.com/hluk/CopyQ).

## About this repository

PasteFlow is closed source, so there's no app code here. This is the home of the [releases](https://github.com/benceabel69/pasteflow/releases), the [changelog](CHANGELOG.md), the [issue tracker](https://github.com/benceabel69/pasteflow/issues) and the [Claude Code plugin](plugins/pasteflow), which is open source (MIT). Bug reports and feature requests are read by the person who writes the app.

PasteFlow is made by Huftek Software Limited in Ireland. It isn't affiliated with Apple or Anthropic.
