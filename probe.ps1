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

Say "== What could start WSL"
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { ($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -match 'wsl|bash|docker|ubuntu' } | ForEach-Object { Say "task $($_.TaskPath)$($_.TaskName): $(($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' | ')" }
Get-CimInstance Win32_StartupCommand | ForEach-Object { Say "startup: $($_.Name) = $($_.Command)" }
Get-Service | Where-Object { $_.Name -match 'wsl|lxss|docker|vmcompute' } | ForEach-Object { Say "service $($_.Name): $($_.Status)" }

Say "== Processes with their parents"
$known = @{}
function Watch {
  $all = Get-CimInstance Win32_Process
  $names = @{}; foreach ($p in $all) { $names[[int]$p.ProcessId] = "$($p.Name) “$($p.CommandLine)”" }
  foreach ($p in $all) {
    if ($known.ContainsKey([int]$p.ProcessId)) { continue }
    $known[[int]$p.ProcessId] = $true
    if ($p.Name -match 'wsl|bash|terminal|openconsole|conhost|cmd\.exe|ScreenClip|Snipping|WWAHost|UserOOBE|CloudExperience') {
      Say "$($p.CreationDate.ToString('HH:mm:ss')) $($p.ProcessId) $($p.Name) “$($p.CommandLine)” from $($p.ParentProcessId) $($names[[int]$p.ParentProcessId])".Substring(0, [Math]::Min(600, "$($p.CreationDate.ToString('HH:mm:ss')) $($p.ProcessId) $($p.Name) “$($p.CommandLine)” from $($p.ParentProcessId) $($names[[int]$p.ParentProcessId])".Length))
    }
  }
}
Watch
Shot 'start'
Say "in front: $([Probe]::Front())"

Say "== Typing into Notepad without PasteFlow"
$text = 'Written in Notepad by Zoe, line 7'
Start-Process notepad.exe
Start-Sleep 4
$window = [IntPtr]::Zero
foreach ($try in 1..20) { $p = Get-Process Notepad -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1; if ($p) { $window = $p.MainWindowHandle; break }; Start-Sleep -Milliseconds 500 }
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
  Say "round $round, keys held $hold ms: $(if ($got -ceq $text) { 'right' } else { "WRONG “$got”" }) (in front: $front)"
  if ($got -cne $text) { Shot "wrong-$round" }
}
foreach ($i in 1..20) { Watch; Start-Sleep 3 }
Shot 'end'
Say "in front: $([Probe]::Front())"
exit 0
