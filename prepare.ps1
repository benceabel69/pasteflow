# Gets one of GitHub's new Windows 11 machines ready for the tests: closes what it shows first, which would lie
# over the app or take the keyboard. It changes settings of Windows, so it's only for those machines.
$windows = Get-CimInstance Win32_OperatingSystem
"$($windows.Caption) $($windows.Version), $($windows.OSArchitecture)"
if ($windows.ProductType -ne 1 -or $env:GITHUB_ACTIONS -ne 'true') { 'Nothing to get ready here.'; exit 0 }

# It asks about privacy, over the whole desktop. Nothing is accepted: its window is closed.
$policy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OOBE'
New-Item $policy -Force | Out-Null
Set-ItemProperty $policy DisablePrivacyExperience 1 -Type DWord

# Something on it asks for WSL every minute or two, and Windows answers with a window that wants to install it.
$wsl = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\wsl.exe'
New-Item $wsl -Force | Out-Null
Set-ItemProperty $wsl Debugger "$env:SystemRoot\System32\systray.exe" # it ends at once and shows nothing
Get-Process WWAHost, wsl, wslhost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# The very first letters typed into the new Notepad change places, with or without PasteFlow. After that it's fine.
Add-Type -AssemblyName System.Windows.Forms
Start-Process notepad.exe
Start-Sleep 5
foreach ($letter in 'Getting Notepad ready'.ToCharArray()) { [System.Windows.Forms.SendKeys]::SendWait($letter); Start-Sleep -Milliseconds 20 }
Start-Sleep 2
Get-Process Notepad -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 1
Remove-Item "$env:LOCALAPPDATA\Packages\Microsoft.WindowsNotepad_8wekyb3d8bbwe\LocalState\TabState\*" -Force -ErrorAction SilentlyContinue

# The first screenshot asks whether the Snipping Tool may leave out Windows' border. "No" has the keyboard already.
Add-Type -Namespace PasteFlow -Name Front -MemberDefinition @'
[DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, System.Text.StringBuilder name, int size);
public static string Class() { var name = new System.Text.StringBuilder(256); GetClassName(GetForegroundWindow(), name, 256); return name.ToString(); }
'@
$asked = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\graphicsCaptureWithoutBorder\Microsoft.ScreenSketch_8wekyb3d8bbwe'
Start-Process ms-screenclip:
foreach ($try in 1..40) {
  Start-Sleep -Milliseconds 500
  if ([PasteFlow.Front]::Class() -eq 'Shell_SystemDialog') { Start-Sleep 1; [System.Windows.Forms.SendKeys]::SendWait(' '); Start-Sleep 2; break }
}
"The Snipping Tool may leave out the border: $((Get-ItemProperty $asked -ErrorAction SilentlyContinue).Value)"
[System.Windows.Forms.SendKeys]::SendWait('{ESC}') # closes the screenshot that was started for this
Start-Sleep 1
"In front: $([PasteFlow.Front]::Class())"
exit 0
