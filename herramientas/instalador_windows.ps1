# Compila Glaux para Windows y crea el instalador en entregas/ (con el diseño propio de $env:USERPROFILE\instalador-comun).
# Uso (desde la carpeta del proyecto):
#   powershell -ExecutionPolicy Bypass -File herramientas\instalador_windows.ps1              (compila y empaqueta)
#   powershell -ExecutionPolicy Bypass -File herramientas\instalador_windows.ps1 -SinCompilar (usa la compilación que ya hay)
#   ... -Nombre "Glaux-2.2.0-Instalador-Elysium.exe"                                         (otro nombre de salida)
# El antiguo windows\instalador\lucero.iss (Inno Setup) se queda solo como referencia.
param([switch]$SinCompilar, [string]$Nombre = '')
$ErrorActionPreference = 'Stop'
$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value
if (-not $SinCompilar) { & "$env:USERPROFILE\flutter\bin\flutter.bat" build windows --release }

$compilado = 'build\windows\x64\runner\Release'
if (-not (Test-Path "$compilado\Glaux.exe")) { throw "No hay compilación en $compilado" }
# windows\runner\Runner.rc tiene ProductName = "Glaux": de él sale la carpeta de datos
# (%APPDATA%\Noche comfy\Glaux). La app copia sola la de antes (...\Lucero) al primer arranque (lib/datos/mudanza_nombre.dart).

# lo que va en la carpeta de Glaux: el programa, la extensión del navegador (sin sus pruebas) y las librerías de Visual C++
$carpeta = Join-Path $env:TEMP ('glaux-instalador-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
Copy-Item $compilado $carpeta -Recurse
$extension = Join-Path $carpeta 'extension'
Copy-Item extension $extension -Recurse
Remove-Item (Join-Path $extension 'dev') -Recurse -Force -ErrorAction SilentlyContinue
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') { Copy-Item "$env:WINDIR\System32\$dll" $carpeta -Force }

if (-not $Nombre) { $Nombre = "Glaux-$version-Instalador.exe" }
$salida = Join-Path (Resolve-Path entregas) $Nombre
try {
    & powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\instalador-comun\build.ps1" `
        -Manifest (Resolve-Path windows\instalador\glaux.json) -Files $carpeta `
        -Ico (Resolve-Path windows\runner\resources\app_icon.ico) -Picture (Resolve-Path windows\instalador\icono.png) `
        -Out $salida -Version $version
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo crear el instalador' }
}
finally {
    Remove-Item $carpeta -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host "Listo: entregas\$Nombre"
