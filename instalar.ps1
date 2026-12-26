# Instala la última versión de Maker Uploader:
#   irm https://get.alvaromartinez.dev | iex
# Esa dirección lleva a la copia que hay en el repositorio público maker-uploader-releases. Funciona con el PowerShell que trae Windows.
& {
  $ErrorActionPreference = 'Stop'
  $url = 'https://github.com/amartinezdev/maker-uploader-releases/releases/latest/download'
  $folder = Join-Path ([IO.Path]::GetTempPath()) "maker-uploader-$([guid]::NewGuid())"
  try {
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Hace falta un Windows de 64 bits.' }
    $offline = 'No se ha podido descargar. Comprueba la conexión y vuelve a intentarlo.'

    $release = curl.exe -fsSL --connect-timeout 15 --retry 2 "$url/version.json" | Out-String
    if ($LASTEXITCODE) { throw $offline }
    $release = $release | ConvertFrom-Json
    if ($release.file -notmatch '^[\w.-]+\.exe$') { throw 'La versión publicada no es válida.' }

    Write-Host "Descargando Maker Uploader $($release.version)..."
    New-Item -ItemType Directory $folder | Out-Null
    $installer = Join-Path $folder $release.file
    curl.exe -fL --progress-bar --connect-timeout 15 --speed-limit 1 --speed-time 30 --retry 2 -o $installer "$url/$($release.file)"
    if ($LASTEXITCODE) { throw $offline }
    # Sin Get-FileHash: no existe en un PowerShell de Windows abierto desde PowerShell 7.
    $hash = [BitConverter]::ToString([Security.Cryptography.SHA512]::Create().ComputeHash([IO.File]::ReadAllBytes($installer))) -replace '-'
    if ($hash -ne $release.sha512) { throw 'La descarga ha llegado dañada. Vuelve a intentarlo.' }

    Write-Host 'Instalando...'
    $process = Start-Process $installer -PassThru
    $null = $process.Handle # Sin esto, Windows PowerShell no da el código de salida.
    $process.WaitForExit()
    if ($process.ExitCode) { throw 'La instalación no ha terminado. Vuelve a intentarlo.' }
    Write-Host 'Listo: Maker Uploader está instalado.' -ForegroundColor Green
  } catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
  } finally {
    Remove-Item $folder -Recurse -Force -ErrorAction SilentlyContinue
  }
}
