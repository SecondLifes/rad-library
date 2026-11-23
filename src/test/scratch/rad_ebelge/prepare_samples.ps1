# e-Belge Faz 2-3: copies the GİB invoice samples into src\test\data\ebelge\gib, the UBL-TR XSD set
# (xsdrt) into ...\xsd and the schematron sources into ...\schematron\src, all git-ignored (GİB grants
# no redistribution), and writes expected.tsv with the independent Python oracle.
# -Package: the folder holding the extracted UBLTR_1.2.1_Paketi and e-FaturaPaketi folders (from the
# GİB zips UBL-TR1.2.1_Paketi.zip and e-FaturaPaketi (29).zip, ebelge.gib.gov.tr).
param([Parameter(Mandatory)][string]$Package)
$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot '..\..\data\ebelge\gib'
New-Item -ItemType Directory -Force $target | Out-Null
Get-ChildItem $target -Filter *.xml | Remove-Item
$sources = @((Join-Path $Package 'UBLTR_1.2.1_Paketi\xml'), (Join-Path $Package 'e-FaturaPaketi\xml'))
$count = 0
foreach ($dir in $sources) {
  foreach ($file in Get-ChildItem $dir -Filter *.xml) {
    if ($file.Name -like '*_ZARF.xml') { continue }
    # Root element test without parsing: 7_UYGULAMA_YANITI_IADE.xml is not well formed.
    $head = [IO.File]::ReadAllText($file.FullName)
    if ($head -notmatch '<(\w+:)?Invoice[\s>]') { continue }
    if ($head -match '<(\w+:)?(ApplicationResponse|DespatchAdvice|ReceiptAdvice)[\s>]') { continue }
    Copy-Item $file.FullName $target
    $count++
  }
}
Write-Host "$count ornek kopyalandi: $target"
$xsd = Join-Path $PSScriptRoot '..\..\data\ebelge\xsd'
if (Test-Path $xsd) { Remove-Item $xsd -Recurse -Force }
Copy-Item (Join-Path $Package 'UBLTR_1.2.1_Paketi\xsdrt') $xsd -Recurse
Write-Host "XSD seti kopyalandi: $xsd"
$sch = Join-Path $PSScriptRoot '..\..\data\ebelge\schematron\src'
if (Test-Path $sch) { Remove-Item $sch -Recurse -Force }
New-Item -ItemType Directory -Force $sch | Out-Null
Copy-Item (Join-Path $Package 'e-FaturaPaketi\schematron\UBL-TR_*.xml') $sch
Write-Host "Sematron kopyalandi: $sch (araclar: get_schematron_tools.ps1)"
python -I (Join-Path $PSScriptRoot 'ebelge_expected.py') $target
if ($LASTEXITCODE -ne 0) { throw 'ebelge_expected.py basarisiz' }
