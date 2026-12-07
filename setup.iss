; Windows 安装包（Inno Setup）。用 tools/build_win.sh 一键打包；改版本号在 project.godot 和这里
#define Ver "1.0.1"
[Setup]
AppId=RoadSurvival3D
AppName=全民穿越公路求生 3D
AppVersion={#Ver}
AppVerName=全民穿越公路求生 3D {#Ver}
DefaultDirName={autopf}\RoadSurvival3D
DisableProgramGroupPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..\build
OutputBaseFilename=RoadSurvival3D-Setup-{#Ver}
SetupIconFile=..\assets\icon.ico
UninstallDisplayIcon={app}\RoadSurvival3D.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
[Languages]
Name: "zh"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"
[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"
[Files]
Source: "..\build\win\RoadSurvival3D.exe"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{autoprograms}\全民穿越公路求生 3D"; Filename: "{app}\RoadSurvival3D.exe"
Name: "{autodesktop}\全民穿越公路求生 3D"; Filename: "{app}\RoadSurvival3D.exe"; Tasks: desktopicon
[Run]
Filename: "{app}\RoadSurvival3D.exe"; Description: "{cm:LaunchProgram,全民穿越公路求生 3D}"; Flags: nowait postinstall skipifsilent
