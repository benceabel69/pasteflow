# One question about GitHub's Windows 11 machine, without PasteFlow: does its Notepad lose letters when keys come fast,
# and does it matter whether another program listens to the keyboard, as hotkey tools do?
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -ReferencedAssemblies System.Drawing.Common, System.Drawing.Primitives, System.Windows.Forms, System.Windows.Forms.Primitives, System.Console, System.Collections, System.Threading, System.Threading.Thread, System.Linq, System.ComponentModel.Primitives -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
public static class Probe {
  [StructLayout(LayoutKind.Sequential)] public struct KeyInput { public ushort Key; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
  [StructLayout(LayoutKind.Explicit, Size = 32)] public struct Data { [FieldOffset(0)] public KeyInput Key; }
  [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public Data Data; }
  [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct Msg { public IntPtr W; public uint M; public IntPtr A; public IntPtr B; public uint T; public int X, Y; public uint P; }
  [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Input[] inputs, int size);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern short VkKeyScan(char c);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr w, out Rect r);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr w, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint flags, int x, int y, uint data, IntPtr extra);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr w, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr w, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr w);
  delegate bool Found(IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(Found f, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, Found f, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "SendMessageW")] static extern IntPtr SendMessage(IntPtr w, uint m, IntPtr a, StringBuilder b);
  delegate IntPtr Hook(int code, IntPtr a, IntPtr b);
  [DllImport("user32.dll", SetLastError = true)] static extern IntPtr SetWindowsHookEx(int id, Hook h, IntPtr module, uint thread);
  [DllImport("user32.dll")] static extern bool UnhookWindowsHookEx(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr h, int code, IntPtr a, IntPtr b);
  [DllImport("user32.dll")] static extern int GetMessage(out Msg m, IntPtr w, uint a, uint b);
  [DllImport("user32.dll")] static extern bool PostThreadMessage(uint t, uint m, IntPtr a, IntPtr b);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr GetModuleHandle(string n);

  static string ClassOf(IntPtr w) { var c = new StringBuilder(200); GetClassName(w, c, 200); return c.ToString(); }
  public static string Front() { var w = GetForegroundWindow(); var t = new StringBuilder(300); GetWindowText(w, t, 300); return t + " (" + ClassOf(w) + ")"; }
  public static IntPtr Notepad() { IntPtr n = IntPtr.Zero; EnumWindows((w, l) => { if (ClassOf(w) == "Notepad" && IsWindowVisible(w)) { n = w; return false; } return true; }, IntPtr.Zero); return n; }
  public static IntPtr Field() { IntPtr f = IntPtr.Zero; EnumChildWindows(Notepad(), (w, l) => { var c = ClassOf(w); if (c == "Edit" || c == "RichEditD2DPT") { f = w; return false; } return true; }, IntPtr.Zero); return f; }
  public static string FieldClass() { var f = Field(); return f == IntPtr.Zero ? "" : ClassOf(f); }
  public static string Text() { var t = new StringBuilder(8192); SendMessage(Field(), 0xD, new IntPtr(t.Capacity), t); return t.ToString(); }
  public static void Place() { SetWindowPos(Notepad(), IntPtr.Zero, 540, 380, 440, 300, 4); }
  public static void Click(int x, int y) { SetCursorPos(x, y); Thread.Sleep(40); mouse_event(2, 0, 0, 0, IntPtr.Zero); Thread.Sleep(30); mouse_event(4, 0, 0, 0, IntPtr.Zero); Thread.Sleep(150); }

  static Input Key(ushort key, bool up) { var i = new Input(); i.Type = 1; i.Data.Key.Key = key; i.Data.Key.Scan = (ushort)MapVirtualKey(key, 0); i.Data.Key.Flags = (up ? 2u : 0) | (key == 0x2E ? 1u : 0); return i; }
  static void Send(params Input[] all) { if (SendInput((uint)all.Length, all, Marshal.SizeOf(typeof(Input))) != all.Length) throw new Exception("refused " + Marshal.GetLastWin32Error()); }
  public static void Chord(params ushort[] keys) { foreach (var k in keys) { Send(Key(k, false)); Thread.Sleep(18); } Thread.Sleep(18); for (int i = keys.Length - 1; i >= 0; i--) { Send(Key(keys[i], true)); Thread.Sleep(10); } }
  static void Type(string text) { foreach (char c in text) { short s = VkKeyScan(c); var k = (ushort)(s & 0xFF); if ((s & 0x100) != 0) Chord(0xA0, k); else Chord(k); } }
  static void AtOnce(string word) { var all = new List<Input>(); foreach (char c in word) { all.Add(Key(char.ToUpperInvariant(c), false)); all.Add(Key(char.ToUpperInvariant(c), true)); } Send(all.ToArray()); }

  public static string Sentences(bool withBatches) {
    const string sentence = "Written in Notepad by Zoe, line 7. ", word = "abcdefghijklmnopqrstuvwxyz ";
    var expected = new StringBuilder();
    for (int i = 0; i < 6; i++) { expected.Append(sentence); Type(sentence); if (withBatches) { expected.Append(word); AtOnce(word); } }
    return expected.ToString();
  }
  public static bool Empty() {
    Chord(0xA2, (ushort)'A'); Chord(0x2E);
    for (int i = 0; i < 80; i++) { if (Text().Length == 0) return true; Thread.Sleep(25); }
    return false;
  }
  public static string Compare(string expected) {
    string got = "";
    for (int i = 0; i < 100; i++) { got = Text(); if (got == expected) return null; Thread.Sleep(40); }
    int at = 0; while (at < got.Length && at < expected.Length && got[at] == expected[at]) at++;
    return got.Length + " characters instead of " + expected.Length + ", different from place " + at + " on: [" + got.Substring(at, Math.Min(70, got.Length - at)) + "] instead of [" + expected.Substring(at, Math.Min(70, expected.Length - at)) + "]";
  }

  // A program that only listens: it passes every key on, after the given time.
  static Hook _hook; static uint _thread; static double _wait; public static int Heard; public static double Longest;
  public static void Listen(double milliseconds) {
    _wait = milliseconds; Heard = 0; var ready = new ManualResetEvent(false);
    var t = new Thread(() => {
      _thread = GetCurrentThreadId(); IntPtr h = IntPtr.Zero;
      _hook = (code, a, b) => { var clock = Stopwatch.StartNew(); Heard++; while (clock.Elapsed.TotalMilliseconds < _wait) { } return CallNextHookEx(h, code, a, b); };
      h = SetWindowsHookEx(13, _hook, GetModuleHandle(null), 0); if (h == IntPtr.Zero) throw new Exception("no hook " + Marshal.GetLastWin32Error());
      ready.Set(); Msg m; while (GetMessage(out m, IntPtr.Zero, 0, 0) > 0) { } UnhookWindowsHookEx(h);
    });
    t.IsBackground = true; t.Priority = ThreadPriority.Highest; t.Start(); ready.WaitOne(5000);
  }
  public static void StopListening() { PostThreadMessage(_thread, 0x12, IntPtr.Zero, IntPtr.Zero); Thread.Sleep(200); }
}
'@

function Say($text) { $line = "$((Get-Date).ToString('HH:mm:ss.fff')) $text"; Write-Host $line; Add-Content "$out\log.txt" $line }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

Say "== Getting the machine ready"
./prepare.ps1 | ForEach-Object { Say "prepare: $_" }

Start-Process notepad.exe
$clock = [System.Diagnostics.Stopwatch]::StartNew()
while ([Probe]::FieldClass() -eq '' -and $clock.Elapsed.TotalSeconds -lt 20) { Start-Sleep -Milliseconds 100 }
Say "Notepad's field after $([int]$clock.Elapsed.TotalMilliseconds) ms: $([Probe]::FieldClass())"
[Probe]::Place(); Start-Sleep -Milliseconds 800
[Probe]::Click(700, 560)
Say "in front: $([Probe]::Front())"
Start-Sleep -Seconds 3

$pairs = @(
  @{ Name = 'nobody listens';                Wait = -1 },
  @{ Name = 'a program listens, 0 ms';       Wait = 0 },
  @{ Name = 'a program listens, 2 ms';       Wait = 2 }
)
for ($round = 1; $round -le 3; $round++) {
  foreach ($pair in $pairs) {
    if ($pair.Wait -ge 0) { [Probe]::Listen($pair.Wait) }
    foreach ($batches in $false, $true) {
      if (-not [Probe]::Empty()) { Say "it doesn't get empty: $([Probe]::Text().Length) characters, in front: $([Probe]::Front())"; [Probe]::Click(700, 560) }
      $expected = [Probe]::Sentences($batches)
      $wrong = [Probe]::Compare($expected)
      Say ("round {0}, {1}, {2}: {3}" -f $round, $pair.Name, $(if ($batches) { 'with bursts' } else { 'typed only' }), $(if ($wrong) { "WRONG $wrong" } else { 'right' }))
    }
    if ($pair.Wait -ge 0) { [Probe]::StopListening(); Say "  heard $([Probe]::Heard) key events" }
  }
}
$size = [System.Windows.Forms.SystemInformation]::VirtualScreen
$picture = [System.Drawing.Bitmap]::new($size.Width, $size.Height)
$g = [System.Drawing.Graphics]::FromImage($picture); $g.CopyFromScreen(0, 0, 0, 0, $picture.Size); $g.Dispose()
$picture.Save("$out\end.png"); $picture.Dispose()
Say "done"
