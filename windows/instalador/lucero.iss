; Instalador de Lucero para Windows (Inno Setup, gratis: https://jrsoftware.org/isinfo.php).
; Se instala sin pedir permisos de administrador, en la carpeta de programas del usuario.
; Uso: herramientas/instalador_windows.ps1 (compila la app y crea entregas/Lucero-X-Instalador.exe).

#ifndef Version
  #define Version "0.0.0"
#endif

[Setup]
AppId={{6E3C1A52-8B7D-4F1E-9C2A-5D4B3E2F1A70}
AppName=Lucero
AppVersion={#Version}
AppVerName=Lucero {#Version}
AppPublisher=Noche comfy
DefaultDirName={autopf}\Lucero
DefaultGroupName=Lucero
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\..\entregas
OutputBaseFilename=Lucero-{#Version}-Instalador
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\Lucero.exe
UninstallDisplayName=Lucero
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "escritorio"; Description: "Crear un acceso directo en el escritorio"; GroupDescription: "Accesos directos:"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; La extensión del navegador (Lucero Enfoque), sin sus pruebas: se carga desde aquí (Ajustes › Extensión del navegador).
Source: "..\..\extension\*"; DestDir: "{app}\extension"; Excludes: "dev\*"; Flags: ignoreversion recursesubdirs createallsubdirs
; Librerías de Visual C++ (por si el ordenador no las tiene).
Source: "{sys}\msvcp140.dll"; DestDir: "{app}"; Flags: external ignoreversion
Source: "{sys}\vcruntime140.dll"; DestDir: "{app}"; Flags: external ignoreversion
Source: "{sys}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: external ignoreversion

[Icons]
Name: "{autoprograms}\Lucero"; Filename: "{app}\Lucero.exe"; Comment: "Tu agenda del insti"
Name: "{autodesktop}\Lucero"; Filename: "{app}\Lucero.exe"; Tasks: escritorio

[Run]
Filename: "{app}\Lucero.exe"; Description: "Abrir Lucero"; Flags: nowait postinstall skipifsilent
