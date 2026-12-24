---
name: shot
description: Look at the newest screenshot on this computer, or the last few. Use when the user means a screenshot they took but gives no file, such as "look at my screenshot", "I just took a shot, what's wrong here?" or "compare my last 3 screenshots".
argument-hint: "[how many] [what to do with them]"
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/shot.sh" *)
---

# Look at the latest screenshot

What the user wrote after the command, if anything: $ARGUMENTS

1. Find the files. The number is how many screenshots the user wants: 1 unless they say otherwise, 10 at most.
   - macOS, Linux, WSL, or Windows with Git Bash: `"${CLAUDE_SKILL_DIR}/scripts/shot.sh" 1`
   - Windows PowerShell: `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/shot.ps1" 1`

   Each line has the age of a screenshot, a tab, and its path. The newest comes first.
2. Open each path with the Read tool, exactly as printed.
3. Do what the user asked. If they only asked you to look, say in a sentence or two what the screenshot shows and what stands out, such as an error message.

If the newest screenshot is more than an hour old, say when it was taken, because they may have meant another one. If the script finds nothing, pass on what it printed and ask for the path. Open only the screenshots you need, and leave the other files in that folder alone.
