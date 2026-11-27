unit ShellFolderPanelBar;

interface

uses
  Winapi.Windows, Winapi.Messages,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  System.SysUtils, System.Variants, System.Classes, System.Types,
  ShellPanelBarExtension;

type
  TShellFolderPanelBarForm = class(TForm)
    procedure FormPaint(Sender: TObject);
    procedure FormMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure FormMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  private
    FItem: TPanelItem;

    procedure WMEraseBkgnd(var AMessage: TWmEraseBkgnd); message WM_ERASEBKGND;
    function GetItemRect(AItem: TPanelItem): TRect;
    { Private declarations }
  public
    property Item: TPanelItem read FItem write FItem;
    { Public declarations }
  end;

var
  ShellFolderPanelBarForm: TShellFolderPanelBarForm;

implementation

uses main;

{$R *.dfm}

{ TShellFolderPanelBarForm }

procedure TShellFolderPanelBarForm.FormMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
var
  LItem, LNewHotItem: TPanelItem;
  LMousePt: TPoint;
  LNeedRepaint: Boolean;
begin
  if FItem = nil then
    Exit;

  LMousePt := Point(X, Y);
  LNewHotItem := nil;
  LNeedRepaint := False;

  for LItem in FItem.Items do
  begin
    if PtInRect(GetItemRect(LItem), LMousePt) then
    begin
      LNewHotItem := LItem;
      Break;
    end;
  end;

  for LItem in FItem.Items do
  begin
    if (LItem = LNewHotItem) and (not LItem.Selected) then
    begin
      LItem.Selected := True;
      LNeedRepaint := True;
    end
    else if (LItem <> LNewHotItem) and LItem.Selected then
    begin
      LItem.Selected := False;
      LNeedRepaint := True;
    end;
  end;

  if Assigned(LNewHotItem) then
  begin
    Self.ShowHint := True;
    if Self.Hint <> LNewHotItem.DisplayName then
    begin
      Self.Hint := LNewHotItem.DisplayName;
      Application.ActivateHint(ClientToScreen(LMousePt));
    end;
  end
  else if Self.ShowHint then
  begin
    Self.Hint := '';
    Self.ShowHint := False;
    Application.CancelHint;
  end;

  if LNeedRepaint then
    Invalidate;
end;

procedure TShellFolderPanelBarForm.FormMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LItem: TPanelItem;
  LRect: TRect;
begin
  if FItem = nil then
    Exit;

  for LItem in FItem.Items do
  begin
    LRect := GetItemRect(LItem);
    if PtInRect(LRect, TPoint.Create(X, Y)) then
    begin
      case LItem.ItemType of
        itOpen:
          begin
            LItem.Execute;
            self.Visible := False;
          end;
      end;

      break;
    end;
  end;
end;

function TShellFolderPanelBarForm.GetItemRect(AItem: TPanelItem): TRect;
begin
  Result := TRect.Create(AItem.X - 5, 0, AItem.X + TMainForm(MainForm).ShellPanel.IconWidth + 5, self.Height);
end;

procedure TShellFolderPanelBarForm.FormPaint(Sender: TObject);
var
  LRect: TRect;
  LItem: TPanelItem;
begin
  self.Canvas.Brush.Color := self.Color;
  LRect.Left := 0;
  LRect.Top := 0;
  LRect.Width := self.Width;
  LRect.Height := self.Height;
  self.Canvas.FillRect(LRect);

  if FItem = nil then
    Exit;

  for LItem in FItem.Items do
  begin
    if LItem.Selected then
    begin
      Canvas.Brush.Color := self.Font.Color;
      Canvas.FillRect(GetItemRect(LItem));
    end;

    if LItem.Icon.Handle <> 0 then
    begin
      if (LItem.Icon.Width = TMainForm(MainForm).ShellPanel.IconWidth) and
         (LItem.Icon.Height = TMainForm(MainForm).ShellPanel.IconHeight) then
        self.Canvas.Draw(LItem.X, LItem.Y, LItem.Icon)
      else
        DrawIconEx(Canvas.Handle, LItem.X, LItem.Y, LItem.Icon.Handle, TMainForm(MainForm).ShellPanel.IconWidth, TMainForm(MainForm).ShellPanel.IconHeight, 0, 0, DI_NORMAL);
    end;
  end;
end;

procedure TShellFolderPanelBarForm.WMEraseBkgnd(var AMessage: TWmEraseBkgnd);
begin
  AMessage.Result := 1;
end;

end.
