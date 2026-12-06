#ifndef SourceDir
#error SourceDir must be supplied by package-lite.ps1
#endif
#ifndef OutputDir
#error OutputDir must be supplied by package-lite.ps1
#endif
#ifndef OutputBaseFilename
#define OutputBaseFilename "LumeLiteSetup-1.1.6"
#endif
#ifndef IconFile
#error IconFile must be supplied by package-lite.ps1
#endif

[Setup]
AppId={{9F2A7C4E-2D6B-4A8F-9C3E-7B5D1A6C8E20}
AppName=Lume Lite
AppVersion=1.1.6
AppPublisher=Lume Lite
AppPublisherURL=https://lumedesktop.com/
AppSupportURL=https://lumedesktop.com/
AppUpdatesURL=https://lumedesktop.com/
DefaultDirName=D:\lume-lite
UsePreviousAppDir=yes
UninstallLogMode=overwrite
DefaultGroupName=Lume Lite
DisableProgramGroupPage=yes
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile={#IconFile}
UninstallDisplayIcon={app}\LumeShell.exe
Compression=lzma2/ultra64
SolidCompression=yes
#ifdef LumeParallelCompression
LZMANumBlockThreads=3
LZMABlockSize=196608
LZMAUseSeparateProcess=yes
#endif
WizardStyle=modern
ArchitecturesAllowed=x64compatible
PrivilegesRequired=admin
ChangesAssociations=yes
DisableDirPage=no
DirExistsWarning=no
CloseApplications=yes
RestartApplications=no
LanguageDetectionMethod=uilanguage
ShowLanguageDialog=yes
VersionInfoVersion=1.1.6
VersionInfoCompany=Lume Lite
VersionInfoDescription=Lume Lite Setup
VersionInfoProductName=Lume Lite
VersionInfoProductVersion=1.1.6

[Languages]
Name: "chinesesimp"; MessagesFile: "{#SourcePath}\installer-languages\ChineseSimplified.isl"

[Dirs]
Name: "{app}\Data"; Permissions: users-modify; Flags: uninsneveruninstall

[Files]
Source: "{#SourceDir}\LumeLauncher.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\LumeShell.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\LumeGlass.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\LumeGlass.NOTICE"; DestDir: "{app}"; Flags: ignoreversion
#if DirExists(SourceDir + "\Assets")
Source: "{#SourceDir}\Assets\*"; DestDir: "{app}\Assets"; Flags: ignoreversion recursesubdirs createallsubdirs
#endif
Source: "{#SourceDir}\WebView2Loader.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\WebView2-LICENSE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\WebView2-NOTICE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\WidgetUI-LICENSE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\WidgetUI-SOURCES.md"; DestDir: "{app}"; Flags: ignoreversion
#if DirExists(SourceDir + "\licenses")
Source: "{#SourceDir}\licenses\*"; DestDir: "{app}\licenses"; Flags: ignoreversion recursesubdirs createallsubdirs
#endif
Source: "{#SourceDir}\ui\*"; DestDir: "{app}\ui"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\ui-recovery\*"; DestDir: "{app}\ui-recovery"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\AcceptanceNotes.txt"; DestDir: "{app}"; Flags: ignoreversion

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; GroupDescription: "附加快捷方式："

[Registry]
Root: HKLM; Subkey: "Software\Classes\lume-lite"; ValueType: string; ValueName: ""; ValueData: "URL:Lume Lite"
Root: HKLM; Subkey: "Software\Classes\lume-lite"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKLM; Subkey: "Software\Classes\lume-lite\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\LumeShell.exe,0"
Root: HKLM; Subkey: "Software\Classes\lume-lite\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\LumeShell.exe"" --login-callback ""%1"""

[Icons]
Name: "{group}\Lume Lite"; Filename: "{app}\LumeShell.exe"; WorkingDir: "{app}"; IconFilename: "{app}\LumeShell.exe"
Name: "{autodesktop}\Lume Lite"; Filename: "{app}\LumeShell.exe"; WorkingDir: "{app}"; IconFilename: "{app}\LumeShell.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\LumeShell.exe"; Description: "运行 Lume Lite"; Flags: postinstall nowait skipifsilent
