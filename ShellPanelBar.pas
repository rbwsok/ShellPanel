unit ShellPanelBar;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, System.Types, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.Menus,

  ShellPanelBarExtension, ShellFolderPanelBar;

type
  TShellPanelForm = class(TForm)
    PopupMenu: TPopupMenu;
    ExitMenuItem: TMenuItem;
    RestartMenuItem: TMenuItem;
    About1: TMenuItem;
    N1: TMenuItem;
    N2: TMenuItem;
    procedure ExitMenuItemClick(Sender: TObject);
    procedure FormPaint(Sender: TObject);
    procedure FormMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure FormMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure PopupMenuPopup(Sender: TObject);
    procedure RestartMenuItemClick(Sender: TObject);
    procedure About1Click(Sender: TObject);
    procedure FormMouseLeave(Sender: TObject);
  private
    FFolderPanel: TShellFolderPanelBarForm;
    FHotItem: TPanelItem;
    procedure WMEraseBkgnd(var Message: TWmEraseBkgnd); message WM_ERASEBKGND;

    { Private declarations }
  public
    MainForm: TForm;

    { Public declarations }
  end;

implementation

uses main, About;

{$R *.dfm}

procedure TShellPanelForm.About1Click(Sender: TObject);
begin
  TAboutForm.ViewForm;
end;

procedure TShellPanelForm.ExitMenuItemClick(Sender: TObject);
begin
  MainForm.Close;
end;

procedure TShellPanelForm.FormCreate(Sender: TObject);
begin
  FFolderPanel := TShellFolderPanelBarForm.Create(TComponent(Sender));
  FFolderPanel.Visible := False;
end;

procedure TShellPanelForm.FormDestroy(Sender: TObject);
begin
  FFolderPanel.Free;
end;

procedure TShellPanelForm.FormMouseLeave(Sender: TObject);
begin
  if Assigned(FHotItem) then
  begin
    FHotItem.Selected := False;
    FHotItem := nil;
    Self.Hint := '';
    Self.ShowHint := False;
    Application.CancelHint;
    Invalidate;
  end;
end;

procedure TShellPanelForm.FormMouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);
var
  LPanel: TShellPanelBarExtension;
  LItem, LNewHotItem: TPanelItem;
  LMousePt: TPoint;
begin
  LPanel := TMainForm(MainForm).ShellPanel;
  LMousePt := Point(X, Y);
  LNewHotItem := nil;

  // Ищем элемент под курсором (останавливаемся сразу, как нашли)
  for LItem in LPanel.Items do
  begin
    if PtInRect(LPanel.GetItemRect(LItem), LMousePt) then
    begin
      LNewHotItem := LItem;
      Break;
    end;
  end;

  // Обновляем состояние и перерисовываем ТОЛЬКО если элемент под курсором изменился
  if LNewHotItem <> FHotItem then
  begin
    if Assigned(FHotItem) then
      FHotItem.Selected := False;

    FHotItem := LNewHotItem;

    if Assigned(FHotItem) then
    begin
      FHotItem.Selected := True;
      Self.Hint := FHotItem.DisplayName;
      Self.ShowHint := True;
      Application.ActivateHint(ClientToScreen(LMousePt));
    end
    else
    begin
      Self.Hint := '';
      Self.ShowHint := False;
      Application.CancelHint;
    end;

    // Перерисовываем окно только при реальной смене выделения!
    Invalidate;
  end;
end;

procedure TShellPanelForm.FormMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  LPanel: TShellPanelBarExtension;
  LItem: TPanelItem;
  LRect: TRect;
  LClickPt: TPoint;
  LShouldKeepFolderOpen: Boolean;
  LItemCount: Integer;
  LScreenPos: TPoint;
  LFolderWidth, LFolderHeight: Integer;
begin
  if Button <> mbLeft then
    Exit;

  LPanel := TMainForm(MainForm).ShellPanel;
  LClickPt := Point(X, Y);
  LShouldKeepFolderOpen := False;

  for LItem in LPanel.Items do
  begin
    LRect := LPanel.GetItemRect(LItem);
    if PtInRect(LRect, LClickPt) then
    begin
      case LItem.ItemType of
        itOpen:
          begin
            // Сначала прячем панель папки, затем запускаем действие
            FFolderPanel.Visible := False;
            FFolderPanel.Item := nil;
            LItem.Execute;
            Exit;
          end;

        itFolder:
          begin
            LItemCount := LItem.Items.Count;
            // Если папка пустая или кликнули по УЖЕ открытой папке — просто закрываем её
            if (LItemCount > 0) and (not FFolderPanel.Visible or (FFolderPanel.Item <> LItem)) then
            begin
              FFolderPanel.Item := LItem;
              FFolderPanel.Color := Self.Color;
              FFolderPanel.Font.Color := Self.Font.Color;

              // Переводим локальные координаты элемента в экранные
              LScreenPos := ClientToScreen(Point(LRect.Left, LRect.Top));

              // Переводим локальные координаты элемента в экранные
              LScreenPos := ClientToScreen(Point(LRect.Left, LRect.Top));

              case LPanel.PanelPlacement of
                ppTop:
                  begin
                    // Панель сверху: папка открывается вертикально ВНИЗ
                    LFolderWidth := LRect.Width + 4;
                    LFolderHeight := LPanel.IconHeight * LItemCount + LPanel.EDGE_OFFSET * 2 + LPanel.BETWEEN_OFFSET * (LItemCount - 1);

                    FFolderPanel.SetBounds(
                      LScreenPos.X - 2,
                      Self.Top + Self.Height,
                      LFolderWidth,
                      LFolderHeight
                    );
                  end;

                ppBottom:
                  begin
                    // Горизонтальная панель: папка открывается вертикальным столбцом ВВЕРХ
                    LFolderWidth := LRect.Width + 4;
                    LFolderHeight := LPanel.IconHeight * LItemCount + LPanel.EDGE_OFFSET * 2 + LPanel.BETWEEN_OFFSET * (LItemCount - 1);

                    FFolderPanel.SetBounds(
                      LScreenPos.X - 2,
                      Self.Top - LFolderHeight,
                      LFolderWidth,
                      LFolderHeight
                    );
                  end;

                ppLeft:
                  begin
                    // Вертикальная панель слева: папка открывается вправо
                    LFolderWidth := LPanel.IconWidth * LItemCount + LPanel.EDGE_OFFSET * 2 + LPanel.BETWEEN_OFFSET * (LItemCount - 1);
                    LFolderHeight := LRect.Height + 4;

                    FFolderPanel.SetBounds(
                      Self.Left + Self.Width,
                      LScreenPos.Y - 2,
                      LFolderWidth,
                      LFolderHeight
                    );
                  end;

                else // ppRight, ppNone
                  begin
                    // Вертикальная панель справа: папка открывается влево
                    LFolderWidth := LPanel.IconWidth * LItemCount + LPanel.EDGE_OFFSET * 2 + LPanel.BETWEEN_OFFSET * (LItemCount - 1);
                    LFolderHeight := LRect.Height + 4;

                    FFolderPanel.SetBounds(
                      Self.Left - LFolderWidth,
                      LScreenPos.Y - 2,
                      LFolderWidth,
                      LFolderHeight
                    );
                  end;
              end;

              if not FFolderPanel.Visible then
                FFolderPanel.Visible := True;

              LShouldKeepFolderOpen := True;

              FFolderPanel.Invalidate;
            end;
          end;
      end;

      Break;
    end;
  end;

  if not LShouldKeepFolderOpen then
  begin
    FFolderPanel.Visible := False;
    FFolderPanel.Item := nil;
  end;
end;

procedure TShellPanelForm.FormPaint(Sender: TObject);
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

  for LItem in TMainForm(MainForm).ShellPanel.Items do
  begin
    if LItem.Selected then
    begin
      Canvas.Brush.Color := self.Font.Color;
      Canvas.FillRect(TMainForm(MainForm).ShellPanel.GetItemRect(LItem));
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

procedure TShellPanelForm.PopupMenuPopup(Sender: TObject);
begin
  FFolderPanel.Visible := False;
  FFolderPanel.Item := nil;
end;

procedure TShellPanelForm.RestartMenuItemClick(Sender: TObject);
begin
  TMainForm(MainForm).RestartPanel;
end;

procedure TShellPanelForm.WMEraseBkgnd(var Message: TWmEraseBkgnd);
begin
  Message.Result := 1;
end;

end.
