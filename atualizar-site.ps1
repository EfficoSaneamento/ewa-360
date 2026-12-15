# Gera os pacotes dos apps (Experience Builder local) e atualiza as pastas do site.
# Pré-requisitos: apps publicados no builder local e "npm run build:for-download" rodado em C:\exb\client.
# Uso: powershell -ExecutionPolicy Bypass -File .\atualizar-site.ps1            (só interno/)
#      powershell -ExecutionPolicy Bypass -File .\atualizar-site.ps1 -ComSabesp (interno/ e sabesp/)
#      powershell -ExecutionPolicy Bypass -File .\atualizar-site.ps1 -Homolog   (so homolog/, versao de teste; interno/ nao muda)
#      powershell -ExecutionPolicy Bypass -File .\atualizar-site.ps1 -Promover  (aprovou: copia homolog/ para interno/, sem novo build)
# App da Sabesp (sabesp/) em STANDBY desde 12/11/2026: a pasta fica como está e só é regerada com -ComSabesp.
param([switch]$ComSabesp, [switch]$Homolog, [switch]$Promover)
$ErrorActionPreference = 'Stop'
$site = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
# Páginas fora do menu do OFICIAL (interno/) enquanto são ajustadas na homologação; continuam abrindo por link
# (?page=Timesheet), então os gestores ainda chegam a Demandas, Produtividade e BM. Para voltar ao menu: lista vazia.
$ForaDoMenuOficial = @('Timesheet')   # 15/12/2026
function Set-ForaDoMenu($cdnN) {
  if (-not $ForaDoMenuOficial.Count) { return }
  node (Join-Path $site 'ocultar-menu.js') $cdnN @ForaDoMenuOficial
  if ($LASTEXITCODE -ne 0) { throw 'nao consegui tirar as paginas do menu' }
}
function Get-VersaoCdn($pasta) {
  $c = Join-Path $pasta 'cdn'
  if (-not (Test-Path $c)) { return 0 }
  $v = Get-ChildItem $c -Directory | Where-Object { $_.Name -match '^\d+$' } | ForEach-Object { [int]$_.Name } | Sort-Object | Select-Object -Last 1
  if ($v) { return $v } else { return 0 }
}
if ($Homolog -and ($Promover -or $ComSabesp)) { throw 'Use -Homolog sozinho.' }

if ($Promover) {
  # leva para interno/ exatamente o que foi testado em homolog/ (sem o aviso e sem o bloqueio de gravacao)
  $h = Join-Path $site 'homolog'; $i = Join-Path $site 'interno'
  $vh = Get-VersaoCdn $h; $vi = Get-VersaoCdn $i
  if (-not $vh) { throw 'homolog/ vazia: rode antes com -Homolog' }
  if ($vh -eq $vi) { Write-Host "interno/ ja esta na versao $vi. Nada a fazer."; return }
  if ($vh -lt $vi) { throw "homolog/ (versao $vh) e mais antiga que interno/ (versao $vi): gere a homologacao de novo com -Homolog" }
  $html = [IO.File]::ReadAllText((Join-Path $h 'index.html'), $utf8)
  $limpo = [regex]::Replace($html, '(?s)<!--HOMOLOG-->.*?<!--/HOMOLOG-->', '').Replace('<title>[TESTE] ', '<title>')
  if ($limpo -match 'HOMOLOG' -or $limpo -eq $html) { throw 'nao consegui tirar o aviso de homologacao do index.html' }
  # robocopy aceita caminhos longos (o Copy-Item para no meio acima de 260 caracteres)
  $novo = Join-Path $i "cdn\$vh"
  robocopy (Join-Path $h "cdn\$vh") $novo /E /R:2 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "copia incompleta: apague $novo e rode de novo (o index.html de interno/ nao mudou)" }
  $global:LASTEXITCODE = 0
  Get-ChildItem $h -File | Where-Object { $_.Name -ne 'index.html' } | Copy-Item -Destination $i -Force
  Set-ForaDoMenu $novo
  [IO.File]::WriteAllText((Join-Path $i 'index.html'), $limpo, $utf8)
  # fica so a versao anterior, para quem esta com a pagina aberta
  Get-ChildItem (Join-Path $i 'cdn') -Directory | Where-Object { $_.Name -match '^\d+$' -and [int]$_.Name -ne $vh -and [int]$_.Name -ne $vi } | ForEach-Object { [IO.Directory]::Delete('\\?\' + $_.FullName, $true) }
  Write-Host "Pronto: interno/ passou da versao $vi para a $vh (a mesma testada em homolog/). Falta commit e push."
  return
}
$clientId = 'lNYt5AOFsvNkreve'   # aplicativo OAuth "EWA 360 (GitHub Pages)"
$apps = @(, @('0', 'interno'))   # a vírgula mantém a lista de pares mesmo com um só app
if ($Homolog) { $apps = @(, @('0', 'homolog')) }
if ($ComSabesp) { $apps += , @('1', 'sabesp') } else { Write-Host 'sabesp/ em standby: mantida como está (use -ComSabesp para regerar).' }
$tmp = Join-Path $env:TEMP "ewa360-pacotes"
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
New-Item -ItemType Directory $tmp | Out-Null

Push-Location C:\exb\server
# production: widgets e shared-code saem do build de produção (client\dist-download), não do "npm start" (client\dist)
$envAnterior = $env:NODE_ENV
$env:NODE_ENV = 'production'
try {
  $lista = ($apps | ForEach-Object { "['$($_[0])','$($_[1])']" }) -join ','
  $js = "const d=require('./src/middlewares/dev/apps/app-download');(async()=>{for(const [id,n] of [$lista]){await d.zipApp(id,process.argv[1]+'/'+n+'.zip','$clientId');console.log('pacote',n,'ok')}})().catch(e=>{console.error(e.message);process.exit(1)})"
  node -e $js $tmp
  if ($LASTEXITCODE -ne 0) { throw 'Falha ao gerar os pacotes (os apps estão publicados no builder?)' }
} finally { $env:NODE_ENV = $envAnterior; Pop-Location }

foreach ($n in ($apps | ForEach-Object { $_[1] })) {
  $dest = Join-Path $site $n
  # guarda a versão anterior (cdn/<N>): quem está com a página aberta (index.html em cache por ~10 min no
  # GitHub Pages) continua carregando a versão antiga em vez de dar 404 em cdn/<N>/config.json (25/11/2026)
  $anterior = $null; $nomeAnt = $null
  $cdnAtual = Join-Path $dest 'cdn'
  if ($n -ne 'homolog' -and (Test-Path $cdnAtual)) {
    $ult = Get-ChildItem $cdnAtual -Directory | Where-Object { $_.Name -match '^\d+$' } | Sort-Object { [int]$_.Name } | Select-Object -Last 1
    if ($ult) { $nomeAnt = $ult.Name; $anterior = Join-Path $tmp "cdn-anterior-$n"; Copy-Item $ult.FullName $anterior -Recurse }
  }
  if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
  Expand-Archive -LiteralPath (Join-Path $tmp "$n.zip") -DestinationPath $dest
  # o pacote às vezes vem com uma pasta raiz: sobe o conteúdo
  $itens = Get-ChildItem $dest
  if ($itens.Count -eq 1 -and $itens[0].PSIsContainer -and -not (Test-Path (Join-Path $dest 'index.html'))) {
    Get-ChildItem $itens[0].FullName -Force | Move-Item -Destination $dest
    Remove-Item $itens[0].FullName -Recurse -Force
  }
  if ($anterior -and -not (Test-Path (Join-Path $dest "cdn\$nomeAnt"))) {
    Copy-Item $anterior (Join-Path $dest "cdn\$nomeAnt") -Recurse
    Write-Host "$n mantém a versão anterior (cdn/$nomeAnt) para quem está com a página aberta"
  }
  # arquivos do servidor IIS e service worker não servem no GitHub Pages
  Remove-Item (Join-Path $dest 'web.config') -ErrorAction SilentlyContinue
  # sem o código compartilhado os widgets da Effico não carregam
  if (-not (Get-ChildItem (Join-Path $dest 'cdn') -Recurse -Filter pc403.js | Where-Object { $_.FullName -match 'shared-code' })) {
    throw "$n sem widgets/shared-code/pc403.js: rode 'npm run build:for-download' em C:\exb\client e tente de novo"
  }
  if ($n -eq 'interno') { Set-ForaDoMenu (Join-Path $dest "cdn\$(Get-VersaoCdn $dest)") }
  if ($n -eq 'homolog') {
    $ix = Join-Path $dest 'index.html'
    $html = [IO.File]::ReadAllText($ix, $utf8)
    $aviso = [IO.File]::ReadAllText((Join-Path $site 'homolog-aviso.html'), $utf8)
    $k = $html.IndexOf('<head>')
    if ($k -lt 0) { throw 'index.html sem <head>: homologacao nao gerada' }
    $html = $html.Insert($k + 6, $aviso).Replace('<title>', '<title>[TESTE] ')
    [IO.File]::WriteAllText($ix, $html, $utf8)
  }
  Write-Host "$n atualizado: $((Get-ChildItem $dest -Recurse -File).Count) arquivos"
}
Remove-Item $tmp -Recurse -Force
Write-Host 'Pronto. Confira e depois: git add -A; git commit -m "Atualização"; git push'
