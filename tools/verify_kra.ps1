param([string]$Kra)
# Kiểm tra toàn bộ entry trong main.kra: giải nén và so CRC32
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -TypeDefinition @"
public static class Crc { static uint[] t; static Crc(){ t=new uint[256]; for(uint n=0;n<256;n++){uint c=n; for(int k=0;k<8;k++) c=(c&1)!=0?0xEDB88320u^(c>>1):c>>1; t[n]=c;} }
 public static uint Of(System.IO.Stream s){ uint c=0xFFFFFFFFu; var b=new byte[1<<16]; int r; while((r=s.Read(b,0,b.Length))>0) for(int i=0;i<r;i++) c=t[(c^b[i])&0xFF]^(c>>8); return c^0xFFFFFFFFu; } }
"@
$z = [IO.Compression.ZipFile]::OpenRead($Kra)
$bad = 0; $n = 0
try {
  $crcField = [IO.Compression.ZipArchiveEntry].GetField('_crc32', 'NonPublic,Instance')
  foreach ($e in $z.Entries) {
    $n++; $s = $e.Open(); $c = [Crc]::Of($s); $s.Close()
    $exp = [uint32]$crcField.GetValue($e)
    if ($c -ne $exp) { $bad++; Write-Host "CRC SAI: $($e.FullName)" }
  }
  "entries=$n crc_bad=$bad"
} finally { $z.Dispose() }
