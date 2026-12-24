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

# On its very first start the new Notepad mixes up the first letters typed into it, with or without PasteFlow.
Start-Process notepad.exe
Start-Sleep 5
Get-Process Notepad -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# The first screenshot asks whether the Snipping Tool may leave out Windows' border. No.
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms
$element = [System.Windows.Automation.AutomationElement]
function Find($where, $scope, $property, $value) {
  $where.FindFirst($scope, [System.Windows.Automation.PropertyCondition]::new($property, $value))
}
Start-Process ms-screenclip:
$answer = $null
foreach ($try in 1..30) {
  Start-Sleep -Milliseconds 500
  $question = Find $element::RootElement Children $element::ClassNameProperty 'Shell_SystemDialog'
  if ($question -and ($answer = Find $question Descendants $element::NameProperty 'No')) { break }
}
if ($answer) {
  "It asked: $($question.Current.Name)"
  $answer.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
  Start-Sleep 2
} else { 'The Snipping Tool asked nothing.' }
[System.Windows.Forms.SendKeys]::SendWait('{ESC}') # closes the screenshot that was started for this
Start-Sleep 1
exit 0
