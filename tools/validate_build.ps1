param([switch]$Build)
$ErrorActionPreference = 'Stop'
$d = Split-Path $PSScriptRoot -Parent
$utf8 = New-Object System.Text.UTF8Encoding($false)
Add-Type -Path "$d\tools\LjStrings.cs"

function Read-Tsv($path) {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($line in [IO.File]::ReadAllLines($path, $utf8)) {
        if ($line -eq '') { continue }
        $i = $line.IndexOf("`t")
        if ($i -lt 0) { $list.Add(@($line, '')) } else { $list.Add(@($line.Substring(0, $i), $line.Substring($i + 1))) }
    }
    return ,$list
}

$en = New-Object 'System.Collections.Generic.Dictionary[string,string]'
$enOrder = New-Object System.Collections.Generic.List[string]
foreach ($p in (Read-Tsv "$d\en.tsv")) { $en[$p[0]] = $p[1]; $enOrder.Add($p[0]) }

$vi = New-Object 'System.Collections.Generic.Dictionary[string,string]'
$problems = New-Object System.Collections.Generic.List[string]
foreach ($f in Get-ChildItem "$d\translate\vi\part*.tsv" | Sort-Object Name) {
    $enPart = Read-Tsv ("$d\translate\en\" + $f.Name)
    $viPart = Read-Tsv $f.FullName
    if ($enPart.Count -ne $viPart.Count) { $problems.Add("$($f.Name): line count en=$($enPart.Count) vi=$($viPart.Count)") }
    foreach ($p in $viPart) {
        if (-not $en.ContainsKey($p[0])) { $problems.Add("$($f.Name): unknown key [$($p[0])]"); continue }
        if ($vi.ContainsKey($p[0])) { $problems.Add("$($f.Name): duplicate key [$($p[0])]") }
        $vi[$p[0]] = $p[1]
    }
}

$rx = '\{[^}]*\}|%[0-9.]*[dsif]|\\n'
$fallback = 0; $missing = 0
foreach ($k in $enOrder) {
    if (-not $vi.ContainsKey($k)) { $missing++; $problems.Add("missing key [$k]"); continue }
    $a = ([regex]::Matches($en[$k], $rx) | ForEach-Object { $_.Value } | Sort-Object) -join '|'
    $b = ([regex]::Matches($vi[$k], $rx) | ForEach-Object { $_.Value } | Sort-Object) -join '|'
    if ($a -ne $b) {
        # allow \n differences only
        $a2 = ($a -split '\|' | Where-Object { $_ -ne '\n' }) -join '|'
        $b2 = ($b -split '\|' | Where-Object { $_ -ne '\n' }) -join '|'
        if ($a2 -ne $b2) { $problems.Add("placeholder mismatch [$k]: en=$a2 vi=$b2"); $fallback++ }
    }
}
"en keys: $($enOrder.Count)  vi keys: $($vi.Count)  missing: $missing  placeholder mismatches: $fallback"
$problems | Select-Object -First 80

if ($Build) {
    $pairs = New-Object 'System.Collections.Generic.List[string[]]'
    foreach ($k in $enOrder) {
        $v = $en[$k]
        if ($vi.ContainsKey($k)) {
            $a = (([regex]::Matches($en[$k], $rx) | ForEach-Object { $_.Value } | Where-Object { $_ -ne '\n' } | Sort-Object) -join '|')
            $b = (([regex]::Matches($vi[$k], $rx) | ForEach-Object { $_.Value } | Where-Object { $_ -ne '\n' } | Sort-Object) -join '|')
            if ($a -eq $b) { $v = $vi[$k] }
        }
        $pairs.Add([string[]]@([LjStrings]::Unesc($k), [LjStrings]::Unesc($v)))
    }
    $out = "$d\output\_assets\kr6-desktop\strings"
    New-Item -ItemType Directory -Force $out | Out-Null
    [LjStrings]::WriteLua("$out\en.lua", $pairs)
    "Wrote $out\en.lua ($($pairs.Count) entries)"
}
