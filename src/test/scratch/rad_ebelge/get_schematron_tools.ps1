# e-Belge Faz 3: downloads the schematron test tools from Maven Central into src\test\data\ebelge\tools
# (git-ignored; test only, never part of the library, ADR-6.4) and checks each against a pinned SHA-1.
# Saxon-HE 12.9 (MPL-2.0, XSLT 3.0), its required xmlresolver 5.3.3, SchXslt 1.10.1 (MIT; schematron
# to XSLT). About 6 MB. Saxon 12 needs Java 11 or newer at run time.
$ErrorActionPreference = 'Stop'
$tools = Join-Path $PSScriptRoot '..\..\data\ebelge\tools'
New-Item -ItemType Directory -Force $tools | Out-Null
$jars = @(
  @{ Path = 'net/sf/saxon/Saxon-HE/12.9/Saxon-HE-12.9.jar'; Sha1 = '1397a02bd22c63db3e902b28b23c59009fa3b5c4' },
  @{ Path = 'org/xmlresolver/xmlresolver/5.3.3/xmlresolver-5.3.3.jar'; Sha1 = '1b838b0d69eef8d46c813d88a604e3cb4c6035fe' },
  @{ Path = 'name/dmaus/schxslt/schxslt/1.10.1/schxslt-1.10.1.jar'; Sha1 = 'daae9060a2b18b845fd15dfc1f238f9b68784d9b' }
)
foreach ($jar in $jars) {
  $file = Join-Path $tools (Split-Path $jar.Path -Leaf)
  if (-not (Test-Path $file)) {
    Invoke-WebRequest "https://repo1.maven.org/maven2/$($jar.Path)" -OutFile $file
  }
  $sha1 = (Get-FileHash $file -Algorithm SHA1).Hash.ToLowerInvariant()
  if ($sha1 -ne $jar.Sha1) {
    Remove-Item $file
    throw "SHA-1 tutmadi, dosya silindi: $file ($sha1)"
  }
  Write-Host "tamam: $file"
}
# SchXslt is a jar of XSLT stylesheets; Saxon reads them from disk.
$schxslt = Join-Path $tools 'schxslt'
if (Test-Path $schxslt) { Remove-Item $schxslt -Recurse -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead((Join-Path $tools 'schxslt-1.10.1.jar'))
try {
  foreach ($entry in $zip.Entries | Where-Object { $_.FullName -like 'xslt/*' -and $_.Name }) {
    $target = Join-Path $schxslt $entry.FullName
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
  }
} finally {
  $zip.Dispose()
}
Write-Host "SchXslt acildi: $schxslt"
