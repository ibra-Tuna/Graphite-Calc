#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [Parameter(Mandatory)][string]$Destination,
    [switch]$VerifyOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
$Destination = (Resolve-Path -LiteralPath $Destination).Path
# Hash UTF-8 text with LF line endings to permit Git's Windows line-ending conversion,
# without permitting copyright or license text changes.
function Get-NoticeHash([string]$Path) {
    $text = [IO.File]::ReadAllText($Path).Replace("`r`n", "`n")
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)).ToLowerInvariant()
}
$notices = [ordered]@{
    'third-party/blood-0.0.30/LICENSE' = 'b1fe69afe2f6fe0884efc8936dab69bbdf3a319b3828a965ee1304fbd6a60021'
    'third-party/blood-0.0.30/THIRD-PARTY-NOTICES.md' = '0be1dcd249c70068ec305d9ce9412d53a1934e66acb0cf0da09eec11f6a68f50'
    'third-party/blood-0.0.30/UNICODE-LICENSE.txt' = 'e7a93b009565cfce55919a381437ac4db883e9da2126fa28b91d12732bc53d96'
    'third-party/inno-setup-6.7.4/LICENSE.txt' = '3df23505b7ec00dc007a1e1e9ba32ee3895e7ce90043bcd1ac1b9b47155921a7'
    'third-party/inno-setup-6.7.4/PASCAL-SCRIPT-LICENSE.md' = '17ee694df8e71f10e43cf49514745b84101615665b78875a73aa864364dd969f'
    'third-party/inter/OFL.txt' = '5b9321a4298cfeb6b34354164a1c3afc3db114569984c502b9b35d988fd58c57'
    'third-party/llvm/COMPILER-RT-LICENSE.txt' = '1a8f1058753f1ba890de984e48f0242a3a5c29a6a8f2ed9fd813f36985387e8d'
    'third-party/llvm/COMPILER-RT-CREDITS.txt' = 'a9901f47a089da41e4690682d00ce4cedaa2baf41fedbe79beee366d43ac2461'
}
function Place-Notice([string]$Relative, [string]$Digest) {
    $src = Join-Path $RepoRoot $Relative
    $dst = Join-Path $Destination $Relative
    $item = Get-Item -LiteralPath $src -ErrorAction Stop
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Notice is not a regular file: $Relative" }
    if ((Get-NoticeHash $src) -ne $Digest) { throw "Notice text hash mismatch: $Relative" }
    if (-not $VerifyOnly) {
        if (Test-Path -LiteralPath $dst) { throw "Duplicate staged notice path: $Relative" }
        New-Item -ItemType Directory -Force -Path (Split-Path $dst -Parent) | Out-Null
        Copy-Item -LiteralPath $src -Destination $dst
    }
    if (!(Test-Path -LiteralPath $dst -PathType Leaf) -or (Get-NoticeHash $dst) -ne $Digest) {
        throw "Missing or changed distributed notice: $Relative"
    }
}
$indexPath = 'THIRD_PARTY_NOTICES.md'
$indexSource = Join-Path $RepoRoot $indexPath
$index = Get-Content -LiteralPath $indexSource -Raw
foreach ($required in @('Blood 0.0.30','Inno Setup','RemObjects Pascal Script','Inter','Microsoft')) {
    if (!$index.Contains($required)) { throw "Notice index missing: $required" }
}
Place-Notice $indexPath (Get-NoticeHash $indexSource)
foreach ($relative in $notices.Keys) { Place-Notice $relative $notices[$relative] }
Write-Host "PASS mandatory third-party notices ($($notices.Count) upstream texts and project notice index)."
