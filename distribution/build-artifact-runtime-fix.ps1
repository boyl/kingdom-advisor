#Requires -Version 7.0
param([Parameter(Mandatory)][string]$RuntimePath,[Parameter(Mandatory)][string]$GameAssemblyPath,[Parameter(Mandatory)][string]$CecilPath,[Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference='Stop'
if((Get-FileHash -LiteralPath $RuntimePath).Hash -ne '65AB051A681C2C1E52DF7596FF738BE401AAE72CFF882FF18241CF54A3EA38A4'){throw '仅支持已审核的 Il2CppInterop 1.5.3 原版，拒绝覆盖其他修订'}
if((Get-FileHash -LiteralPath $GameAssemblyPath).Hash -ne '9C2C0A233CAD1C0D5D260D55073493E93D216998C24DECFA7D1CD7778BBA7BB9'){throw '游戏二进制与本轮静态验收不同，须重新审核'}
. (Join-Path $PSScriptRoot 'artifact-runtime-tools.ps1')
Import-ArtifactRuntimeTools $CecilPath
$image=[IO.File]::ReadAllBytes($GameAssemblyPath)
$matches=[ArtifactRuntimePatch]::Matches($image,[ArtifactRuntimePatch]::WideSignature())
if($matches.Length -ne 1){throw '精确新签名不是唯一匹配'}
$destination=[IO.Path]::GetFullPath($OutputPath)
if($destination -eq [IO.Path]::GetFullPath($RuntimePath)){throw '只允许写入独立候选，不修改安装目录'}
[ArtifactRuntimePatch]::Write($RuntimePath,$destination)
if([ArtifactRuntimePatch]::Select($image,[ArtifactRuntimePatch]::Read($destination)) -ne $matches[0]){throw '输出选择了错误函数'}
if([ArtifactRuntimePatch]::OtherMethodChanges($RuntimePath,$destination).Length){throw '出现无关方法修改'}
Get-FileHash -LiteralPath $destination
