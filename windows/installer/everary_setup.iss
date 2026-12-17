; Everary : installeur Windows classique (.exe). Installe l'app, l'ajoute à « Applications installées »
; (désinstallation possible) et propose un raccourci menu Démarrer et/ou bureau.
; ISCC /DAppVersion=2.1.7 /DSourceDir=<dossier Release> /DOutDir=out /DOutName=everary-2-1-7-windows-setup windows\installer\everary_setup.iss
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{B3D6E1A2-7C4F-4E58-A1D9-5F2C8E9B7A10}
AppName=Everary
AppVersion={#AppVersion}
AppPublisher=Everary
DefaultDirName={autopf}\Everary
DefaultGroupName=Everary
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
UninstallDisplayIcon={app}\everary.exe
DisableProgramGroupPage=yes
SolidCompression=yes
Compression=lzma2/max
OutputDir={#OutDir}
OutputBaseFilename={#OutName}
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes
ChangesAssociations=yes

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "startmenuicon"; Description: "Ajouter Everary au menu Démarrer"; GroupDescription: "Raccourcis :"
Name: "desktopicon"; Description: "Créer un raccourci sur le bureau"; GroupDescription: "Raccourcis :"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Registry]
; Fichiers .jwpub / .jwlibrary / .jwlplaylist / .everary : « Ouvrir avec Everary » (importés au lancement). HKA = HKLM si installé
; pour tous les utilisateurs, HKCU sinon.
Root: HKA; Subkey: "Software\Classes\.jwpub"; ValueType: string; ValueName: ""; ValueData: "Everary.File"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.jwlibrary"; ValueType: string; ValueName: ""; ValueData: "Everary.File"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.jwlplaylist"; ValueType: string; ValueName: ""; ValueData: "Everary.File"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.everary"; ValueType: string; ValueName: ""; ValueData: "Everary.File"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Everary.File"; ValueType: string; ValueName: ""; ValueData: "Fichier Everary"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Everary.File\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\everary.exe,0"
Root: HKA; Subkey: "Software\Classes\Everary.File\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\everary.exe"" ""%1"""

[Icons]
Name: "{autoprograms}\Everary"; Filename: "{app}\everary.exe"; Tasks: startmenuicon
Name: "{autodesktop}\Everary"; Filename: "{app}\everary.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\everary.exe"; Description: "Lancer Everary"; Flags: nowait postinstall skipifsilent
