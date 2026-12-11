function Invoke-PowerCfg([string[]]$Arguments) {
    $result=& powercfg.exe @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "powercfg $($Arguments -join ' ') failed: $result" }
    $result
}
function Get-PowerPlans {
    foreach ($line in (Invoke-PowerCfg @('/list'))) {
        if ($line -match '(?i)([0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12})\s+\((.*)\)\s*\*?\s*$') { [pscustomobject]@{Guid=$Matches[1].ToLowerInvariant();Name=$Matches[2]} }
    }
}
function Get-ActivePowerGuid {
    $line=(Invoke-PowerCfg @('/getactivescheme')) -join ' '
    if ($line -match '(?i)[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}') { return $Matches[0].ToLowerInvariant() }
    throw 'Could not identify active plan.'
}
$script:Plans=@(
    @{File='POWER.pow';Name='Low latency & High performance - IDLE Enabled!';Guid='fdd672ea-ea77-4b2f-b4a6-040a54d50801'},
    @{File='POWER2.pow';Name='Low latency & High performance - IDLE Disabled!';Guid='fdd672ea-ea77-4b2f-b4a6-040a54d50802'}
)
$script:DefaultPlans=@('381b4222-f694-41f0-9685-ff5bb260df2e','a1841308-3541-4fab-bc81-f71556f20b4a','8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c','e9a42b02-d5df-448d-aa00-03f14749eb61')
function Install-PowerPlans {
    $folder=Join-Path $script:Backup 'PWR-001'; [void](New-Item -ItemType Directory -Path $folder -Force)
    $stateFile=Join-Path $folder 'state.json'
    $before=@(Get-PowerPlans); $active=Get-ActivePowerGuid
    foreach ($plan in $script:Plans) { if (!(Test-Path -LiteralPath (Join-Path $script:Root "Assets\PowerPlans\$($plan.File)"))) { throw 'Missing original power plan.' } }
    if (!(Test-Path -LiteralPath $stateFile)) {
        $defaults=@($before | Where-Object Guid -in $script:DefaultPlans)
        foreach ($p in $defaults) { Invoke-PowerCfg @('/export',(Join-Path $folder ($p.Guid+'.pow')),$p.Guid) | Out-Null }
        Save-Json @{Active=$active;Original=@($before.Guid);Created=@();Defaults=@($defaults.Guid)} $stateFile
    }
    $state=Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    $chosen=@()
    foreach ($plan in $script:Plans) {
        $now=@(Get-PowerPlans)
        $same=@($now | Where-Object { $_.Guid -eq $plan.Guid })
        if ($same.Count -and $same[0].Name -ne $plan.Name) { throw 'Reserved power plan GUID collision.' }
        $match=@($now | Where-Object { $_.Name -eq $plan.Name -and $_.Guid -notin $script:DefaultPlans })
        if ($match.Count) { $guid=$match[0].Guid } else {
            $guid=$plan.Guid
            if ($guid -notin $state.Original -and $guid -notin $state.Created) { $state.Created=@($state.Created)+$guid; Save-Json $state $stateFile }
            Invoke-PowerCfg @('/import',(Join-Path $script:Root "Assets\PowerPlans\$($plan.File)"),$guid) | Out-Null
        }
        if (@(Get-PowerPlans | Where-Object { $_.Guid -eq $guid -and $_.Name -eq $plan.Name }).Count -ne 1) { throw 'Plan verification failed.' }
        $chosen+=$guid; Write-PrismLog "Verified $($plan.Name)"
    }
    $activeIndex=0
    if ((Read-Host 'Active power plan: [1] IDLE ON (default), [2] IDLE OFF') -eq '2') { $activeIndex=1 }
    Invoke-PowerCfg @('/setactive',$chosen[$activeIndex]) | Out-Null
    if ((Get-ActivePowerGuid) -ne $chosen[$activeIndex]) { throw 'Active plan verification failed.' }
    foreach ($p in @(Get-PowerPlans | Where-Object Guid -in $script:DefaultPlans)) {
        $file=Join-Path $folder ($p.Guid+'.pow')
        if (!(Test-Path -LiteralPath $file)) { Invoke-PowerCfg @('/export',$file,$p.Guid) | Out-Null }
        if ($p.Guid -notin $state.Defaults) { $state.Defaults=@($state.Defaults)+$p.Guid; Save-Json $state $stateFile }
        Invoke-PowerCfg @('/delete',$p.Guid) | Out-Null; Write-PrismLog "Removed standard plan $($p.Name)"
    }
    foreach ($p in @(Get-PowerPlans)) { Write-PrismLog "Remaining: $($p.Name)" }
}
function Restore-PowerPlans {
    $folder=Join-Path $script:Backup 'PWR-001'; $stateFile=Join-Path $folder 'state.json'
    if (!(Test-Path -LiteralPath $stateFile)) { Write-PrismLog 'No power plan backup.'; return }
    $state=Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    foreach ($id in $state.Defaults) {
        if ($id -notin @(Get-PowerPlans | ForEach-Object Guid)) { Invoke-PowerCfg @('/import',(Join-Path $folder ($id+'.pow')),$id) | Out-Null }
    }
    if ($state.Active -notin @(Get-PowerPlans | ForEach-Object Guid)) { throw 'Original active plan missing; custom plans preserved.' }
    Invoke-PowerCfg @('/setactive',$state.Active) | Out-Null
    foreach ($id in $state.Created) {
        if ($id -ne $state.Active -and $id -in @(Get-PowerPlans | ForEach-Object Guid)) { Invoke-PowerCfg @('/delete',$id) | Out-Null }
    }
    Remove-Item -LiteralPath $stateFile; Write-PrismLog 'Original power plans restored.'
}
