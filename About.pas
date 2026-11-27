unit About;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls;

type
  TAboutForm = class(TForm)
    VersionLabel: TLabel;
    Label2: TLabel;
    Button1: TButton;
    procedure Button1Click(Sender: TObject);
  private
    function GetVersion: string;
    { Private declarations }
  public
    class procedure ViewForm;

    { Public declarations }
  end;

implementation

{$R *.dfm}

procedure TAboutForm.Button1Click(Sender: TObject);
begin
  Close;
end;

class procedure TAboutForm.ViewForm;
var
  LForm: TAboutForm;
begin
  LForm := TAboutForm.Create(nil);
  try
    LForm.VersionLabel.Caption := 'Shell Panel v' + LForm.GetVersion;
    LForm.ShowModal;
  finally
    LForm.Free;
  end;
end;

function TAboutForm.GetVersion: string;
var
  LVerInfoSize: DWORD;
  LVerInfo: TBytes;
  LVerValueSize: DWORD;
  LVerValue: PVSFixedFileInfo;
  LDummy: DWORD;
begin
  Result := '';
  LVerInfoSize := GetFileVersionInfoSize(PChar(ParamStr(0)), LDummy);
  if LVerInfoSize = 0 then
    Exit;

  SetLength(LVerInfo, LVerInfoSize);
  if GetFileVersionInfo(PChar(ParamStr(0)), 0, LVerInfoSize, @LVerInfo[0]) then
  begin
    if VerQueryValue(@LVerInfo[0], '\', Pointer(LVerValue), LVerValueSize) and (LVerValueSize >= SizeOf(TVSFixedFileInfo)) then
    begin
      Result := Format('%d.%d.%d.%d', [
        HiWord(LVerValue^.dwFileVersionMS),
        LoWord(LVerValue^.dwFileVersionMS),
        HiWord(LVerValue^.dwFileVersionLS),
        LoWord(LVerValue^.dwFileVersionLS)
      ]);
    end;
  end;
end;


end.
