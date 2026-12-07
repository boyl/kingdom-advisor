#Requires -Version 7.0
param([Parameter(Mandatory)][string]$BaseBundle,[Parameter(Mandatory)][string]$ModBundle,[Parameter(Mandatory)][string]$RuntimeBundle,[Parameter(Mandatory)][string]$OutputRoot,[switch]$AllowDirty)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$commit=(git -C $repo rev-parse HEAD).Trim();if($LASTEXITCODE){throw '无法取得源码提交'}
$dirty=[bool](git -C $repo status --porcelain)
if($dirty -and !$AllowDirty){throw '发布构建要求干净的已提交工作树'}
$inputs=@(@{path=$BaseBundle;hash='5CECB9E241B62E25D15BB012FBBEE31291C86E93010420D6E0EB120CD3D5AE5E';tag='v0.6.18'},@{path=$ModBundle;hash='B134803F89ADA65E615AFC77E4F770E048D07FB24FA16AFDBF10B43730F239DC';tag='v0.6.19-preview.2'},@{path=$RuntimeBundle;hash='4070BAF0D0A509EC2233073B734EFF8BA064FB03CB097F2DF29AEDA4243BC721';tag='artifact-runtime-fix-preview.1'})
foreach($inputFile in $inputs){if((Get-FileHash -LiteralPath $inputFile.path).Hash -ne $inputFile.hash){throw "已发布输入包校验失败：$($inputFile.tag)"}}
$OutputRoot=[IO.Path]::GetFullPath($OutputRoot)
$name='KingdomAdvisor-0.6.19-preview.2-Complete'
$stage=Join-Path $OutputRoot $name
$zip=Join-Path $OutputRoot ($name+'.zip')
if((Test-Path -LiteralPath $stage) -or (Test-Path -LiteralPath $zip)){throw '输出已存在，不覆盖'}
$work=Join-Path $OutputRoot ('inputs-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $stage,$work -Force|Out-Null
for($i=0;$i -lt $inputs.Count;$i++){[IO.Compression.ZipFile]::ExtractToDirectory($inputs[$i].path,(Join-Path $work $i))}
$baseRoot=Join-Path $work '0';$modRoot=Join-Path $work '1';$runtimeRoot=Join-Path $work '2'
$baseManifest=Get-Content (Join-Path $baseRoot 'manifest.json') -Raw|ConvertFrom-Json
$basePayload=Join-Path $baseRoot 'payload'
if($baseManifest.kind -ne 'complete' -or $baseManifest.mod -ne '0.6.18'){throw '基包身份错误'}
foreach($file in $baseManifest.files){if((Get-FileHash -LiteralPath (Join-Path $basePayload $file.path)).Hash -ne $file.sha256){throw '基包 payload 校验失败'}}
$actualBase=@(Get-ChildItem -LiteralPath $basePayload -File -Recurse -Force|ForEach-Object {[IO.Path]::GetRelativePath($basePayload,$_.FullName).Replace('\','/')}|Sort-Object)
if(@(Compare-Object $actualBase (@($baseManifest.files.path)|Sort-Object)).Count){throw '基包 payload 存在清单外内容'}
foreach($folder in @('payload','licenses','sources')){Copy-Item -LiteralPath (Join-Path $baseRoot $folder) -Destination (Join-Path $stage $folder) -Recurse}
$replacements=@(@{path='BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll';source=(Join-Path $modRoot 'BepInEx/plugins/KingdomAdvisor/KingdomAdvisor.dll');hash='6F2EEB436D193E02AB4EE5D3A607E8F6BB7B9F1B629F191E435CEC54D5306F2E'},@{path='BepInEx/core/Il2CppInterop.Runtime.dll';source=(Join-Path $runtimeRoot 'BepInEx/core/Il2CppInterop.Runtime.dll');hash='A677F206118A3AC591342B46AF172E0B0CA6A00EDD2468E94AB5A1840A1D6D14'})
$payload=Join-Path $stage 'payload'
foreach($file in $replacements){if((Get-FileHash -LiteralPath $file.source).Hash -ne $file.hash){throw '替换 DLL 不匹配'};Copy-Item -LiteralPath $file.source -Destination (Join-Path $payload $file.path) -Force}
foreach($file in $baseManifest.files){$replacement=$replacements|Where-Object path -eq $file.path;$expected=if($replacement){$replacement.hash}else{$file.sha256};if((Get-FileHash -LiteralPath (Join-Path $payload $file.path)).Hash -ne $expected){throw "出现未允许的运行文件变化：$($file.path)"}}
foreach($nameToCopy in @('INSTALL.cmd','install.ps1')){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $nameToCopy) -Destination $stage}
Copy-Item -LiteralPath (Join-Path $repo 'LICENSE') -Destination $stage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'README.CompletePreview.md') -Destination (Join-Path $stage 'README.md')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'THIRD-PARTY-NOTICES.CompletePreview.md') -Destination (Join-Path $stage 'THIRD-PARTY-NOTICES.md')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'REPRODUCE.CompletePreview.md') -Destination (Join-Path $stage 'REPRODUCE.md')
$runtimeSources=Join-Path $stage 'sources/runtime-fix';New-Item -ItemType Directory -Path $runtimeSources|Out-Null
foreach($file in @('ArtifactRuntimePatch.cs','artifact-runtime-tools.ps1','build-artifact-runtime-fix.ps1','Class_GetFieldDefaultValue_Hook.modified.cs')){Copy-Item -LiteralPath (Join-Path $runtimeRoot "sources/$file") -Destination $runtimeSources}
$files=@(Get-ChildItem -LiteralPath $payload -File -Recurse -Force|Sort-Object FullName|ForEach-Object {[ordered]@{path=[IO.Path]::GetRelativePath($payload,$_.FullName).Replace('\','/');sha256=(Get-FileHash -LiteralPath $_.FullName).Hash;size=$_.Length}})
if(@($files|Where-Object {$_.path -match 'interop/|unity-libs/|GameAssembly|global-metadata|\.cfg$|(^|/)LogOutput\.log$'}).Count){throw '负载包含游戏派生文件或用户数据'}
$manifest=[ordered]@{schema=1;kind='complete';mod='0.6.19-preview.2';package='0.6.19-preview.2-complete.1';runtime='BepInEx 6.0.0-be.788 / Il2CppInterop 1.5.3 artifact fix / patched Cpp2IL';gameAssemblySha256='9C2C0A233CAD1C0D5D260D55073493E93D216998C24DECFA7D1CD7778BBA7BB9';files=$files}
$manifest|ConvertTo-Json -Depth 7|Set-Content (Join-Path $stage 'manifest.json') -Encoding utf8
$build=[ordered]@{Package=$manifest.package;Date='2026-12-07';Commit=$commit;Uncommitted=$dirty;Tag='v0.6.19-preview.2-complete.1';Inputs=@($inputs|ForEach-Object {[ordered]@{Tag=$_.tag;ZipSHA256=$_.hash}});AdvisorVersion=$manifest.mod;AdvisorSHA256=$replacements[0].hash;RuntimeFix='ArtifactRuntimeFix-preview.1';RuntimeSHA256=$replacements[1].hash;PayloadFiles=$files.Count;ChangedPayloadFiles=@($replacements.path);GameAssemblySHA256=$manifest.gameAssemblySha256;GameRuntimeVerified=$false;InstalledToRealGame=$false}
$build|ConvertTo-Json -Depth 7|Set-Content (Join-Path $stage 'BUILD.json') -Encoding utf8
$all=@(Get-ChildItem -LiteralPath $stage -File -Recurse -Force|Sort-Object FullName|ForEach-Object {'{0}  {1}' -f (Get-FileHash -LiteralPath $_.FullName).Hash,[IO.Path]::GetRelativePath($stage,$_.FullName).Replace('\','/')})
$all|Set-Content (Join-Path $stage 'SHA256SUMS.txt') -Encoding utf8
[IO.Compression.ZipFile]::CreateFromDirectory($stage,$zip,[IO.Compression.CompressionLevel]::Optimal,$false)
[ordered]@{Package=$manifest.package;Commit=$commit;ZipSHA256=(Get-FileHash -LiteralPath $zip).Hash;Size=(Get-Item -LiteralPath $zip).Length;PayloadFiles=$files.Count;ArchiveFiles=$all.Count+1;Stage=$stage;Zip=$zip;Uncommitted=$dirty}|ConvertTo-Json -Depth 5|Set-Content (Join-Path $OutputRoot 'bundle-receipt.json') -Encoding utf8
Get-Content (Join-Path $OutputRoot 'bundle-receipt.json')
