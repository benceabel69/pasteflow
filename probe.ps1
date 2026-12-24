# One question about real browsers on Windows 11, without PasteFlow: what do Edge, Chrome and Firefox write next to a copy,
# and is an extension's own page named there? The extension is made here, for this test only.
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -ReferencedAssemblies System.Collections, System.Threading, System.Threading.Thread, System.Linq, System.ComponentModel.Primitives -TypeDefinition @'
using System;
using System.Collections.Generic;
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
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr w, out Rect r);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint flags, int x, int y, uint data, IntPtr extra);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr w, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr w);
  delegate bool Found(IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(Found f, IntPtr l);
  [DllImport("user32.dll", SetLastError = true)] static extern bool OpenClipboard(IntPtr w);
  [DllImport("user32.dll")] static extern bool CloseClipboard();
  [DllImport("user32.dll")] static extern bool EmptyClipboard();
  [DllImport("user32.dll")] static extern uint EnumClipboardFormats(uint f);
  [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClipboardFormatName(uint f, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern IntPtr GetClipboardData(uint f);
  [DllImport("kernel32.dll")] static extern IntPtr GlobalLock(IntPtr m);
  [DllImport("kernel32.dll")] static extern bool GlobalUnlock(IntPtr m);
  [DllImport("kernel32.dll")] static extern UIntPtr GlobalSize(IntPtr m);

  public static string TitleOf(IntPtr w) { var t = new StringBuilder(300); GetWindowText(w, t, 300); return t.ToString(); }
  public static IntPtr WindowWith(string words) { IntPtr n = IntPtr.Zero; EnumWindows((w, l) => { if (IsWindowVisible(w) && TitleOf(w).Contains(words)) { n = w; return false; } return true; }, IntPtr.Zero); return n; }
  public static string AllTitles() { var all = new List<string>(); EnumWindows((w, l) => { if (IsWindowVisible(w) && TitleOf(w).Length > 0) all.Add(TitleOf(w)); return true; }, IntPtr.Zero); return string.Join(" | ", all); }
  public static void ClickInto(IntPtr w) { Rect r; GetWindowRect(w, out r); SetCursorPos((r.Left + r.Right) / 2, r.Bottom - 60); Thread.Sleep(40); mouse_event(2, 0, 0, 0, IntPtr.Zero); Thread.Sleep(30); mouse_event(4, 0, 0, 0, IntPtr.Zero); Thread.Sleep(250); }
  static void Send(ushort key, bool up) { var i = new Input[1]; i[0].Type = 1; i[0].Data.Key.Key = key; i[0].Data.Key.Scan = (ushort)MapVirtualKey(key, 0); i[0].Data.Key.Flags = up ? 2u : 0; SendInput(1, i, Marshal.SizeOf(typeof(Input))); }
  public static void Chord(params ushort[] keys) { foreach (var k in keys) { Send(k, false); Thread.Sleep(30); } Thread.Sleep(30); for (int i = keys.Length - 1; i >= 0; i--) { Send(keys[i], true); Thread.Sleep(20); } }
  static bool Open() { for (int i = 0; i < 40; i++) { if (OpenClipboard(IntPtr.Zero)) return true; Thread.Sleep(25); } return false; }
  public static void Clear() { if (Open()) { EmptyClipboard(); CloseClipboard(); } }
  public static string Dump() {
    if (!Open()) return "the clipboard doesn't open";
    var text = new StringBuilder();
    try {
      for (uint f = EnumClipboardFormats(0); f != 0; f = EnumClipboardFormats(f)) {
        var name = new StringBuilder(200); GetClipboardFormatName(f, name, 200);
        text.Append("\n    ").Append(f).Append(' ').Append(name);
        bool isSource = name.ToString().IndexOf("source", StringComparison.OrdinalIgnoreCase) >= 0, isText = f == 13;
        if (!isSource && !isText) continue;
        var m = GetClipboardData(f); if (m == IntPtr.Zero) { text.Append(" = nothing"); continue; }
        int size = (int)Math.Min(300, (long)GlobalSize(m)); var bytes = new byte[size]; var p = GlobalLock(m); Marshal.Copy(p, bytes, 0, size); GlobalUnlock(m);
        text.Append(" = [").Append((isText ? Encoding.Unicode : Encoding.UTF8).GetString(bytes).Replace("\0", "<0>")).Append("] bytes ").Append(BitConverter.ToString(bytes, 0, Math.Min(12, size)));
      }
    } finally { CloseClipboard(); }
    return text.ToString();
  }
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

Say '== Getting the machine ready'
./prepare.ps1 | ForEach-Object { Say "prepare: $_" }

# An extension with a page of its own. Its id comes from a key made here.
$rsa = [System.Security.Cryptography.RSA]::Create(2048)
$der = $rsa.ExportSubjectPublicKeyInfo()
$hash = [System.Security.Cryptography.SHA256]::HashData($der)
$id = -join ($hash[0..15] | ForEach-Object { [char](97 + ($_ -shr 4)); [char](97 + ($_ -band 15)) })
$extension = Join-Path $env:TEMP 'probe-extension'
New-Item -ItemType Directory -Force $extension | Out-Null
$manifest = @{ manifest_version = 3; name = 'Probe'; version = '1.0'; key = [Convert]::ToBase64String($der); permissions = @('clipboardWrite'); action = @{ default_popup = 'page.html' } }
$manifest | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8NoBOM "$extension\manifest.json"
$page = '<!doctype html><meta charset="utf-8"><title>probe page</title><textarea id="t" rows="12" cols="60">selected-words</textarea><script src="page.js"></script>'
$script = @'
const t = document.getElementById('t');
const ready = () => { t.focus(); t.select(); };
ready(); addEventListener('load', ready); addEventListener('focus', ready); addEventListener('click', ready);
addEventListener('keydown', async e => {
  if (e.key === 'F8') { e.preventDefault(); try { await navigator.clipboard.writeText('written-by-script'); document.title = 'probe page wrote'; } catch (x) { document.title = 'probe page ' + x.name; } }
});
'@
$page | Set-Content -Encoding utf8NoBOM "$extension\page.html"
$script | Set-Content -Encoding utf8NoBOM "$extension\page.js"
$plain = Join-Path $env:TEMP 'probe-site'
New-Item -ItemType Directory -Force $plain | Out-Null
Copy-Item "$extension\page.html", "$extension\page.js" $plain
Say "the extension's id: $id"

function CopyIn($name, $what) {
  $clock = [System.Diagnostics.Stopwatch]::StartNew()
  while (($window = [Probe]::WindowWith('probe page')) -eq [IntPtr]::Zero -and $clock.Elapsed.TotalSeconds -lt 40) { Start-Sleep -Milliseconds 200 }
  if ($window -eq [IntPtr]::Zero) { Say "$name, ${what}: the page never came. Windows: $([Probe]::AllTitles())"; Shot "$name-$what-missing"; return }
  Start-Sleep -Seconds 2
  [Probe]::ClickInto($window); Start-Sleep -Milliseconds 400
  Shot "$name-$what"
  [Probe]::Clear(); $before = [Probe]::GetClipboardSequenceNumber()
  [Probe]::Chord(0xA2, 0x41); [Probe]::Chord(0xA2, 0x43); Start-Sleep -Milliseconds 900
  Say "$name, $what, Ctrl+C (changed: $([Probe]::GetClipboardSequenceNumber() -ne $before)):$([Probe]::Dump())"
  [Probe]::Clear(); [Probe]::Chord(0x77); Start-Sleep -Milliseconds 1200
  Say "$name, $what, written by a script ($([Probe]::TitleOf($window))):$([Probe]::Dump())"
}

$programs = @(
  @{ Name = 'edge';   Path = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") },
  @{ Name = 'chrome'; Path = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe") }
)
foreach ($program in $programs) {
  $exe = $program.Path | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $exe) { Say "$($program.Name) isn't here"; continue }
  Say "== $($program.Name) $((Get-Item $exe).VersionInfo.ProductVersion)"
  $first = @('--no-first-run', '--no-default-browser-check', '--window-position=40,40', '--window-size=800,600', '--disable-features=DisableLoadExtensionCommandLineSwitch,msEdgeFirstRunExperience')
  Start-Process $exe -ArgumentList ($first + "--user-data-dir=$env:TEMP\probe-$($program.Name)-1" + "file:///$($plain.Replace('\','/'))/page.html")
  CopyIn $program.Name 'page'
  Get-Process ([IO.Path]::GetFileNameWithoutExtension($exe)) -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Seconds 2
  Start-Process $exe -ArgumentList ($first + "--user-data-dir=$env:TEMP\probe-$($program.Name)-2" + "--load-extension=$extension" + "chrome-extension://$id/page.html")
  CopyIn $program.Name 'extension'
  Get-Process ([IO.Path]::GetFileNameWithoutExtension($exe)) -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Seconds 2
}
$firefox = @("$env:ProgramFiles\Mozilla Firefox\firefox.exe", "${env:ProgramFiles(x86)}\Mozilla Firefox\firefox.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($firefox) {
  Say "== firefox $((Get-Item $firefox).VersionInfo.ProductVersion)"
  $profile = "$env:TEMP\probe-firefox"; New-Item -ItemType Directory -Force $profile | Out-Null
  Start-Process $firefox -ArgumentList @('-no-remote', '-profile', $profile, '-width', '800', '-height', '600', "file:///$($plain.Replace('\','/'))/page.html")
  CopyIn 'firefox' 'page'
}
Say 'done'
