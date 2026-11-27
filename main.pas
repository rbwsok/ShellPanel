unit main;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs,

  ShellPanelBarExtension, ShellPanelBar;

type
  TMainForm = class(TForm)
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    FExePath: String;
    FPanel: TShellPanelBarExtension;
    FShellPanelForm: TShellPanelForm;

    { Private declarations }
  public
    procedure RestartPanel;

    property ShellPanel: TShellPanelBarExtension read FPanel;

    { Public declarations }
  end;

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

procedure TMainForm.FormCreate(Sender: TObject);
begin
  Application.HintHidePause := 20 * 60 * 1000;
  Application.HintPause := 0;
  Application.HintColor := $DDFDFF;
  FExePath := IncludeTrailingPathDelimiter(ExtractFilePath(application.ExeName));

  if Application.ShowMainForm = False then
    FormShow(Sender);
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FPanel.Free;
  FShellPanelForm.Free;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  FShellPanelForm := TShellPanelForm.Create(self);
  FShellPanelForm.MainForm := self;
  FPanel := TShellPanelBarExtension.Create(FShellPanelForm);
  FPanel.LoadXML(FExePath + 'panel.xml', FExePath);
  FPanel.Show;
  FPanel.CalcPlacementItems;
end;

procedure TMainForm.RestartPanel;
begin
  FPanel.Free;
  FShellPanelForm.Free;

  FormShow(nil);
end;

end.
