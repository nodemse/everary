; Everary : .exe unique "portable". Double-clic -> extraction silencieuse dans
; %LOCALAPPDATA%\Everary-Portable puis lancement automatique (aucun droit admin requis).
; Compilé par le workflow release.yml :
;   ISCC /DAppVersion=2.1.7 /DSourceDir=<dossier Release> /DOutDir=out /DOutName=everary-2-1-7-windows-portable windows\installer\everary_portable.iss
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{6F1B2C84-5E0A-4C0E-9B53-0A1B2C3D4E5F}
AppName=Everary (portable)
AppVersion={#AppVersion}
DefaultDirName={localappdata}\Everary-Portable
PrivilegesRequired=lowest
Uninstallable=no
CreateAppDir=yes
DisableWelcomePage=yes
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
DisableFinishedPage=yes
SolidCompression=yes
Compression=lzma2/max
OutputDir={#OutDir}
OutputBaseFilename={#OutName}
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes
RestartApplications=no

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Run]
Filename: "{app}\everary.exe"; Flags: nowait runasoriginaluser
