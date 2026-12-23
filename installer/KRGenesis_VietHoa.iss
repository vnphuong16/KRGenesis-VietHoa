; Bộ cài Việt hóa Kingdom Rush 6: Genesis
; Biên dịch: ISCC.exe KRGenesis_VietHoa.iss
; - Chọn thư mục game (mặc định thư mục Steam trên ổ C), bộ cài ghi bản dịch thẳng vào main.kra.
; - Trước khi vá, lưu bản sao lưu nhỏ (_viethoa\main.kra.vietbak); gỡ cài đặt sẽ trả main.kra về đúng bản gốc.
; - Font tiếng Việt lấy từ Segoe UI có sẵn trong Windows của máy cài (không đóng gói font vào bộ cài).

#define AppName "Kingdom Rush Genesis - Việt Hóa"
#define AppVersion "1.0"
#define Src ".."

[Setup]
AppId=KRGenesisVietHoa
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=KRGenesis VietHoa
DefaultDirName={code:GetGameDir}
AppendDefaultDirName=no
DirExistsWarning=no
UsePreviousAppDir=no
DisableProgramGroupPage=yes
DisableDirPage=no
CreateUninstallRegKey=yes
UninstallFilesDir={app}\_viethoa
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UsedUserAreasWarning=no
OutputDir={#Src}\dist
OutputBaseFilename=KRGenesis_VietHoa_Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#AppName}

[Messages]
WelcomeLabel1=Chào mừng đến với bộ cài [name]
WelcomeLabel2=Bộ cài sẽ ghi bản Việt hóa vào file main.kra của Kingdom Rush 6: Genesis.%n%nBản gốc được sao lưu, gỡ cài đặt sẽ trả game về nguyên trạng.%n%nHãy TẮT GAME trước khi tiếp tục.
SelectDirDesc=Chọn thư mục cài game Kingdom Rush Genesis.
SelectDirLabel3=Chọn thư mục game (thư mục có file main.kra). Mặc định là thư mục Steam trên ổ C.
SelectDirBrowseLabel=Bấm Tiếp để tiếp tục. Nếu game cài ở chỗ khác, bấm Chọn... để tìm.
FinishedHeadingLabel=Đã cài xong [name]
FinishedLabelNoIcons=Mở game và chọn ngôn ngữ English trong Tùy chọn để hiển thị tiếng Việt.%n%nMuốn gỡ: vào Settings > Apps > Installed apps, tìm "[name]".%nLưu ý: khi game cập nhật qua Steam, cần chạy lại bộ cài.
ButtonNext=&Tiếp >
ButtonBack=< &Lùi
ButtonInstall=&Cài đặt
ButtonFinish=&Xong
ButtonCancel=Hủy
ButtonBrowse=&Chọn...

[Files]
Source: "bin\KraPatcher.exe"; DestDir: "{app}\_viethoa"; Flags: ignoreversion
Source: "{#Src}\README.md"; DestDir: "{app}\_viethoa"; Flags: ignoreversion
; Dữ liệu dùng để vá (thư mục tạm)
Source: "{#Src}\output\_assets\kr6-desktop\strings\en.lua"; DestDir: "{tmp}\vh\_assets\kr6-desktop\strings"; Flags: ignoreversion deleteafterinstall
Source: "{fonts}\segoeuiz.ttf"; DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "Comic Book Italic.ttf"; Flags: external ignoreversion deleteafterinstall
Source: "{fonts}\seguibl.ttf";  DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "ObelixPro.ttf"; Flags: external ignoreversion deleteafterinstall
Source: "{fonts}\seguibl.ttf";  DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "YIKES.ttf"; Flags: external ignoreversion deleteafterinstall
Source: "{fonts}\segoeuib.ttf"; DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "GroboldovPoulos.ttf"; Flags: external ignoreversion deleteafterinstall
Source: "{fonts}\seguisb.ttf";  DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "TiltWarp.ttf"; Flags: external ignoreversion deleteafterinstall
Source: "{fonts}\segoeui.ttf";  DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "NotoSansCJKkr-Regular.otf"; Flags: external ignoreversion deleteafterinstall
Source: "{fonts}\segoeuib.ttf"; DestDir: "{tmp}\vh\_assets\kr6-desktop\fonts"; DestName: "NotoSansCJKkr-Bold.otf"; Flags: external ignoreversion deleteafterinstall

[InstallDelete]
; dọn bản Việt hóa kiểu cũ (chép vào %APPDATA%)
Type: filesandordirs; Name: "{userappdata}\kingdom_rush_genesis\_assets"

[UninstallDelete]
Type: files; Name: "{app}\_viethoa\main.kra.vietbak"
Type: dirifempty; Name: "{app}\_viethoa"

[Code]
function GetGameDir(Param: String): String;
var SteamPath: String;
begin
  Result := ExpandConstant('{commonpf32}\Steam\steamapps\common\Kingdom Rush Genesis');
  if RegQueryStringValue(HKCU, 'Software\Valve\Steam', 'SteamPath', SteamPath) then
  begin
    StringChangeEx(SteamPath, '/', '\', True);
    if FileExists(SteamPath + '\steamapps\common\Kingdom Rush Genesis\main.kra') then
      Result := SteamPath + '\steamapps\common\Kingdom Rush Genesis';
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if (CurPageID = wpSelectDir) and not FileExists(AddBackslash(WizardDirValue) + 'main.kra') then
  begin
    MsgBox('Không tìm thấy main.kra trong thư mục đã chọn.' + #13#10 + 'Hãy chọn đúng thư mục cài Kingdom Rush Genesis.', mbError, MB_OK);
    Result := False;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var Rc: Integer; App: String;
begin
  if CurStep = ssPostInstall then
  begin
    App := ExpandConstant('{app}');
    if not Exec(App + '\_viethoa\KraPatcher.exe',
      'patch "' + App + '\main.kra" "' + ExpandConstant('{tmp}\vh') + '" "' + App + '\_viethoa\main.kra.vietbak"',
      '', SW_HIDE, ewWaitUntilTerminated, Rc) or (Rc <> 0) then
      MsgBox('Ghi bản Việt hóa vào main.kra THẤT BẠI (mã ' + IntToStr(Rc) + ').' + #13#10 +
             'Hãy tắt game rồi chạy lại bộ cài.', mbError, MB_OK);
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var Rc: Integer; App: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    App := ExpandConstant('{app}');
    if not Exec(App + '\_viethoa\KraPatcher.exe',
      'restore "' + App + '\main.kra" "' + App + '\_viethoa\main.kra.vietbak"',
      '', SW_HIDE, ewWaitUntilTerminated, Rc) or (Rc <> 0) then
      MsgBox('Không khôi phục được main.kra (mã ' + IntToStr(Rc) + '). Hãy tắt game rồi gỡ lại,' + #13#10 +
             'hoặc dùng "Verify integrity of game files" trên Steam.', mbError, MB_OK);
  end;
end;
