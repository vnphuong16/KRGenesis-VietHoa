param([string]$Game = 'C:\Program Files (x86)\Steam\steamapps\common\Kingdom Rush Genesis', [switch]$Accept)
# Trích chuỗi tiếng Anh từ main.kra GỐC -> en.tsv và translate\en\partNN.tsv
# (chạy đầu tiên và sau mỗi lần game cập nhật; phải gỡ bản Việt hóa trước)
# Câu mới / câu đổi nội dung ghi ra work\todo.tsv. Dịch xong thì chạy lại với -Accept để ghi nhận.
$ErrorActionPreference = 'Stop'
$d = Split-Path $PSScriptRoot -Parent
$utf8 = New-Object System.Text.UTF8Encoding($false)
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -Path "$d\tools\LjStrings.cs"

New-Item -ItemType Directory -Force "$d\extracted", "$d\work", "$d\translate\en" | Out-Null
$lua = "$d\extracted\en.lua"
$z = [IO.Compression.ZipFile]::OpenRead("$Game\main.kra")
try {
    $e = $z.GetEntry('_assets/kr6-desktop/strings/en.lua')
    if (-not $e) { throw 'Khong thay en.lua trong main.kra' }
    $ver = $z.GetEntry('version.lua')
    if ($ver) {
        $sr = New-Object IO.StreamReader($ver.Open()); $vt = $sr.ReadToEnd(); $sr.Close()
        if ($vt -match 'desktop-(\d+\.\d+\.\d+)') { "Phien ban game: $($Matches[1])" }
    }
    [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $lua, $true)
} finally { $z.Dispose() }
if ([IO.File]::ReadAllBytes($lua)[0] -ne 0x1b) { throw 'main.kra dang la ban Viet hoa. Hay go ban Viet hoa roi chay lai.' }

$en = New-Object 'System.Collections.Generic.Dictionary[string,string]'
$all = New-Object System.Collections.Generic.List[string]
foreach ($p in [LjStrings]::Extract($lua)) {
    $key = [LjStrings]::Esc($p[0]); $val = [LjStrings]::Esc($p[1])
    $en[$key] = $val; $all.Add("$key`t$val")
}
[IO.File]::WriteAllLines("$d\en.tsv", $all, $utf8)

# Bản EN song song với từng file bản dịch
$seen = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($f in Get-ChildItem "$d\translate\vi\part*.tsv" | Sort-Object Name) {
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($l in [IO.File]::ReadAllLines($f.FullName, $utf8)) {
        if ($l -eq '') { continue }
        $key = $l.Split("`t")[0]; [void]$seen.Add($key)
        if ($en.ContainsKey($key)) { $out.Add("$key`t$($en[$key])") } else { "Khoa khong con trong game: $key" }
    }
    [IO.File]::WriteAllLines("$d\translate\en\$($f.Name)", $out, $utf8)
}
# So với lần dịch trước qua dấu vân tay từng câu
$sha = [Security.Cryptography.SHA1]::Create()
function Fp([string]$s) { [BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($s)), 0, 5).Replace('-', '').ToLower() }
$idx = "$d\translate\ids.tsv"
$old = New-Object 'System.Collections.Generic.Dictionary[string,string]'
if (Test-Path $idx) { foreach ($l in [IO.File]::ReadAllLines($idx, $utf8)) { $p = $l.Split("`t"); $old[$p[0]] = $p[1] } }
$todo = New-Object System.Collections.Generic.List[string]; $new = 0; $chg = 0
foreach ($k in $en.Keys) {
    if (-not $seen.Contains($k)) { $new++; $todo.Add("MOI`t$k`t$($en[$k])") }
    elseif ($old.ContainsKey($k) -and $old[$k] -ne (Fp $en[$k])) { $chg++; $todo.Add("DOI`t$k`t$($en[$k])") }
}
[IO.File]::WriteAllLines("$d\work\todo.tsv", $todo, $utf8)
if ($Accept) { [IO.File]::WriteAllLines($idx, [string[]]@($en.Keys | ForEach-Object { "$_`t$(Fp $en[$_])" }), $utf8); 'Da ghi translate\ids.tsv' }
"en: $($en.Count) khoa, moi: $new, doi: $chg -> work\todo.tsv"
