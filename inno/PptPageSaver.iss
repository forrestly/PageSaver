; VSTO 加载项 Inno Setup 脚本（注册表本地部署，|vstolocal）
; 部署文件由 Build-Inno.ps1 准备到 Installer\ 目录后，用 ISCC 编译本文件

#define MyAppName "PPT 页面另存助手"
#define MyAppVersion "1.0.0.3"
#define MyAppPublisher "Forre"
#define MyAddinKey "Software\Microsoft\Office\PowerPoint\Addins\PptPageSaver"
#define MyAppId "{{8C4F6E1A-9B2D-4E7F-A3C5-6D8E0F1B2A90}}"
#define MyInclusionKey "Software\Microsoft\VSTO\Security\Inclusion\8C4F6E1A-9B2D-4E7F-A3C5-6D8E0F1B2A90"
; 与 .vsto 里 StrongNameSignature 的 RSAKeyValue 一致，VSTO 信任列表需要
#define MyPublicKey "<RSAKeyValue><Modulus>y3EROhk9w/OMB7Pwf3+nRG4d/+Em7t0KGi+6CPtcoAdbdCFRbxU1YtKX331Wu411xWB51sy50m/ygr4iSmnaGzw48q2hWVOGqFUU9uPw3TJwLMLVRiJPnE9nBLr3U5VengT4tu1auyR0qnh4BO5fH9uP5X7u8FmCcdWjk064s6k=</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>"

[Setup]
AppId={#MyAppId}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\PptPageSaver
DefaultGroupName={#MyAppName}
OutputDir=..\installer
OutputBaseFilename=PptPageSaver-Setup-1.0.0.3
Compression=lzma2/max
SolidCompression=yes
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableDirPage=no
UninstallDisplayIcon={app}\PptPageSaver.vsto
MinVersion=6.1.7600

[Languages]
; 官方包不含简体中文语言文件，用默认英文；功能不受影响
Name: "default"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "Installer\PptPageSaver.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "Installer\PptPageSaver.dll.manifest"; DestDir: "{app}"; Flags: ignoreversion
Source: "Installer\PptPageSaver.vsto"; DestDir: "{app}"; Flags: ignoreversion
Source: "Installer\Microsoft.Office.Tools.Common.v4.0.Utilities.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "Installer\vstor_redist.exe"; DestDir: "{app}"; Flags: ignoreversion

[Registry]
; |vstolocal 告诉 VSTO 运行时这是本地安装，不要走 ClickOnce
Root: HKCU; Subkey: "{#MyAddinKey}"; ValueType: string; ValueName: "FriendlyName"; ValueData: "{#MyAppName}"; Flags: uninsdeletekey
Root: HKCU; Subkey: "{#MyAddinKey}"; ValueType: string; ValueName: "Description"; ValueData: "选中幻灯片，右键另存为 PPTX / PDF 或发邮件"; Flags: uninsdeletevalue
Root: HKCU; Subkey: "{#MyAddinKey}"; ValueType: dword; ValueName: "LoadBehavior"; ValueData: "3"; Flags: uninsdeletevalue
; Manifest 与 VSTO 信任项在 [Code] 里写：必须把 {app} 的反斜杠换成正斜杠，
; 否则 VSTO 解析 file URI 时会把 .vsto 文件名吃掉，且自签名清单不在信任列表会被拒。

[Run]
; VSTO Runtime：注册表里有就不装，缺了才静默装（离线内置）
Filename: "{app}\vstor_redist.exe"; Parameters: "/q /norestart"; Flags: waituntilterminated skipifdoesntexist; Check: NeedVstoRuntime; StatusMsg: "Installing VSTO Runtime..."

[Code]
var
  InstallResult: Integer;

function NeedVstoRuntime: Boolean;
begin
  Result := not (
    RegKeyExists(HKLM, 'SOFTWARE\Microsoft\VSTO Runtime Setup\v4R') or
    RegKeyExists(HKLM, 'SOFTWARE\WOW6432Node\Microsoft\VSTO Runtime Setup\v4R') or
    RegKeyExists(HKCU, 'SOFTWARE\Microsoft\VSTO Runtime Setup\v4R')
  );
end;

// 静默卸载旧版 ClickOnce 安装：
// ClickOnce 版会在 Addins 注册表写 Manifest=file:///...vsto（无 |vstolocal），
// 从这个路径直接调 VSTOInstaller.exe /uninstall。
procedure UninstallLegacyClickOnce;
var
  OldManifest, VstoPath, VstoInst: String;
  P: Integer;
begin
  VstoInst := ExpandConstant('{cf}\Microsoft Shared\VSTO\10.0\VSTOInstaller.exe');
  if not FileExists(VstoInst) then Exit;

  RegQueryStringValue(HKCU,
    'Software\Microsoft\Office\PowerPoint\Addins\PptPageSaver', 'Manifest', OldManifest);
  // 含 |vstolocal 说明已是本地部署版，不用卸载
  if Pos('vstolocal', OldManifest) > 0 then Exit;
  if Pos('file:///', OldManifest) = 0 then Exit;

  VstoPath := OldManifest;
  P := Pos('.vsto', VstoPath);
  if P = 0 then Exit;
  VstoPath := Copy(VstoPath, 1, P + 4);
  Exec(VstoInst, '/uninstall ' + VstoPath, '', SW_HIDE,
    ewWaitUntilTerminated, InstallResult);
end;

// 写 Manifest（正斜杠 file URI）+ VSTO 信任列表项
procedure WriteVstoDeployment;
var
  AppDir, Uri: String;
begin
  AppDir := ExpandConstant('{app}');
  StringChange(AppDir, '\', '/');            // C:\a\b -> C:/a/b
  Uri := 'file:///' + AppDir + '/PptPageSaver.vsto';

  RegWriteStringValue(HKCU, '{#MyAddinKey}', 'Manifest', Uri + '|vstolocal');
  RegWriteStringValue(HKCU, '{#MyInclusionKey}', 'Url', Uri);
  RegWriteStringValue(HKCU, '{#MyInclusionKey}', 'PublicKey', '{#MyPublicKey}');
end;

// 卸载时清掉信任项
procedure RemoveVstoTrust;
begin
  RegDeleteKeyIncludingSubkeys(HKCU, '{#MyInclusionKey}');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then UninstallLegacyClickOnce;
  if CurStep = ssPostInstall then WriteVstoDeployment;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then RemoveVstoTrust;
end;
