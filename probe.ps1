# Two questions about a new Windows 11 machine of GitHub's, without PasteFlow:
# who opens the window that asks to update WSL, and do typed letters arrive in order in its Notepad?
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -ReferencedAssemblies System.Drawing.Common, System.Drawing.Primitives, System.Windows.Forms, System.Windows.Forms.Primitives, System.Console, System.Collections, System.Linq, System.Runtime.InteropServices, System.Threading.Thread, System.Private.Windows.Core, System.Private.Windows.GdiPlus -IgnoreWarnings -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
public static class Probe {
  [StructLayout(LayoutKind.Sequential)] public struct KeyInput { public ushort Key; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
  [StructLayout(LayoutKind.Explicit, Size = 32)] public struct Data { [FieldOffset(0)] public KeyInput Key; }
  [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public Data Data; }
  [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Input[] inputs, int size);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern short VkKeyScan(char c);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr w, out Rect r);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint flags, int x, int y, uint data, IntPtr extra);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr w, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr w, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out uint pid);
  public static string Front() { var w = GetForegroundWindow(); var c = new StringBuilder(200); var t = new StringBuilder(300); GetClassName(w, c, 200); GetWindowText(w, t, 300); uint pid; GetWindowThreadProcessId(w, out pid); return c + " \u201C" + t + "\u201D process " + pid; }
  public static void Click(int x, int y) { SetCursorPos(x, y); Thread.Sleep(40); mouse_event(2, 0, 0, 0, IntPtr.Zero); Thread.Sleep(30); mouse_event(4, 0, 0, 0, IntPtr.Zero); Thread.Sleep(200); }
  public static void Drag(int x, int y, int toX, int toY) { SetCursorPos(x, y); Thread.Sleep(150); mouse_event(2, 0, 0, 0, IntPtr.Zero); for (int i = 1; i <= 10; i++) { SetCursorPos(x + (toX - x) * i / 10, y + (toY - y) * i / 10); mouse_event(1, 1, 0, 0, IntPtr.Zero); Thread.Sleep(25); } mouse_event(4, 0, 0, 0, IntPtr.Zero); }
  static void Send(ushort key, uint flags) { var i = new Input[1]; i[0].Type = 1; i[0].Data.Key.Key = key; i[0].Data.Key.Scan = (ushort)MapVirtualKey(key, 0); i[0].Data.Key.Flags = flags; if (SendInput(1, i, Marshal.SizeOf(typeof(Input))) != 1) throw new Exception("refused " + Marshal.GetLastWin32Error()); }
  public static void Chord(int hold, params ushort[] keys) { foreach (var k in keys) { Send(k, 0); Thread.Sleep(hold); } Thread.Sleep(hold); for (int i = keys.Length - 1; i >= 0; i--) { Send(keys[i], 2); Thread.Sleep(10); } }
  public static void Type(string text, int hold) { foreach (char c in text) { short s = VkKeyScan(c); var k = (ushort)(s & 0xFF); if ((s & 0x100) != 0) Chord(hold, 0xA0, k); else Chord(hold, k); } }
}
'@

function Say($text) { $line = "$((Get-Date).ToString('HH:mm:ss.fff')) $text"; Write-Host $line; Add-Content "$out\log.txt" $line }
function Shot($name) {
  $size = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $picture = [System.Drawing.Bitmap]::new($size.Width, $size.Height)
  $g = [System.Drawing.Graphics]::FromImage($picture); $g.CopyFromScreen(0, 0, 0, 0, $picture.Size); $g.Dispose()
  $picture.Save("$out\$name.png"); $picture.Dispose()
}
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

Say "== Getting the machine ready"
# Something on it asks for WSL every minute or two, and Windows answers with a window that wants to install it.
$no = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\wsl.exe'
New-Item $no -Force | Out-Null
Set-ItemProperty $no Debugger "$env:SystemRoot\System32\systray.exe"
New-Item 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OOBE' -Force | Out-Null
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OOBE' DisablePrivacyExperience 1 -Type DWord
Get-Process WWAHost, wsl, wslhost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
$store = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore'
function Consents($when) {
  Get-ChildItem "$store\graphicsCapture*" -Recurse -ErrorAction SilentlyContinue | ForEach-Object { Say "$when $($_.Name.Replace('HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\', '')) = $($_.GetValue('Value'))" }
}
New-Item "$store\graphicsCaptureWithoutBorder\Microsoft.ScreenSketch_8wekyb3d8bbwe" -Force | Out-Null
Set-ItemProperty "$store\graphicsCaptureWithoutBorder\Microsoft.ScreenSketch_8wekyb3d8bbwe" Value Allow
Consents 'before:'
Get-AppxPackage *ScreenSketch* | ForEach-Object { Say "Snipping Tool: $($_.PackageFamilyName) $($_.Version)" }
Start-Sleep 2

Say "== Processes with their parents"
$known = @{}
function Watch {
  $all = Get-CimInstance Win32_Process
  $names = @{}; foreach ($p in $all) { $names[[int]$p.ProcessId] = "$($p.Name) <$($p.CommandLine)>" }
  foreach ($p in $all) {
    if ($known.ContainsKey([int]$p.ProcessId)) { continue }
    $known[[int]$p.ProcessId] = $true
    if ($p.Name -match 'wsl|bash|terminal|openconsole|conhost|cmd\.exe|ScreenClip|Snipping|WWAHost|UserOOBE|CloudExperience') {
      $line = "$($p.CreationDate.ToString('HH:mm:ss')) $($p.ProcessId) $($p.Name) <$($p.CommandLine)> from $($p.ParentProcessId) $($names[[int]$p.ParentProcessId])"
      Say $line.Substring(0, [Math]::Min(600, $line.Length))
    }
  }
}
Watch
Shot 'start'
Say "in front: $([Probe]::Front())"

Say "== Typing into Notepad without PasteFlow"
$text = 'Written in Notepad by Zoe, line 7'
[Probe]::Chord(40, [uint16[]](0x1B)); Start-Sleep 1
Say "after Esc in front: $([Probe]::Front())"
foreach ($fresh in 1..5) {
  Get-Process Notepad -ErrorAction SilentlyContinue | Stop-Process -Force
  Remove-Item "$env:LOCALAPPDATA\Packages\Microsoft.WindowsNotepad_8wekyb3d8bbwe\LocalState\TabState\*" -Force -ErrorAction SilentlyContinue
  Start-Sleep 1
  Start-Process notepad.exe
  $window = [IntPtr]::Zero
  foreach ($try in 1..100) { $p = Get-Process Notepad -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1; if ($p) { $window = $p.MainWindowHandle; break }; Start-Sleep -Milliseconds 50 }
  $r = [Probe+Rect]::new(); [Probe]::GetWindowRect($window, [ref]$r) | Out-Null
  [Probe]::Click([int](($r.Left + $r.Right) / 2), [int]($r.Top + ($r.Bottom - $r.Top) * 2 / 3))
  $front = [Probe]::Front()
  [Probe]::Type($text, 18)
  Start-Sleep -Milliseconds 150
  [Probe]::Chord(18, [uint16[]](0xA2, 0x41)); [Probe]::Chord(18, [uint16[]](0xA2, 0x43))
  Start-Sleep -Milliseconds 600
  $got = Get-Clipboard -Raw
  Say "round fresh $fresh, right after it opened: $(if ($got -ceq $text) { 'right' } else { "WRONG <$got>" }) (in front: $front)"
  Shot "fresh-$fresh"
}
Say "Notepad: $window"
foreach ($round in 1..12) {
  Watch
  [Probe]::SetForegroundWindow($window) | Out-Null
  $r = [Probe+Rect]::new(); [Probe]::GetWindowRect($window, [ref]$r) | Out-Null
  [Probe]::Click([int](($r.Left + $r.Right) / 2), [int]($r.Top + ($r.Bottom - $r.Top) * 2 / 3))
  $front = [Probe]::Front()
  [Probe]::Chord(18, [uint16[]](0xA2, 0x41)); [Probe]::Chord(18, [uint16[]](0x2E))
  Start-Sleep -Milliseconds 200
  $hold = if ($round -le 6) { 18 } elseif ($round -le 9) { 40 } else { 80 }
  [Probe]::Type($text, $hold)
  Start-Sleep -Milliseconds 700
  [Probe]::Chord(40, [uint16[]](0xA2, 0x41)); [Probe]::Chord(40, [uint16[]](0xA2, 0x43))
  Start-Sleep -Milliseconds 400
  $got = Get-Clipboard -Raw
  Say "round $round, keys held $hold ms: $(if ($got -ceq $text) { 'right' } else { "WRONG <$got>" }) (in front: $front)"
  if ($got -cne $text) { Shot "wrong-$round" }
}
Say "== A screenshot with Win+Shift+S"
foreach ($allowed in @($true)) {
  if ($false) {
    New-Item "$store\graphicsCaptureWithoutBorder\Microsoft.ScreenSketch_8wekyb3d8bbwe" -Force | Out-Null
    Set-ItemProperty "$store\graphicsCaptureWithoutBorder\Microsoft.ScreenSketch_8wekyb3d8bbwe" Value Allow
  }
  [Probe]::Chord(40, [uint16[]](0x5B, 0xA0, 0x53))
  Start-Sleep 4
  Say "allowed beforehand: $allowed; in front: $([Probe]::Front())"
  [Probe]::Drag(300, 300, 700, 500)
  foreach ($i in 1..5) { Start-Sleep 2; Say "after $($i * 2) s in front: $([Probe]::Front())" }
  Shot "snip-$allowed"
  Consents 'after:'
  [Probe]::Chord(40, [uint16[]](0x1B))
  Start-Sleep 2
  Say "after Esc in front: $([Probe]::Front())"
  Consents 'after Esc:'
}
foreach ($i in 1..6) { Watch; Start-Sleep 3 }
Shot 'end'
Say "in front: $([Probe]::Front())"
exit 0
