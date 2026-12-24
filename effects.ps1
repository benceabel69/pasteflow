# Round corners, shadows and backgrounds one can see through. Without a graphics card Windows 11 leaves them out,
# and this value forces them.
$dwm = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
New-Item $dwm -ErrorAction SilentlyContinue | Out-Null
Set-ItemProperty $dwm ForceEffectMode 2 -Type DWord
Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize' EnableTransparency 1 -Type DWord
Stop-Process -Name dwm -Force # it starts again by itself
Start-Sleep 8
"dwm: $((Get-Process dwm -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Id) since $($_.StartTime)" }) -join ', ')"
