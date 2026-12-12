#Requires -Version 7.0
param([string]$GamePath)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$approval=Get-Content -LiteralPath (Join-Path $root 'release-acceptance.json') -Raw | ConvertFrom-Json
$dll=Join-Path $root 'package/BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll'
if((Get-FileHash -LiteralPath $dll).Hash -ne $approval.dllHash){throw '发布负载已改变，验收失效。'}
foreach($item in $approval.sourceHashes.PSObject.Properties){if((Get-FileHash -LiteralPath (Join-Path $root $item.Name)).Hash -ne $item.Value){throw "源码已改变，验收失效：$($item.Name)"}}
if(!$GamePath){$steamPath=(Get-ItemProperty 'HKCU:/Software/Valve/Steam').SteamPath;$GamePath=Join-Path $steamPath 'steamapps/common/Kingdom Two Crowns'}
# 以游戏元数据选择已审核的完整清单，变体内新增或缺失的类型仍由专项门禁拒绝。
$native=Join-Path $GamePath 'BepInEx/interop/Assembly-CSharp.dll'
Add-Type -Path (Join-Path $GamePath 'BepInEx/core/Mono.Cecil.dll')
$assembly=[Mono.Cecil.AssemblyDefinition]::ReadAssembly($native)
try{$variant=if($assembly.MainModule.GetType('AnubisStatue')){'Pharaoh'}else{'Legacy'}}
finally{$assembly.Dispose()}
$pwsh=(Get-Command pwsh.exe -CommandType Application | Select-Object -First 1).Source
foreach($script in @('test-map-cache.ps1','test-season-outlook.ps1','test-hud-road.ps1','test-hud-map-footer.ps1','test-hud-drag.ps1','test-hud-spacing.ps1','test-hud-metrics.ps1','test-hud-paint.ps1')){
    & $pwsh -NoProfile -File (Join-Path $root $script)
    if($LASTEXITCODE -ne 0){throw "HUD 自动门禁失败：$script"}
}
foreach($script in @('test.ps1','test-day-clock.ps1','test-clock-reader.ps1','test-clock-stability.ps1','test-clock-trace.ps1','test-cross-theme.ps1','test-native-lifetime.ps1','test-pharaoh-content.ps1','test-structure-reader.ps1','test-clock-settings.ps1','test-assist.ps1','test-purse-visibility.ps1','test-wallet-travel.ps1','test-continuous-purchase.ps1','test-continuous-purchase-adapter.ps1','test-continuous-purchase-native-coverage.ps1','test-continuous-purchase-trace.ps1','test-hud-layout.ps1','test-hud-footer.ps1','test-hud-columns.ps1','test-performance.ps1','test-performance-scan.ps1','test-client-scene.ps1','test-display-organization.ps1','test-display-preferences.ps1','test-setting-actions.ps1','test-input-layout.ps1','test-input-release.ps1','test-multiplayer-routing.ps1','test-multiplayer-recovery.ps1','test-map.ps1','test-map-layout.ps1','test-localization.ps1','test-population.ps1','test-population-role.ps1','test-target-proximity.ps1','test-catalog-native.ps1','test-statues.ps1','test-content-accuracy.ps1','test-mount-content.ps1','test-wall-conversion.ps1','test-catalog-location.ps1','audit.ps1')){
    $options=@()
    switch($script){
        'test-continuous-purchase-native-coverage.ps1' {$options=@('-GamePath',$GamePath,'-AssemblyPath',$native,'-Variant',$variant)}
        'test-mount-content.ps1' {$options=@('-NativeAssembly',$native,'-Variant',$variant)}
        'test-pharaoh-content.ps1' {if($variant -eq 'Pharaoh'){$options=@('-NativeAssembly',$native)}}
        'test-structure-reader.ps1' {$options=@('-NativeAssembly',$native)}
        'test-clock-settings.ps1' {$options=@('-GamePath',$GamePath)}
        'audit.ps1' {$options=@('-GamePath',$GamePath)}
    }
    & $pwsh -NoProfile -File (Join-Path $root $script) @options
    if($LASTEXITCODE -ne 0){throw "自动门禁失败：$script"}
}
$pending=@($approval.manual.PSObject.Properties | Where-Object Value -ne 'passed')
if($pending.Count){throw ('人工验收未完成，禁止发布：'+(($pending | ForEach-Object Name)-join ', '))}
$installed=Join-Path $GamePath 'BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll'
if((Get-FileHash -LiteralPath $installed).Hash -ne $approval.dllHash){throw '已安装副本不是已验收制品。'}
$runtime=Get-Content -LiteralPath (Join-Path $GamePath 'BepInEx/config/KingdomAdvisor/runtime.txt')
if($runtime -notcontains ('version='+$approval.version) -or $runtime -notcontains 'faulted=False' -or $runtime -notcontains 'movementLeakFrames=0'){throw '运行版本、故障或输入隔离门禁失败。'}
Add-Type -Path (Join-Path $root 'src/Localization.cs')
$values=@{};foreach($line in $runtime){$parts=$line.Split('=',2);if($parts.Length -eq 2){$values[$parts[0]]=$parts[1]}}
$expected=if([KingdomAdvisor.Localization]::IsEnglish([int]$values.languagePreference,$values.languageCode,'')){'en'}else{'zh-CN'}
if($values.displayLanguage -ne $expected){throw '语言解析与运行时显示不一致，或诊断预览未结束。'}
if($values.configuredSpeed -eq '1' -and $values.actualTimeScale -ne '1'){throw '正常速度配置与游戏倍率不一致。'}
& $pwsh -NoProfile -File (Join-Path $root 'test-catalog-native.ps1') -Census (Join-Path $GamePath 'BepInEx/config/KingdomAdvisor/object-census.tsv')
if($LASTEXITCODE -ne 0){throw '场景分类清单门禁失败。'}
'发布门禁通过；远端源码与项目身份必须在上传前另行验证。'
