Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
[xml]$layout=Get-Content -LiteralPath (Join-Path $script:Root 'UI\MainWindow.xaml') -Raw
$reader=New-Object System.Xml.XmlNodeReader $layout
$window=[System.Windows.Markup.XamlReader]::Load($reader)
$controls=@{}; foreach ($n in @('Tabs','Hardware','Status','Log','Run','Restore','SelectTab','Clear','SavePreset','LoadPreset','Resume','OpenLogs','OpenCache')) { $controls[$n]=$window.FindName($n) }
$script:Checks=@{}; $script:Labels=@{}; $script:JobProcess=$null; $script:CurrentJob=$null
$script:PendingFile=Join-Path $script:DataRoot 'pending.json'; $script:PresetFile=Join-Path $script:DataRoot 'preset.json'
$controls.Hardware.Text='Windows 11 x64 / '+[Environment]::OSVersion.Version.Build
try { $cpu=(Get-CimInstance Win32_Processor | Select-Object -First 1).Name; $controls.Hardware.Text=$cpu.Trim()+' / Windows 11' } catch {}
function Update-Selection { $count=@($script:Checks.Values | Where-Object IsChecked).Count; $controls.Status.Text="$count selected | No changes until Run selected." }
foreach ($tabName in @('Drivers','Software','Tweaks','NVIDIA','Tools','Maintenance')) {
    $tab=New-Object System.Windows.Controls.TabItem; $tab.Header=$tabName
    $scroll=New-Object System.Windows.Controls.ScrollViewer; $scroll.VerticalScrollBarVisibility='Auto'
    $panel=New-Object System.Windows.Controls.StackPanel; $panel.Margin='6,5,6,5'; $scroll.Content=$panel; $tab.Content=$scroll
    foreach ($item in @($script:Catalog | Where-Object Tab -eq $tabName)) {
        $row=New-Object System.Windows.Controls.Grid; $row.Margin='0,0,0,5'; $row.Background='#202020'
        $c1=New-Object System.Windows.Controls.ColumnDefinition; $c1.Width='Auto'; $c2=New-Object System.Windows.Controls.ColumnDefinition; $c2.Width='*'; $c3=New-Object System.Windows.Controls.ColumnDefinition; $c3.Width='Auto'; $row.ColumnDefinitions.Add($c1);$row.ColumnDefinitions.Add($c2);$row.ColumnDefinitions.Add($c3)
        $cb=New-Object System.Windows.Controls.CheckBox; $cb.Margin='14,0,14,0'; $cb.ToolTip=$item.Hint; $cb.Add_Checked({Update-Selection}); $cb.Add_Unchecked({Update-Selection}); $script:Checks[$item.Id]=$cb; [void]$row.Children.Add($cb)
        $body=New-Object System.Windows.Controls.StackPanel; $body.Margin='0,9,10,9'; [System.Windows.Controls.Grid]::SetColumn($body,1)
        $name=New-Object System.Windows.Controls.TextBlock; $name.Text=$item.Name; $name.FontSize=14; $name.FontWeight='SemiBold'; [void]$body.Children.Add($name)
        $hint=New-Object System.Windows.Controls.TextBlock; $hint.Text=$item.Hint; $hint.Foreground='#999999'; $hint.FontSize=11; $hint.Margin='0,3,0,0'; [void]$body.Children.Add($hint); [void]$row.Children.Add($body)
        $label=New-Object System.Windows.Controls.TextBlock; $label.Text=$item.Mode; $label.Foreground='#888888';$label.Margin='8,0,14,0'; $label.VerticalAlignment='Center'; $label.FontSize=11; [System.Windows.Controls.Grid]::SetColumn($label,2); [void]$row.Children.Add($label); $script:Labels[$item.Id]=$label
        [void]$panel.Children.Add($row)
    }
    [void]$controls.Tabs.Items.Add($tab)
}
$controls.Tabs.SelectedIndex=0
function Get-SelectedIds { @($script:Catalog | Where-Object { $script:Checks[$_.Id].IsChecked } | ForEach-Object Id) }
function Set-Busy([bool]$Busy) {
    foreach ($n in @('Tabs','Run','Restore','SelectTab','Clear','SavePreset','LoadPreset','Resume')) { $controls[$n].IsEnabled=!$Busy }
    if (!$Busy) { $controls.Resume.IsEnabled=Test-Path -LiteralPath $script:PendingFile }
}
function Start-PrismJob([string[]]$Ids,[bool]$RestoreMode) {
    if (!$Ids.Count) { $controls.Status.Text='Select at least one item.';return }
    if ($RestoreMode) { $Ids=@($script:Catalog | Where-Object { $_.Id -in $Ids -and $_.Restore } | ForEach-Object Id); if (!$Ids.Count){$controls.Status.Text='No supported restore selected.';return} }
    $names=@($script:Catalog | Where-Object Id -in $Ids | ForEach-Object Name)
    $action=if($RestoreMode){'Restore'}else{'Run'}
    $msg="$action the following items?`n`n"+($names -join "`n")+"`n`nA separate console will display prompts. No automatic reboot."
    if ([System.Windows.MessageBox]::Show($msg,'PRISM','YesNo','Question') -ne 'Yes') {return}
    $script:CurrentJob=Join-Path $script:Logs ((Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6)+'.json')
    Save-Json @{Ids=@($Ids);Restore=$RestoreMode} $script:CurrentJob
    Save-Json @{Ids=@($Ids);Restore=$RestoreMode;Job=$script:CurrentJob} $script:PendingFile
    $script:JobProcess=Start-Process (Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $script:Root 'PRISM.ps1')+'" -Worker -JobFile "'+$script:CurrentJob+'"') -PassThru
    Set-Busy $true; $controls.Status.Text='Running. Follow prompts in the console.'; $controls.Log.Text='Starting worker...'
}
$controls.SelectTab.Add_Click({$t=[string]$controls.Tabs.SelectedItem.Header; foreach($i in $script:Catalog | Where-Object Tab -eq $t){if($i.Id -ne 'MNT-003'){$script:Checks[$i.Id].IsChecked=$true}}})
$controls.Clear.Add_Click({foreach($c in $script:Checks.Values){$c.IsChecked=$false}})
$controls.SavePreset.Add_Click({$ids=@(Get-SelectedIds | Where-Object {$_ -notmatch '^(MNT|PTL|DRV)-' -and $_ -notin @('NVD-002','NVD-003','NVD-004')}); Save-Json @{Ids=$ids} $script:PresetFile; $controls.Status.Text='Preset saved (excludes drivers, portable tools, cleanup and manual display).'} )
$controls.LoadPreset.Add_Click({if(Test-Path -LiteralPath $script:PresetFile){$p=Get-Content -LiteralPath $script:PresetFile -Raw|ConvertFrom-Json;foreach($i in $script:Catalog){$script:Checks[$i.Id].IsChecked=$i.Id -in $p.Ids}}else{$controls.Status.Text='No saved preset.'}})
$controls.Run.Add_Click({try{Start-PrismJob @(Get-SelectedIds) $false}catch{$controls.Status.Text=$_.Exception.Message}})
$controls.Restore.Add_Click({try{Start-PrismJob @(Get-SelectedIds) $true}catch{$controls.Status.Text=$_.Exception.Message}})
$controls.Resume.Add_Click({try{if(Test-Path -LiteralPath $script:PendingFile){$p=Get-Content -LiteralPath $script:PendingFile -Raw|ConvertFrom-Json; $st=[IO.Path]::ChangeExtension($p.Job,'.state.json'); if(Test-Path -LiteralPath $st){$s=Get-Content -LiteralPath $st -Raw|ConvertFrom-Json; Start-PrismJob @($s.Remaining) ([bool]$p.Restore)}else{Start-PrismJob @($p.Ids) ([bool]$p.Restore)}}}catch{$controls.Status.Text=$_.Exception.Message}})
$controls.OpenLogs.Add_Click({Start-Process explorer.exe $script:Logs});$controls.OpenCache.Add_Click({Start-Process explorer.exe $script:Cache})
$timer=New-Object System.Windows.Threading.DispatcherTimer; $timer.Interval=[TimeSpan]::FromSeconds(1)
$timer.Add_Tick({
    if(!$script:JobProcess){return}
    try {
        $lf=[IO.Path]::ChangeExtension($script:CurrentJob,'.log'); if(Test-Path -LiteralPath $lf){$controls.Log.Text=(Get-Content -LiteralPath $lf -Tail 100) -join "`r`n";$controls.Log.ScrollToEnd()}
        $sf=[IO.Path]::ChangeExtension($script:CurrentJob,'.state.json');$s=$null
        if(Test-Path -LiteralPath $sf){$s=Get-Content -LiteralPath $sf -Raw|ConvertFrom-Json;foreach($r in $s.Results){if($script:Labels.ContainsKey($r.Id)){$script:Labels[$r.Id].Text=$r.Status;$script:Labels[$r.Id].Foreground=if($r.Status -eq 'Failed'){'#E39999'}elseif($r.Status -eq 'Completed'){'#9EC3AA'}else{'#C7B38C'}}}}
        if($script:JobProcess.HasExited){
            $script:JobProcess=$null
            if($s -and $s.Done -and !$s.Remaining.Count){Remove-Item -LiteralPath $script:PendingFile -ErrorAction SilentlyContinue}
            Set-Busy $false; $controls.Status.Text=if($s -and $s.Restart){'Restart requested. Resume pending after restarting.'}elseif($s -and $s.Done){'Batch finished. Review failed and manual items.'}else{'Worker stopped unexpectedly. Review logs before resuming.'}
        }
    } catch { $controls.Status.Text='Reading status: '+$_.Exception.Message }
})
$window.Add_Closing({param($sender,$e) if($script:JobProcess -and !$script:JobProcess.HasExited){$e.Cancel=$true;[void][System.Windows.MessageBox]::Show('Wait for the running batch or close its console first.','PRISM')} })
Set-Busy $false; $timer.Start(); try{[void]$window.ShowDialog()}finally{$timer.Stop()}
