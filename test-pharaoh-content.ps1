#Requires -Version 7.0
param([string]$NativeAssembly)
$ErrorActionPreference='Stop'
Add-Type -Path @((Join-Path $PSScriptRoot 'src/Model.cs'),(Join-Path $PSScriptRoot 'src/CatalogPresentation.cs'),(Join-Path $PSScriptRoot 'src/Localization.cs'))
function Check($ok,$message){if(!$ok){throw $message}}
# 独立预期来自 6000.3.8f1 的元数据和资源；不从生产映射生成断言。
$mounts=@{Camel='camel';Crocodile='crocodile';LargeBlackCat='blackcat';Scarab='scarab';Scorpion='scorpion';ChariotEgypt='egyptchariot';SkeletonHorse='skeletonhorse'}
foreach($kind in $mounts.Keys){
 $entry=[KingdomAdvisor.Catalog]::ResolveSteed('MisleadingHorseName',$kind)
 Check ($entry.Key -eq $mounts[$kind]) "法老坐骑未识别：$kind -> $($entry.Key)"
 $spawn=[KingdomAdvisor.Catalog]::ResolveSteedSpawn('SteedSpawn',[string[]]@($kind))
 Check ($spawn.Key -eq $entry.Key -and $spawn.Name.Contains('解锁点')) "坐骑与解锁点身份不一致：$kind"
}
$structures=@{AnubisStatue='anubisstatue';ApeshCave='apeshcave';BataPillar='batapillar';BataUnbuiltPillar='batapillar';DuatKeyPayable='duatkey';DuatKeyPuzzleController='duatpuzzle';DuatStone='duatstone';SphinxPlinth='sphinxplinth';SphinxPuzzleController='sphinxpuzzle';OsirisIsisAltar='osirisaltar';RaSiteUpdateLandData='rasite';PageOfTheDeadPickup='deadpage';PillarOfTheDead='deadpillar';SobekAlter='sobekaltar'}
foreach($type in $structures.Keys){Check ([KingdomAdvisor.Catalog]::ResolveStructureType($type).Key -eq $structures[$type]) "法老设施缺失：$type"}
Check ([KingdomAdvisor.Catalog]::Resolve('Sobek_Altar_Unraised(Clone)').Key -eq 'sobekaltar') '未建索贝克祭坛漏识别'
foreach($suffix in @('_v2','_v3')){Check ([KingdomAdvisor.Catalog]::Resolve("Sobek_Altar_Unraised$suffix(Clone)").Key -eq 'sobekaltar') '索贝克祭坛变体漏识别'}
Check ([KingdomAdvisor.Catalog]::Resolve('Tower_upgrade_Bread_egypt(Clone)').Key -eq 'baker') '埃及面包塔误作普通塔'
Check ([KingdomAdvisor.Catalog]::ResolveNative('Anubis_Statue','PayableTree').Key -eq 'tree') '精确原生类型不能被同名对象覆盖'
Check ([KingdomAdvisor.Catalog]::ResolveStructureType('FutureEgyptQuest') -eq $null) '未知类型不能假装成已知谜题'
Check ([KingdomAdvisor.Catalog]::Resolve('Decoration_Scorpion').Key -eq 'unknown') '装饰名称子串不能伪装成新坐骑'
Check ([KingdomAdvisor.Catalog]::Resolve('Prop_DuatKey').Key -eq 'unknown') '近似名称不能伪装成新任务设施'
$banner=[KingdomAdvisor.Catalog]::ResolveStructureType('PayableBorderBanner')
Check ([KingdomAdvisor.Catalog]::InBiome($banner,'Egypt').Key -eq 'egyptbanner') '真实旗帜应在埃及使用法老说明'
Check ([KingdomAdvisor.Catalog]::InBiome($banner,'Greece').Key -eq 'formationbanner') '旧主题旗帜不能被埃及覆盖'
Check ($null -eq [KingdomAdvisor.Catalog]::ResolveStructureType('EgyptHeraldCharacter')) '旗手装饰不能冒充可交互旗帜重复标点'
Check ([KingdomAdvisor.Catalog]::ResolveHermit('Cabin','Demolisher',$false).Key -eq 'hermitdemolisher') '拆除隐士缺失'
Check ([KingdomAdvisor.Catalog]::ResolveShop('Payable','JavelinShop','DroppableTool').Key -eq 'javelinshop') '标枪商店缺失'
Check ([KingdomAdvisor.Catalog]::ResolveShop('Payable','ShopArtisan','Unknown').Key -eq 'artisan') '新增工匠小屋不能落为未知商店'
Check ([KingdomAdvisor.Catalog]::ResolveStatue('Statue','Statue','Javelin').Key -eq 'statuejavelin') '标枪雕像缺失'
$powers=@{StaffOfRa='staffra';BookOfTheDead='bookdead';FlailOfAnubus='flailanubis';ScepterOfKhonsu='scepterkhonsu'}
foreach($power in $powers.Keys){Check ([KingdomAdvisor.Catalog]::ResolvePower($power).Key -eq $powers[$power]) "神器身份错误：$power"}
Check ($null -eq [KingdomAdvisor.Catalog]::ResolvePower('UnknownFuturePower')) '未知神器不能套用既有神器'
$snapshot=[KingdomAdvisor.Snapshot]::new();$snapshot.JavelinThrowers=4
Check ([KingdomAdvisor.PopulationPresentation]::Rows($snapshot).Item2 -contains '标枪兵 4') '标枪兵没有独立人口行'
foreach($key in @($mounts.Values)+@($structures.Values)+@($powers.Values)+@('javelinshop','statuejavelin','hermitdemolisher','egyptbanner','artisan')){
 $entry=[KingdomAdvisor.Catalog]::Entries|Where-Object Key -eq $key
 Check ($null -ne $entry) "图鉴条目缺失：$key"
 Check ([KingdomAdvisor.CatalogIcons]::Kind($entry) -ne 'question') "身份图标缺失：$key"
 foreach($text in @($entry.Name,$entry.Description,$entry.Advice,$entry.Category)){Check ([KingdomAdvisor.Localization]::Translate($text,$true) -notmatch '[\u4e00-\u9fff]') "英文缺失：$text"}
 $point=[KingdomAdvisor.MapPoint]::new();$point.Key=$key
 Check ([KingdomAdvisor.LocationPresentation]::Entry($point).Key -eq $key) "地点无法联动图鉴：$key"
}
if($NativeAssembly){
 $game=Join-Path (Get-ItemProperty 'HKCU:/Software/Valve/Steam').SteamPath 'steamapps/common/Kingdom Two Crowns'
 Add-Type -Path (Join-Path $game 'BepInEx/core/Mono.Cecil.dll')
 $assembly=[Mono.Cecil.AssemblyDefinition]::ReadAssembly($NativeAssembly)
 try{
  $enum=$assembly.MainModule.Types|Where-Object Name -eq SteedType
  foreach($field in $enum.Fields|Where-Object {$_.HasConstant -and $_.Name -notin @('INVALID','Total')}){
   Check ([KingdomAdvisor.Catalog]::ResolveSteed('Unknown',$field.Name).Key -ne 'steed') "实际坐骑枚举漏覆盖：$($field.Name)"
  }
  foreach($name in $structures.Keys){Check (@($assembly.MainModule.Types|Where-Object Name -eq $name).Count -eq 1) "静态程序集缺少已声明类型：$name"}
 }finally{$assembly.Dispose()}
}
'通过：7种新坐骑、14种设施组件及法老旗帜、4件神器、标枪商店/雕像、拆除隐士、人口行、中英图鉴与地点关联。'
