param([switch]$SkipInstaller)
# Biên dịch công cụ, dựng en.lua, đóng gói bộ cài và ghi SHA-256
$ErrorActionPreference = 'Stop'
$d = $PSScriptRoot
$fw = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $SkipInstaller -and -not $iscc) { throw 'Can cai Inno Setup 6: https://jrsoftware.org/isdl.php' }

New-Item -ItemType Directory -Force "$d\installer\bin" | Out-Null
& "$fw\csc.exe" /nologo /optimize "/out:$d\installer\bin\KraPatcher.exe" /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll "$d\tools\KraPatcher.cs"
if ($LASTEXITCODE -ne 0) { throw 'csc that bai' }
& "$d\tools\validate_build.ps1" -Build

if ($SkipInstaller) { return }
& $iscc /Q "$d\installer\KRGenesis_VietHoa.iss"
if ($LASTEXITCODE -ne 0) { throw 'ISCC that bai' }
$exe = "$d\dist\KRGenesis_VietHoa_Setup.exe"
$hash = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText("$exe.sha256", "$hash  KRGenesis_VietHoa_Setup.exe`n")
"$hash  KRGenesis_VietHoa_Setup.exe"
