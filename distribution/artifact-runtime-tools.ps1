#Requires -Version 7.0
function Import-ArtifactRuntimeTools([string]$CecilPath) {
    Add-Type -Path $CecilPath
    $refs=@($CecilPath)+@(Get-ChildItem (Join-Path $PSHOME 'ref') -Filter '*.dll'|ForEach-Object FullName)
    Add-Type -Path (Join-Path $PSScriptRoot 'ArtifactRuntimePatch.cs') -ReferencedAssemblies $refs
}
