<#
  AGRISAN - DASH HTML5 "INVENTARIO DIARIO" (CONTAGEM DE ESTOQUE) - BUILD DO PACOTE
  Gera, a partir de fontes\, o JSP com CSS e JS embutidos (o upload HTML5 do Sankhya
  não extrai subpastas de forma confiável) em pacote\ e o ..\painelInventarioDiario.zip.

  Uso (na pasta do projeto):   powershell -ExecutionPolicy Bypass -File .\build.ps1
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$raiz   = $PSScriptRoot
$src    = Join-Path $raiz 'fontes'
$pacote = Join-Path $raiz 'pacote'
[IO.Directory]::CreateDirectory($pacote) | Out-Null
$utf8 = New-Object Text.UTF8Encoding($false)
$xml = 'dash_inventarioDiario_Oracle.xml'
$entrada = 'inventarioDiario.jsp'

function Latin1Js([string]$t) { # caracteres fora do ISO-8859-1 viram \uXXXX (só ocorrem em strings JS)
  $sb = New-Object Text.StringBuilder
  foreach ($ch in $t.ToCharArray()) { if ([int]$ch -gt 255) { [void]$sb.Append(('\u{0:x4}' -f [int]$ch)) } else { [void]$sb.Append($ch) } }
  $sb.ToString()
}
$css = [IO.File]::ReadAllText("$src\css\inventarioDiario.css", [Text.Encoding]::UTF8)
if ($css.ToCharArray() | ? { [int]$_ -gt 255 }) { throw 'CSS com caractere fora do ISO-8859-1' }

$jsp = [IO.File]::ReadAllText("$src\$entrada", [Text.Encoding]::UTF8)
$linkCss = '<link rel="stylesheet" type="text/css" href="${BASE_FOLDER}/css/inventarioDiario.css">'
if (-not $jsp.Contains($linkCss)) { throw "Referência de CSS não encontrada em $entrada" }
$jsp = $jsp.Replace($linkCss, "<style type=`"text/css`">`r`n" + $css + "`r`n</style>")
$tags = [regex]::Matches($jsp, '<script type="text/javascript" src="\$\{BASE_FOLDER\}/js/([\w]+\.js)"></script>')
if ($tags.Count -eq 0) { throw "Nenhum JS referenciado em $entrada" }
foreach ($m in $tags) {
  $js = Latin1Js ([IO.File]::ReadAllText("$src\js\$($m.Groups[1].Value)", [Text.Encoding]::UTF8))
  foreach ($p in @('${', '#{', '<%', '</script')) { if ($js.Contains($p)) { throw "$($m.Groups[1].Value) contém '$p'" } }
  $jsp = $jsp.Replace($m.Value, "<script type=`"text/javascript`">`r`n/* " + $m.Groups[1].Value + " */`r`n" + $js + "`r`n</script>")
}
if ($jsp.Contains('BASE_FOLDER')) { throw "Sobrou referência a BASE_FOLDER em $entrada" }
[IO.File]::WriteAllText("$pacote\$entrada", $jsp, $utf8)
Copy-Item "$src\$xml" $pacote -Force

$zipPath = Join-Path (Split-Path $raiz -Parent) 'painelInventarioDiario.zip'
if (Test-Path $zipPath) { [IO.File]::Delete($zipPath) }
$zip = [IO.Compression.ZipFile]::Open($zipPath, 'Create')
foreach ($f in @($xml, $entrada)) {
  [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, "$pacote\$f", $f) | Out-Null
}
$zip.Dispose()
$z = [IO.Compression.ZipFile]::OpenRead($zipPath); $z.Entries | % { "zip: $($_.FullName)  $($_.Length)" }; $z.Dispose()
