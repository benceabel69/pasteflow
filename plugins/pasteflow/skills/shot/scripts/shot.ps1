# Prints the newest screenshots on this PC, newest first: age, a tab, the path.
#
#   shot.ps1 [how many, 1 to 10]
#
# Set SCREENSHOT_DIR to look in one folder of your own. The script reads file names and dates only.
param([int]$Count = 1)

$Count = [Math]::Max(1, [Math]::Min(10, $Count))
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

if ($env:SCREENSHOT_DIR) {
    $folder = $env:SCREENSHOT_DIR
} else {
    # The Snipping Tool and Win+PrtScn save here. The folder can be moved, to OneDrive for example.
    $shellFolders = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
    $moved = (Get-ItemProperty -Path $shellFolders -ErrorAction SilentlyContinue).'{B7BEDE81-DF94-4682-A7D8-57A52620B86F}'
    if ($moved) { $folder = [Environment]::ExpandEnvironmentVariables($moved) }
    else { $folder = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'Screenshots' }
}

$pictures = '.png', '.jpg', '.jpeg', '.gif', '.webp'
$files = @(Get-ChildItem -LiteralPath $folder -File -ErrorAction SilentlyContinue |
    Where-Object { $pictures -contains $_.Extension.ToLowerInvariant() } |
    Sort-Object LastWriteTime -Descending | Select-Object -First $Count)

if ($files.Count -eq 0) {
    Write-Output "No screenshots found. Looked in: $folder"
    Write-Output "If they're saved somewhere else, set SCREENSHOT_DIR to that folder."
    exit 0
}

foreach ($file in $files) {
    $age = (Get-Date) - $file.LastWriteTime
    if ($age.TotalMinutes -lt 1) { $text = 'less than a minute ago' }
    else {
        if ($age.TotalHours -lt 1) { $number = [int][Math]::Floor($age.TotalMinutes); $unit = 'minute' }
        elseif ($age.TotalDays -lt 1) { $number = [int][Math]::Floor($age.TotalHours); $unit = 'hour' }
        else { $number = [int][Math]::Floor($age.TotalDays); $unit = 'day' }
        if ($number -ne 1) { $unit += 's' }
        $text = "$number $unit ago"
    }
    Write-Output "$text`t$($file.FullName)"
}
