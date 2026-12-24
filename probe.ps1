# How does PasteFlow look with the effects of Windows 11: round corners, a shadow and a background one can see through?
# These machines have no graphics card, and Windows leaves the effects out then. One value in the registry forces them.
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null
./prepare.ps1
Get-CimInstance Win32_VideoController | ForEach-Object { "graphics: $($_.Name) $($_.DriverVersion) $($_.CurrentHorizontalResolution)x$($_.CurrentVerticalResolution)" }

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Threading;
public static class Hands {
  [StructLayout(LayoutKind.Sequential)] public struct KeyInput { public ushort Key; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
  [StructLayout(LayoutKind.Explicit, Size = 32)] public struct Data { [FieldOffset(0)] public KeyInput Key; }
  [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public Data Data; }
  [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Input[] inputs, int size);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr context);
  static void Send(ushort key, bool up) {
    var i = new Input[1]; i[0].Type = 1; i[0].Data.Key.Key = key; i[0].Data.Key.Scan = (ushort)MapVirtualKey(key, 0); i[0].Data.Key.Flags = up ? 2u : 0;
    SendInput(1, i, Marshal.SizeOf(typeof(Input)));
  }
  public static void Chord(params ushort[] keys) { foreach (var k in keys) { Send(k, false); Thread.Sleep(20); } for (int i = keys.Length - 1; i >= 0; i--) { Send(keys[i], true); Thread.Sleep(20); } }
  public static void TwiceCtrl() { Chord(0x11); Thread.Sleep(80); Chord(0x11); }
}
'@
[Hands]::SetProcessDpiAwarenessContext([IntPtr]::new(-4)) | Out-Null

function Picture($name) {
  $size = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $picture = [System.Drawing.Bitmap]::new($size.Width, $size.Height)
  $graphics = [System.Drawing.Graphics]::FromImage($picture)
  $graphics.CopyFromScreen(0, 0, 0, 0, $picture.Size)
  $picture.Save((Join-Path $out "$name.png")); $graphics.Dispose(); $picture.Dispose()
}

# The build that's being tested right now.
$run = Get-Content run.json | ConvertFrom-Json
curl.exe -sSfL -H "Authorization: Bearer $env:GH_TOKEN" -H "Accept: application/octet-stream" -o "$env:RUNNER_TEMP\build.zip" $run.asset
Expand-Archive "$env:RUNNER_TEMP\build.zip" "$env:RUNNER_TEMP\build"
Add-Content "$env:SystemRoot\System32\drivers\etc\hosts" "`n127.0.0.1 pasteflow.ai`n127.0.0.1 www.pasteflow.ai"
$app = Get-ChildItem "$env:RUNNER_TEMP\build" -Recurse -Filter PasteFlow.exe | Where-Object FullName -like '*src\PasteFlow\bin\Release\net48*' | Select-Object -First 1
"app: $($app.FullName)"

Start-Process notepad.exe
Start-Sleep 4
Picture '0-notepad-before'

./effects.ps1
Picture '1-notepad-after'

$env:PASTEFLOW_DEV = '1'
$env:PASTEFLOW_DATA = "$env:RUNNER_TEMP\pf-data"
$env:PASTEFLOW_SERVER = 'http://127.0.0.1:9'
New-Item -ItemType Directory -Force $env:PASTEFLOW_DATA | Out-Null
$theme = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'
function LogText { (Get-ChildItem $env:PASTEFLOW_DATA -Recurse -Filter '*.log' -ErrorAction SilentlyContinue | ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n" }
function OpenIt($name) {
  foreach ($try in 1..4) {
    $before = [regex]::Matches((LogText), 'opened in').Count
    [Hands]::TwiceCtrl()
    foreach ($wait in 1..15) { Start-Sleep -Milliseconds 200; if ([regex]::Matches((LogText), 'opened in').Count -gt $before) { Start-Sleep 1; Picture $name; return } }
  }
  "$name`: it doesn't open"
}
# A window that is all one color, for the hardest backgrounds.
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing, System.Drawing.Common, System.ComponentModel.Primitives, System.Windows.Forms.Primitives, System.Drawing.Primitives, System.Threading, System.Threading.Thread, System.Linq, System.Collections, System.Runtime -TypeDefinition @'
using System.Drawing; using System.Threading; using System.Windows.Forms;
public static class Sheet {
  static Form form; static Label label;
  public static void Show(string name, string color, string ink) {
    if (form == null) {
      var ready = new ManualResetEvent(false);
      var thread = new Thread(() => {
        form = new Form { FormBorderStyle = FormBorderStyle.None, StartPosition = FormStartPosition.Manual, Location = new Point(0, 0), Size = new Size(1024, 720), Text = "Sheet" };
        label = new Label { Dock = DockStyle.Fill, Font = new Font("Segoe UI", 15, FontStyle.Bold) }; form.Controls.Add(label);
        form.Shown += (s, e) => ready.Set(); Application.Run(form);
      });
      thread.SetApartmentState(ApartmentState.STA); thread.IsBackground = true; thread.Start(); ready.WaitOne(8000);
    }
    form.Invoke(new MethodInvoker(() => { form.BackColor = ColorTranslator.FromHtml(color); label.ForeColor = ColorTranslator.FromHtml(ink); label.Text = string.Concat(System.Linq.Enumerable.Repeat("What is behind the window can be anything: a page, a table, a film. ", 60)); form.Activate(); }));
  }
  public static void Hide() { if (form != null) form.Invoke(new MethodInvoker(() => form.WindowState = FormWindowState.Minimized)); }
}
'@
foreach ($light in 1, 0) {
  $name = if ($light) { 'light' } else { 'dark' }
  Set-ItemProperty $theme AppsUseLightTheme $light -Type DWord
  Set-ItemProperty $theme SystemUsesLightTheme $light -Type DWord
  Get-ChildItem $env:PASTEFLOW_DATA -Recurse -Filter '*.log' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
  Set-Content "$env:PASTEFLOW_DATA\settings.json" '{"welcome.done":"yes"}'
  $pasteflow = Start-Process $app.FullName '--background' -PassThru
  foreach ($wait in 1..60) { if ((LogText) -match '\[start\] ready') { break }; Start-Sleep -Milliseconds 500 }
  Start-Sleep 2
  foreach ($text in 'https://example.com/pricing?plan=pro', 'npm install --save-dev typescript', 'Hi Tom, the new price list is ready. See you on Friday at 14:30!', "Jane Doe`r`nHead of Ops at Acme, Inc.`r`nAustin, Texas") { Set-Clipboard $text; Start-Sleep -Milliseconds 900 }
  [Hands]::SetCursorPos(5, 5) | Out-Null
  foreach ($behind in @(@('white', '#FFFFFF', '#000000'), @('black', '#000000', '#FFFFFF'), @('red', '#E81123', '#FFFF00'), @('blue', '#0078D4', '#FFFFFF'))) {
    [Sheet]::Show($behind[0], $behind[1], $behind[2]); Start-Sleep 1
    OpenIt "$name-over-$($behind[0])"
    [Hands]::Chord(0x1B); Start-Sleep -Milliseconds 700
  }
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2
  OpenIt "$name-over-the-desktop"
  [Hands]::Chord(0x11, 0x4B); Start-Sleep 1 # Ctrl+K
  Picture "$name-over-the-desktop-actions"
  [Hands]::Chord(0x1B); Start-Sleep -Milliseconds 500; [Hands]::Chord(0x1B); Start-Sleep 1
  (New-Object -ComObject Shell.Application).UndoMinimizeAll(); Start-Sleep 1
  "$name`: still running $(-not $pasteflow.HasExited)"
  (LogText) -split "`n" | Select-Object -Last 8
  Stop-Process -Id $pasteflow.Id -Force -ErrorAction SilentlyContinue; Start-Sleep 2
}
