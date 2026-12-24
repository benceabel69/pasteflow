# One question about PowerToys on Windows 11, without PasteFlow: its Find My Mouse opens with two taps of the left Ctrl key.
# Is that on from the start, is the right key free, and does any other key right behind the second tap end it at once?
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null
./prepare.ps1

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Threading;
public static class Taps {
  [StructLayout(LayoutKind.Sequential)] public struct KeyInput { public ushort Key; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
  [StructLayout(LayoutKind.Explicit, Size = 32)] public struct Data { [FieldOffset(0)] public KeyInput Key; }
  [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public Data Data; }
  [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Input[] inputs, int size);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  static void Send(ushort key, bool up) {
    var i = new Input[1]; i[0].Type = 1; i[0].Data.Key.Key = key;
    i[0].Data.Key.Scan = (ushort)(key == 0xA2 || key == 0xA3 ? 0x1D : 0);
    i[0].Data.Key.Flags = (up ? 2u : 0) | (key == 0xA3 ? 1u : 0);
    SendInput(1, i, Marshal.SizeOf(typeof(Input)));
  }
  public static void Tap(ushort key) { Send(key, false); Thread.Sleep(40); Send(key, true); }
  public static void Twice(ushort ctrl, ushort behind) {
    Send(ctrl, false); Thread.Sleep(60); Send(ctrl, true); Thread.Sleep(90);
    Send(ctrl, false); if (behind != 0) { Send(behind, false); Send(behind, true); }
    Thread.Sleep(60); Send(ctrl, true);
  }
}
'@

function Picture($name) {
  $size = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $picture = [System.Drawing.Bitmap]::new($size.Width, $size.Height)
  $graphics = [System.Drawing.Graphics]::FromImage($picture)
  $graphics.CopyFromScreen(0, 0, 0, 0, $picture.Size)
  $sum = 0; $count = 0
  for ($x = 20; $x -lt $size.Width; $x += 40) { for ($y = 20; $y -lt $size.Height; $y += 40) { $sum += $picture.GetPixel($x, $y).GetBrightness(); $count++ } }
  if ($name) { $picture.Save((Join-Path $out "$name.png")) }
  $graphics.Dispose(); $picture.Dispose()
  [math]::Round($sum / $count, 3)
}

$url = 'https://github.com/microsoft/PowerToys/releases/download/v0.103.3551/PowerToysUserSetup-0.103.3551.0-arm64.exe'
Invoke-WebRequest $url -OutFile "$env:RUNNER_TEMP\powertoys.exe"
$clock = [Diagnostics.Stopwatch]::StartNew()
$setup = Start-Process "$env:RUNNER_TEMP\powertoys.exe" '/quiet /norestart' -PassThru
$setup.WaitForExit(240000) | Out-Null
"installed: $($setup.ExitCode) after $([int]$clock.Elapsed.TotalSeconds) s"
$exe = $null
foreach ($try in 1..40) {
  $exe = Get-ChildItem "$env:LOCALAPPDATA\PowerToys", "$env:LOCALAPPDATA\Programs", "$env:ProgramFiles\PowerToys" -Filter PowerToys.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($exe) { break }
  Start-Sleep 3
}
"program: $($exe.FullName) after $([int]$clock.Elapsed.TotalSeconds) s"
if (-not $exe) {
  Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object DisplayName -like '*PowerToys*' | Format-List DisplayName, InstallLocation, UninstallString
  Get-ChildItem "$env:TEMP" -Filter 'PowerToys*' -ErrorAction SilentlyContinue | ForEach-Object { "log: $($_.FullName)"; Get-Content $_.FullName -Tail 25 -ErrorAction SilentlyContinue }
  exit 1
}
Start-Sleep 5
if (-not (Get-Process PowerToys -ErrorAction SilentlyContinue)) { Start-Process $exe.FullName }
Start-Sleep 20
"running: $((Get-Process | Where-Object Name -like 'PowerToys*' | ForEach-Object Name | Sort-Object -Unique) -join ', ')"
Picture '0-started' | Out-Null
Get-Process PowerToys.Settings, PowerToys.OOBE -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
$settings = "$env:LOCALAPPDATA\Microsoft\PowerToys"
"general: $((Get-Content "$settings\settings.json" -Raw -ErrorAction SilentlyContinue) -replace '\s+', ' ')"
"its own: $((Get-Content "$settings\FindMyMouse\settings.json" -Raw -ErrorAction SilentlyContinue) -replace '\s+', ' ')"
Start-Sleep 2

[Taps]::SetCursorPos(500, 380) | Out-Null
foreach ($round in 1..2) {
  foreach ($case in @(@('left', 0xA2, 0), @('right', 0xA3, 0), @('left-then-E8', 0xA2, 0xE8), @('left-then-FF', 0xA2, 0xFF))) {
    Start-Sleep -Milliseconds 1500
    $before = Picture $null
    [Taps]::Twice($case[1], $case[2])
    $said = foreach ($wait in 40, 250, 500, 700) { Start-Sleep -Milliseconds $wait; Picture "$round-$($case[0])-$wait" }
    "$round $($case[0].PadRight(14)) before $before, then $($said -join ', ')"
    [Taps]::Tap(0x1B)
  }
}
