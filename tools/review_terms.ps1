$ErrorActionPreference = 'Stop'
$d = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force "$d\work" | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Read-Map($files) {
    $m = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    foreach ($f in $files) { foreach ($l in [IO.File]::ReadAllLines($f, $utf8)) { $i = $l.IndexOf("`t"); if ($i -gt 0) { $m[$l.Substring(0, $i)] = $l.Substring($i + 1) } } }
    return $m
}
$en = Read-Map (Get-ChildItem "$d\translate\en\part*.tsv" | Sort-Object Name | % FullName)
$vi = Read-Map (Get-ChildItem "$d\translate\vi\part*.tsv" | Sort-Object Name | % FullName)
$ci = [StringComparison]::OrdinalIgnoreCase
$out = New-Object System.Collections.Generic.List[string]

# 1. Same English name -> different Vietnamese
$names = @{}
foreach ($k in $en.Keys) {
    if ($k -notmatch '(_NAME|_TITLE)(_\d)?$') { continue }
    $e = $en[$k].Trim(); if ($e.Length -lt 4 -or $e.Length -gt 40 -or $e -match '[{%]') { continue }
    $e2 = ($e -replace '\s+(I|II|III|IV)$', '').ToUpperInvariant()
    $v2 = ($vi[$k].Trim() -replace '\s+(I|II|III|IV)$', '').ToUpperInvariant()
    if (-not $names.ContainsKey($e2)) { $names[$e2] = @{} }
    $names[$e2][$v2] = $k
}
$out.Add('=== Same EN name, different VI ===')
foreach ($e in ($names.Keys | Sort-Object)) { if ($names[$e].Count -gt 1) { $out.Add("$e => " + (($names[$e].Keys | % { "$_ [$($names[$e][$_])]" }) -join ' | ')) } }

# 2. Name referenced elsewhere but VI text does not contain VI name
$out.Add('=== Cross-reference misses ===')
foreach ($e in ($names.Keys | Sort-Object { -$_.Length })) {
    if ($names[$e].Count -ne 1 -or $e.Length -lt 6) { continue }
    if ($e -notmatch '[A-Z].*\s|^[A-Z][a-z]') { }
    $vn = @($names[$e].Keys)[0]
    if ($vn -eq $e -or $e -in @('TOWERS','ENEMIES','DEFEAT','SPELLS','MIGHTY','WILDCAT','VICTORY','UPGRADES','HEROES','REWARDS','TOWER','ENEMY')) { continue }  # proper name kept as is
    $rx = '\b' + [regex]::Escape($e) + '\b'
    foreach ($k in $en.Keys) {
        if ($k -match '(_NAME|_TITLE)(_\d)?$') { continue }
        if ([regex]::IsMatch(($en[$k] -replace '\{[^}]*\}',''), $rx, 'IgnoreCase') -and $vi[$k].IndexOf($vn, $ci) -lt 0 -and $vi[$k].ToUpperInvariant().IndexOf($vn) -lt 0) {
            $out.Add("[$k] '$e' -> expected '$vn' :: $($vi[$k])")
        }
    }
}
[IO.File]::WriteAllLines("$d\work\review_terms.txt", $out, $utf8)
"lines: $($out.Count)"
