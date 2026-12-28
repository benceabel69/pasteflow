# After a release: an installed older version has to update itself from the real website, with nobody pressing anything.
# How to run it: put it as probe.ps1 on the branch windows-lab of the public repo benceabel69/pasteflow (docs/WINDOWS.md).
# The older version is OLD below. It takes about 7 minutes, because an update waits until nobody has used the PC for five.
$OLD = '0.3.0.5'
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null
$exe = "$env:LOCALAPPDATA\Programs\PasteFlow\app\PasteFlow.exe"
$data = "$env:LOCALAPPDATA\PasteFlow"
$sentence = 'The sentence from before the update 4821'
$failed = 0
# Nothing found is $null. 0 means it was there at once, so ask for -ne $null, not for the number.
function Check($name, $ok) { Write-Host "  $(if ($ok) { 'ok     ' } else { 'FAILED ' }) $name"; if (-not $ok) { $script:failed++ } }
function Installed { (Get-Item $exe -ErrorAction SilentlyContinue).VersionInfo.FileVersion }
function Until($seconds, $what) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.Elapsed.TotalSeconds -lt $seconds) {
        if (& $what) { return [math]::Round($clock.Elapsed.TotalSeconds, 1) }
        Start-Sleep -Milliseconds 500
    }
    return $null
}
function IsKept($text) {
    foreach ($name in 'history.db', 'history.db-wal') {
        try {
            $file = [IO.File]::Open("$data\$name", 'Open', 'Read', 'ReadWrite, Delete')
            $bytes = New-Object byte[] $file.Length; $null = $file.Read($bytes, 0, $bytes.Length); $file.Dispose()
            if ([Text.Encoding]::UTF8.GetString($bytes).Contains($text)) { return $true }
        } catch { }
    }
    return $false
}
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public static class OnScreen {
    delegate bool Each(IntPtr window, IntPtr nothing);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each each, IntPtr nothing);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr window, StringBuilder text, int most);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr window, uint message, IntPtr a, IntPtr b);
    public static int PasteFlow(uint process, bool close) {
        int found = 0;
        EnumWindows((window, nothing) => {
            uint owner; var text = new StringBuilder(100); GetWindowThreadProcessId(window, out owner); GetWindowText(window, text, 100);
            if (owner == process && IsWindowVisible(window) && text.ToString() == "PasteFlow") { found++; if (close) PostMessage(window, 0x0010, IntPtr.Zero, IntPtr.Zero); }
            return true;
        }, IntPtr.Zero);
        return found;
    }
}
'@
function Windows($what) {
    $app = Get-Process PasteFlow -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($app) { [OnScreen]::PasteFlow($app.Id, $what -eq 'close') } else { 0 }
}
function Picture($name) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $area = [Windows.Forms.SystemInformation]::VirtualScreen
    $picture = New-Object Drawing.Bitmap $area.Width, $area.Height
    $drawing = [Drawing.Graphics]::FromImage($picture)
    try { $drawing.CopyFromScreen($area.Location, [Drawing.Point]::Empty, $area.Size); $picture.Save("$out\$name.png") } catch { "no picture: $_" }
}

$feed = Invoke-RestMethod https://pasteflow.ai/downloads/latest-windows.json
$new = "$($feed.version).$($feed.build)"
"The website offers $new"
curl.exe -sSfL -o old.exe "https://github.com/benceabel69/pasteflow/releases/download/windows-v$($OLD.Substring(0, $OLD.LastIndexOf('.')))/PasteFlow-Setup.exe"
$setup = Start-Process .\old.exe -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=$out\install.log" -PassThru
$null = $setup.Handle
$null = $setup.WaitForExit(180000)
Check "The older version is installed: $(Installed), exit code $($setup.ExitCode)" ((Installed) -eq $OLD)
Check 'It runs' ($null -ne (Until 30 { Get-Process PasteFlow -ErrorAction SilentlyContinue }))
# A new person's first window. Updates wait until it was closed. Since 0.3.0 it's inside PasteFlow's own window, which isn't in the
# taskbar, so CloseMainWindow doesn't find it.
$closed = if ($null -ne (Until 60 { Windows 'count' })) { $null = Windows 'close'; Until 20 { (Windows 'count') -eq 0 } }
Check "The welcome was closed, after $closed s" ($null -ne $closed)
Start-Sleep 2
Set-Clipboard $sentence
Check 'What is copied is kept' ($null -ne (Until 20 { IsKept $sentence }))
$took = Until 420 { (Installed) -eq $new -and (Get-Process PasteFlow -ErrorAction SilentlyContinue) }
Check "It updated itself to $(Installed), after $took s" ($null -ne $took)
Start-Sleep 15
Check 'It runs, once' (@(Get-Process PasteFlow -ErrorAction SilentlyContinue).Count -eq 1)
Check 'What was copied before is still there' (IsKept $sentence)
Set-Clipboard 'Copied after the update 4822'
Check 'It goes on keeping what is copied' ($null -ne (Until 20 { IsKept 'Copied after the update 4822' }))
$log = Get-Content "$data\logs\pasteflow.log" -ErrorAction SilentlyContinue
Check 'No errors in its log' (-not ($log | Select-String ' ERROR ' -SimpleMatch))
$log | Select-String 'update|start\]| ERROR | WARN ' | Select-Object -First 40 | ForEach-Object { "    $_" }
Picture 'after-the-update'
Copy-Item "$data\logs\*" $out -ErrorAction SilentlyContinue
exit $failed
