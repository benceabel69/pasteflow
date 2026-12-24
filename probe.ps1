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

$dwm = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
New-Item $dwm -ErrorAction SilentlyContinue | Out-Null
Set-ItemProperty $dwm ForceEffectMode 2 -Type DWord
Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize' EnableTransparency 1 -Type DWord
Stop-Process -Name dwm -Force
Start-Sleep 8
"dwm: $((Get-Process dwm -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Id) since $($_.StartTime)" }) -join ', ')"
Picture '1-notepad-after'

$env:PASTEFLOW_DEV = '1'
$env:PASTEFLOW_DATA = "$env:RUNNER_TEMP\pf-data"
$env:PASTEFLOW_SERVER = 'http://127.0.0.1:9'
New-Item -ItemType Directory -Force $env:PASTEFLOW_DATA | Out-Null
$theme = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'
foreach ($light in 1, 0) {
  $name = if ($light) { 'light' } else { 'dark' }
  Set-ItemProperty $theme AppsUseLightTheme $light -Type DWord
  Set-ItemProperty $theme SystemUsesLightTheme $light -Type DWord
  Set-Content "$env:PASTEFLOW_DATA\settings.json" '{"welcome.done":"yes"}'
  $pasteflow = Start-Process $app.FullName '--background' -PassThru
  Start-Sleep 5
  foreach ($text in 'https://example.com/pricing?plan=pro', 'npm install --save-dev typescript', 'Hi Tom, the new price list is ready. See you on Friday at 14:30!', "Jane Doe`r`nHead of Ops at Acme, Inc.`r`nAustin, Texas") { Set-Clipboard $text; Start-Sleep -Milliseconds 900 }
  [Hands]::SetCursorPos(5, 5) | Out-Null
  [Hands]::TwiceCtrl(); Start-Sleep 2
  Picture "2-$name-over-windows"
  [Hands]::Chord(0x11, 0x4B); Start-Sleep 1 # Ctrl+K
  Picture "3-$name-actions"
  [Hands]::Chord(0x1B); Start-Sleep -Milliseconds 500; [Hands]::Chord(0x1B); Start-Sleep 1
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2
  [Hands]::TwiceCtrl(); Start-Sleep 2
  Picture "4-$name-over-the-desktop"
  [Hands]::Chord(0x1B); Start-Sleep 1
  (New-Object -ComObject Shell.Application).UndoMinimizeAll(); Start-Sleep 1
  "$name`: still running $(-not $pasteflow.HasExited)"
  Get-ChildItem $env:PASTEFLOW_DATA -Recurse -Filter '*.log' | ForEach-Object { Get-Content $_.FullName -Tail 6 }
  Stop-Process -Id $pasteflow.Id -Force -ErrorAction SilentlyContinue; Start-Sleep 2
}
