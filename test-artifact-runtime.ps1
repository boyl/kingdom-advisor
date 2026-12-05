#Requires -Version 7.0
param([string]$CandidateRuntime,[string]$GamePath)
$ErrorActionPreference='Stop'
if(!$GamePath){$GamePath=Join-Path (Get-ItemProperty 'HKCU:/Software/Valve/Steam').SteamPath 'steamapps/common/Kingdom Two Crowns'}
$original=Join-Path $GamePath 'BepInEx/core/Il2CppInterop.Runtime.dll'
. (Join-Path $PSScriptRoot 'distribution/artifact-runtime-tools.ps1')
Import-ArtifactRuntimeTools (Join-Path $GamePath 'BepInEx/core/Mono.Cecil.dll')
$generatedCandidate=$null
if(!$CandidateRuntime){
    if((Get-FileHash -LiteralPath $original).Hash -ne '65AB051A681C2C1E52DF7596FF738BE401AAE72CFF882FF18241CF54A3EA38A4'){throw '测试输入不是已审核原版'}
    $generatedCandidate=Join-Path ([IO.Path]::GetTempPath()) ('advisor-runtime-test-'+[guid]::NewGuid().ToString('N')+'.dll')
    [ArtifactRuntimePatch]::Write($original,$generatedCandidate)
    $CandidateRuntime=$generatedCandidate
}
try {
function Check($condition,$message){if(!$condition){throw $message}}
$gameAssembly=Join-Path $GamePath 'GameAssembly.dll'
Check ((Get-FileHash -LiteralPath $gameAssembly).Hash -eq '9C2C0A233CAD1C0D5D260D55073493E93D216998C24DECFA7D1CD7778BBA7BB9') '需重新审核游戏版本'
$image=[IO.File]::ReadAllBytes($gameAssembly)
$selected=[ArtifactRuntimePatch]::Select($image,[ArtifactRuntimePatch]::Read($CandidateRuntime))
# 独立预期来自字段默认值的元数据表查询、32 字节 FieldInfo 索引与 out 类型写回反汇编。
Check ($selected -eq 0x40CAD0) ('Hook 错选原始文件偏移 0x{0:X}，预期 0x40CAD0；错误目标是攻击目标排序 Insert。' -f $selected)
$old=[ArtifactRuntimePatch]::Read($original);$new=[ArtifactRuntimePatch]::Read($CandidateRuntime)
Check ($new.Length -eq $old.Length+1) '没有保留全部旧签名'
for($i=0;$i -lt $old.Length;$i++){Check ($new[$i+1].Pattern -ceq $old[$i].Pattern -and $new[$i+1].Mask -ceq $old[$i].Mask) '旧签名内容或顺序变化'}
Check ([ArtifactRuntimePatch]::OtherMethodChanges($original,$CandidateRuntime).Length -eq 0) '出现其他方法变化'
foreach($size in @(0,16,127,128,272,4096)){
    $sample=New-Object byte[] 256
    $pattern=[Text.Encoding]::Latin1.GetBytes($new[0].Pattern)
    [BitConverter]::GetBytes([int]$size).CopyTo($pattern,14)
    $pattern.CopyTo($sample,160)
    ([Text.Encoding]::Latin1.GetBytes($old[1].Pattern)).CopyTo($sample,8)
    Check ([ArtifactRuntimePatch]::Select($sample,$new) -eq 160) "imm32 栈大小 $size 被较短误匹配抢先"
}
foreach($signature in $old){$sample=[Text.Encoding]::Latin1.GetBytes($signature.Pattern);Check ([ArtifactRuntimePatch]::Select($sample,$new) -eq [ArtifactRuntimePatch]::Select($sample,$old)) '旧版选择规则变化'}
Check ([ArtifactRuntimePatch]::Select([byte[]]@(0,1,2,3),$new) -eq -1) '缺失匹配未保留回退'
Check ([ArtifactRuntimePatch]::Matches([byte[]]@(0x48),$new[0]).Length -eq 0) '短输入发生越界匹配'
'通过：当前真实二进制选址纠正、六条旧签名与其他方法不变、六种 imm32 栈大小、旧匹配及无匹配回退；未执行游戏。'
} finally {if($generatedCandidate -and (Test-Path -LiteralPath $generatedCandidate)){Remove-Item -LiteralPath $generatedCandidate}}
