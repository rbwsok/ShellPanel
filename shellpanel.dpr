program shellpanel;

{$R 'version.res' 'version.rc'}

uses
  DefProject in 'Utils\DefProject.pas',
  Vcl.Forms,
  main in 'main.pas' {MainForm},
  ShellPanelBar in 'ShellPanelBar.pas' {ShellPanelForm},
  ShellPanelBarExtension in 'ShellPanelBarExtension.pas',
  ShellFolderPanelBar in 'ShellFolderPanelBar.pas' {ShellFolderPanelBarForm},
  About in 'About.pas' {AboutForm},
  XMLHelper in 'Utils\XMLHelper.pas',
  FloatHelper in 'Utils\FloatHelper.pas';

{$R *.res}

begin
{$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
{$ENDIF}

  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.ShowMainForm := False;
  Application.CreateForm(TMainForm, MainForm);
  Application.CreateForm(TShellFolderPanelBarForm, ShellFolderPanelBarForm);
  Application.Run;
end.
