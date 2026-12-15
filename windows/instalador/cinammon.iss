; Instalador de Cinammon para Windows (Inno Setup)
#define AppVersion GetEnv("APP_VERSION")
[Setup]
AppId={{8C3B2A61-4E1F-4C8B-9D2E-5A7F0C1B3E44}
AppName=Cinammon
AppVersion={#AppVersion}
AppPublisher=Cinammon
AppPublisherURL=https://cinammon.net
AppSupportURL=https://cinammon.net
DefaultDirName={autopf}\Cinammon
DefaultGroupName=Cinammon
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\..\build\instalador
OutputBaseFilename=Cinammon-{#AppVersion}-Windows
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\Cinammon.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=force
RestartApplications=no
UsePreviousPrivileges=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear un acceso directo en el escritorio"; GroupDescription: "Accesos directos:"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Cinammon"; Filename: "{app}\Cinammon.exe"
Name: "{autodesktop}\Cinammon"; Filename: "{app}\Cinammon.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Cinammon.exe"; Description: "Abrir Cinammon"; Flags: nowait postinstall skipifsilent
; Al actualizarse sola desde la app (instalador en silencio), vuelve a abrirla
Filename: "{app}\Cinammon.exe"; Flags: nowait runasoriginaluser; Check: WizardSilent
