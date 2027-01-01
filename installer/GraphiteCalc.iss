; Hand-authored Graphite Calc installer. Build via scripts/Package-Windows.ps1.
; The release script supplies a fresh payload directory, verified icon and wizard images.
#ifndef AppVersion
  #error "AppVersion is required"
#endif
#ifndef PayloadDir
  #error "PayloadDir is required"
#endif
#ifndef OutputDir
  #error "OutputDir is required"
#endif
#ifndef WizardDir
  #error "WizardDir is required"
#endif
[Setup]
AppId={{F4643DFA-5CF5-44A4-A3B3-C777D8F6F619}
AppName=Graphite Calc
AppVersion={#AppVersion}
AppVerName=Graphite Calc {#AppVersion}
AppPublisher=Graphite Calc
AppPublisherURL=https://github.com/ibra-Tuna/Graphite-Calc
AppSupportURL=https://github.com/ibra-Tuna/Graphite-Calc/issues
AppUpdatesURL=https://github.com/ibra-Tuna/Graphite-Calc/releases
VersionInfoVersion={#AppVersion}
VersionInfoProductVersion={#AppVersion}
VersionInfoProductName=Graphite Calc
VersionInfoDescription=Graphite Calc Windows installer
DefaultDirName={localappdata}\Programs\Graphite Calc
DefaultGroupName=Graphite Calc
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0
DisableWelcomePage=no
DisableProgramGroupPage=yes
DisableDirPage=auto
WizardStyle=modern dynamic
WizardImageFile={#WizardDir}\welcome.png
WizardSmallImageFile={#WizardDir}\small.png
WizardImageFileDynamicDark={#WizardDir}\welcome.png
WizardSmallImageFileDynamicDark={#WizardDir}\small.png
WizardImageBackColor=$101112
WizardSmallImageBackColor=$101112
SetupIconFile={#PayloadDir}\Graphite-Calc.ico
UninstallDisplayIcon={app}\Graphite-Calc.ico
UninstallDisplayName=Graphite Calc
UsePreviousAppDir=yes
CloseApplications=yes
RestartApplications=no
Uninstallable=yes
UninstallLogMode=append
ChangesAssociations=no
ChangesEnvironment=no
OutputDir={#OutputDir}
OutputBaseFilename=Graphite-Calc-{#AppVersion}-windows-x64-setup
Compression=lzma2
SolidCompression=yes
SetupLogging=yes

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional tasks:"; Flags: unchecked

[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{group}\Graphite Calc"; Filename: "{app}\GraphiteCalc.exe"; WorkingDir: "{app}"; IconFilename: "{app}\Graphite-Calc.ico"
Name: "{autodesktop}\Graphite Calc"; Filename: "{app}\GraphiteCalc.exe"; WorkingDir: "{app}"; IconFilename: "{app}\Graphite-Calc.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\GraphiteCalc.exe"; Description: "Launch Graphite Calc"; Flags: nowait postinstall skipifsilent

[Code]
function InitializeSetup: Boolean;
begin
  // x64 install mode uses the native Windows System32 directory for the sys constant.
  Result := FileExists(ExpandConstant('{sys}\vcruntime140.dll'));
  if not Result then begin
    SuppressibleMsgBox(
      'Graphite Calc requires the Microsoft Visual C++ v14 Redistributable (x64).' + #13#10 +
      'Install the latest Microsoft-supported x64 runtime before running this setup.' + #13#10 +
      'https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist/' + #13#10 +
      'Setup does not download or install system runtimes automatically.',
      mbCriticalError, MB_OK, IDOK);
  end;
end;

procedure InitializeWizard;
begin
  WizardForm.WelcomeLabel2.Caption :=
    'Install the native Windows edition of Graphite Calc for your account.' + #13#10 + #13#10 +
    'The calculator works offline once the Microsoft Visual C++ x64 Runtime is installed. Setup does not install a compiler, browser, or background service.';
end;

// No UninstallDelete entries: only installation-owned files and shortcuts are removed.
// User-created history, preferences, and other data are deliberately left untouched.
