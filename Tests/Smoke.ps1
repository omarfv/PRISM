#Requires -Version 5.1
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
& (Join-Path $root 'PRISM.ps1') -ValidateOnly
. (Join-Path $root 'Modules\Catalog.ps1')
if ($script:Catalog.Count -ne 30) { throw 'Expected 30 catalog entries.' }
if (@($script:Catalog.Id | Sort-Object -Unique).Count -ne 30) { throw 'Duplicate IDs.' }
foreach ($f in @('Assets\PowerPlans\POWER.pow','Assets\PowerPlans\POWER2.pow','Assets\NVIDIA\framesync.nip','Assets\NVIDIA\framesync.import.nip')) { if (!(Test-Path -LiteralPath (Join-Path $root $f))) { throw "Missing $f" } }
[xml]$profile=Get-Content -LiteralPath (Join-Path $root 'Assets\NVIDIA\framesync.import.nip') -Raw
if (@($profile.ArrayOfProfile.Profile.Settings.ProfileSetting).Count -ne 24) { throw 'Unexpected profile settings count.' }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
[xml]$layout=Get-Content -LiteralPath (Join-Path $root 'UI\MainWindow.xaml') -Raw
$reader=New-Object System.Xml.XmlNodeReader $layout
$win=[System.Windows.Markup.XamlReader]::Load($reader)
foreach ($name in @('Tabs','Run','Restore','Log','Status','SavePreset','Resume')) { if (!$win.FindName($name)) { throw "Missing UI control $name" } }
Write-Host 'Smoke checks passed (catalog, source assets, XAML construction). No system actions executed.'
