unit ShellPanelBarExtension;

interface

uses Winapi.Windows, Winapi.Messages, Winapi.ActiveX, Winapi.ShellAPI, Winapi.ShlObj,
Vcl.Forms, Vcl.Graphics,
System.Variants, System.SysUtils, System.Win.ComObj, System.Classes, System.Generics.Collections;

type
  TItemType = (itUnknown, itOpen, itFolder);

  TPanelItem = class
  private
    FItemType: TItemType;
    FFilename: String;
    FDisplayName: String;
    FParams: String;
    FDirectory: String;
    FIcon: TIcon;
    FX, FY: Integer;
    FSelected: Boolean;

    FItems: TObjectList<TPanelItem>;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Execute;

    property ItemType: TItemType read FItemType write FItemType;
    property Filename: String read FFilename write FFilename;
    property Params: String read FParams write FParams;
    property Directory: String read FDirectory write FDirectory;
    property DisplayName: String read FDisplayName write FDisplayName;
    property Icon: TIcon read FIcon write FIcon;
    property X: Integer read FX write FX;
    property Y: Integer read FY write FY;
    property Selected: Boolean read FSelected write FSelected;
    property Items: TObjectList<TPanelItem> read FItems;
  end;

  TPanelPlacement = (ppNone, ppLeft, ppRight, ppTop, ppBottom);

  TShellPanelBarExtension = class
  const
    EDGE_OFFSET = 5; // ������ ������ � �����
    BETWEEN_OFFSET = 10; // ���������� ����� ��������
  private
    FForm: TForm;

    FPanelName: String;
    FPanelPlacement: TPanelPlacement; // ������������ - �����, ������, ������, �����
    FPanelBackgroundColor, FPanelSelectionColor: TColor;

    FPanelWidth: Integer;

    FIconWidth: Integer;
    FIconHeight: Integer;
    FItems: TObjectList<TPanelItem>;

    FOldFormWndProc: TWndMethod;
    FAppBarRegistered: Boolean;

    procedure GetIcon(const AFullFileName: String; var AIcon: TIcon; AIconIndex: Integer; AIconWidth: Integer);
    function GetFileNameFromLink(AParentWnd: HWND; const ALinkFileName: string; out AFileName: string): Boolean;

    procedure UpdateAppBarPos;
    procedure UnregisterAppBar;

    procedure FormWndProc(var Message: TMessage);

    function ExtractFileNameEx(const AFileName: String; AShowExtension: Boolean): String;
  public
    constructor Create(AForm: TForm);
    destructor Destroy; override;

    procedure Show;
    procedure Hide;

    function LoadXML(const AFilename, AFilepath: String): Boolean;
    procedure CalcPlacementItems;

    function GetItemRect(AItem: TPanelItem): TRect;

    property IconWidth: Integer read FIconWidth write FIconWidth;
    property IconHeight: Integer read FIconHeight write FIconHeight;
    property Items: TObjectList<TPanelItem> read FItems;
    property PanelPlacement: TPanelPlacement read FPanelPlacement;
  end;

const
  WM_APPBAR_NOTIFY = WM_USER + 100;

implementation

uses XMLHelper;

{ TPanelItem }

constructor TPanelItem.Create;
begin
  FIcon := TIcon.Create;
  FItems := TObjectList<TPanelItem>.Create;
end;

destructor TPanelItem.Destroy;
begin
  FIcon.Free;
  FItems.Free;
  inherited;
end;

procedure TPanelItem.Execute;
var
  LParams: PChar;
  LDirectory: PChar;
begin
  LParams := nil;
  if not FParams.IsEmpty then
    LParams := PChar(FParams);

  LDirectory := nil;
  if not FDirectory.IsEmpty then
    LDirectory := PChar(FDirectory);

  ShellExecute(0, 'open', PChar(FFilename), LParams, LDirectory, SW_SHOW)
end;

{ TShellPanelBarExtension }

function TShellPanelBarExtension.GetItemRect(AItem: TPanelItem): TRect;
begin
  case self.FPanelPlacement of
    ppNone,
    ppLeft,
    ppRight:
      Result := TRect.Create(0, AItem.Y - 5, FForm.Width, AItem.Y + IconHeight + 5);
    ppTop,
    ppBottom:
      Result := TRect.Create(AItem.X - 5, 0, AItem.X + IconWidth + 5, FForm.Height);
  end;
end;

procedure TShellPanelBarExtension.CalcPlacementItems;
var
  i, j, LCount, LSubCount: Integer;
begin
  LCount := FItems.Count;
  case FPanelPlacement of
    ppNone, ppLeft, ppRight:
      begin
        for i := 0 to LCount - 1 do
        begin
          FItems[i].X := EDGE_OFFSET + 1;
          FItems[i].Y := FForm.Height - ((LCount - i) * (IconHeight + BETWEEN_OFFSET));

          if FItems[i].ItemType = itFolder then
          begin
            LSubCount := FItems[i].Items.Count;
            for j := 0 to LSubCount - 1 do
            begin
              FItems[i].Items[j].X := EDGE_OFFSET + 1 + j * (IconWidth + BETWEEN_OFFSET);
              FItems[i].Items[j].Y := EDGE_OFFSET + 1;
            end;
          end;
        end;
      end;

    ppTop, ppBottom:
      begin
        for i := 0 to LCount - 1 do
        begin
          // ������ ������
          FItems[i].X := FForm.Width - ((LCount - i) * (IconWidth + BETWEEN_OFFSET));
          FItems[i].Y := EDGE_OFFSET + 1;

          // ���� ����� �������������� � ��� �������������� ������:
          if FItems[i].ItemType = itFolder then
          begin
            LSubCount := FItems[i].Items.Count;
            for j := 0 to LSubCount - 1 do
            begin
              FItems[i].Items[j].X := EDGE_OFFSET + 1;
              FItems[i].Items[j].Y := EDGE_OFFSET + 1 + j * (IconHeight + BETWEEN_OFFSET);
            end;
          end;
        end;
      end;
  end;
end;

constructor TShellPanelBarExtension.Create(AForm: TForm);
begin
  self.FForm := AForm;

  FItems := TObjectList<TPanelItem>.Create;

  FForm.BorderStyle := bsNone;
  FForm.BorderIcons := [];
  //FForm.DoubleBuffered := True;

  // ������������� ������� ��������� ����� ��� ��������� ��������� �� Shell
  FOldFormWndProc := FForm.WindowProc;
  FForm.WindowProc := FormWndProc;
end;

destructor TShellPanelBarExtension.Destroy;
begin
  Hide;

  UnregisterAppBar;
  if Assigned(FForm) then
    FForm.WindowProc := FOldFormWndProc;

  Items.Free;
  inherited;
end;

function TShellPanelBarExtension.LoadXML(const AFilename, AFilepath: String): Boolean;

  function GetSpecialFolderPath(csidl: Integer): String;
  const
    SHGFP_TYPE_CURRENT = 0;
  var
    path: array [0..MAX_PATH] of char;
  begin
    Result := '';
    if SUCCEEDED(SHGetFolderPath(0, csidl, 0, SHGFP_TYPE_CURRENT, @path[0])) then
      Result := IncludeTrailingPathDelimiter(path);
  end;

  procedure GetOpenItem(LItem: TPanelItem; LItemNode: Variant);
  var
    LToLinkFileName, LIconFileName, LPath: String;
  begin
    LItem.ItemType := itOpen;
    LItem.Filename := TXMLHelper.GetStringAttribute(LItemNode, 'File', '');
    if Lowercase(ExtractFileExt(LItem.Filename)) = '.lnk' then
    begin
      LIconFileName := TXMLHelper.GetStringAttribute(LItemNode, 'Icon', '');
      if LIconFileName = '' then
      begin
        if ExtractFileDrive(LItem.Filename) <> '' then
          LPath := LItem.Filename
        else
          LPath := AFilepath + LItem.Filename;

        if GetFileNameFromLink(0, LPath, LToLinkFileName) then
          GetIcon(LToLinkFileName, LItem.FIcon, 0, IconWidth);
      end
      else
      begin
        if ExtractFileDrive(LIconFileName) <> '' then
          LPath := LIconFileName
        else
          LPath := AFilepath + LIconFileName;

        GetIcon(LPath, LItem.FIcon, 0, IconWidth);
      end;
    end
    else
    if Lowercase(ExtractFileExt(LItem.Filename)) = '.msc' then
    begin
      LIconFileName := TXMLHelper.GetStringAttribute(LItemNode, 'Icon', '');
      if LIconFileName = '' then
      begin
        if ExtractFileDrive(LItem.Filename) <> '' then
          LPath := LItem.Filename
        else
          LPath := GetSpecialFolderPath(CSIDL_SYSTEM) + LItem.Filename;

        GetIcon(LPath, LItem.FIcon, 0, IconWidth);
      end
      else
      begin
        if ExtractFileDrive(LIconFileName) <> '' then
          LPath := LIconFileName
        else
          LPath := AFilepath + LIconFileName;

        GetIcon(LPath, LItem.FIcon, 0, IconWidth);
      end;
    end
    else
    begin
      LIconFileName := TXMLHelper.GetStringAttribute(LItemNode, 'Icon', '');
      if LIconFileName = '' then
      begin
        if ExtractFileDrive(LItem.Filename) <> '' then
          LPath := LItem.Filename
        else
          LPath := AFilepath + LItem.Filename;
      end
      else
      begin
        if ExtractFileDrive(LIconFileName) <> '' then
          LPath := LIconFileName
        else
          LPath := AFilepath + LIconFileName;
      end;

      GetIcon(LPath, LItem.FIcon, 0, IconWidth)
    end;

    LItem.DisplayName := TXMLHelper.GetStringAttribute(LItemNode, 'DisplayName', '');
    if LItem.DisplayName = '' then
      LItem.DisplayName := ExtractFileNameEx(LItem.Filename, False);

    LItem.FParams := TXMLHelper.GetStringAttribute(LItemNode, 'Params', '');
    LItem.FDirectory := TXMLHelper.GetStringAttribute(LItemNode, 'Directory', '');
  end;

  procedure GetFolderItem(AFolderItem: TPanelItem; AFolderNode: Variant);
  var
    LIconFileName, LCommand: String;
    i: Integer;
    LItemNode: Variant;
    LItem: TPanelItem;
  begin
    AFolderItem.ItemType := itFolder;
    LIconFileName := TXMLHelper.GetStringAttribute(AFolderNode, 'Icon', '');
    if LIconFileName <> '' then
      GetIcon(AFilepath + LIconFileName, AFolderItem.FIcon, 0, IconWidth);

    AFolderItem.DisplayName := TXMLHelper.GetStringAttribute(AFolderNode, 'DisplayName', '');

    i := 0;
    while i < AFolderNode.childNodes.length do
    begin
      LItemNode := AFolderNode.childNodes.item[i];

      if LItemNode.nodeName = 'Item' then
      begin
        LItem := TPanelItem.Create;
        AFolderItem.items.Add(LItem);
        LCommand := TXMLHelper.GetStringAttribute(LItemNode, 'Type', '');
        if LCommand = 'open' then
          GetOpenItem(LItem, LItemNode);
      end;
      inc(i);
    end;

  end;

var
  LXml, LRoot, LPanelNode, LItemNode: Variant;
  i, j: Integer;
  LCommand, LPlacement: String;
  LItem: TPanelItem;
begin
  Result := False;

  LXml := CreateOleObject('Microsoft.XMLDOM');
  try
    LXml.load(AFilename);

    if LXml.parseError.Reason <> '' then
    begin
      MessageBox(0, PWideChar(String(LXml.parseError.Reason)), 'XML Error', MB_ICONERROR);
      Exit;
    end;

    LRoot := LXml.documentElement;
    if LRoot.NodeName <> 'Panels' then
      Exit;

    i := 0;
    while i < LRoot.childNodes.length do
    begin
      LPanelNode := LRoot.childNodes.item[i];

      if LPanelNode.nodeName = 'Panel' then
      begin
        FPanelName := TXMLHelper.GetStringAttribute(LPanelNode, 'Name', '');
        LPlacement := TXMLHelper.GetStringAttribute(LPanelNode, 'Placement', '');
        if LPlacement = 'left' then
          FPanelPlacement := ppLeft
        else
        if LPlacement = 'right' then
          FPanelPlacement := ppRight
        else
        if LPlacement = 'top' then
          FPanelPlacement := ppTop
        else
        if LPlacement = 'bottom' then
          FPanelPlacement := ppBottom
        else
          FPanelPlacement := ppNone;
        FIconWidth := TXMLHelper.GetIntAttribute(LPanelNode, 'IconWidth', 16);
        FIconHeight := TXMLHelper.GetIntAttribute(LPanelNode, 'IconHeight', 16);
        FPanelBackgroundColor := TXMLHelper.GetColorAttribute(LPanelNode, 'BackgroundColor', clWhite);
        FPanelSelectionColor := TXMLHelper.GetColorAttribute(LPanelNode, 'SelectColor', clWhite);

        j := 0;
        while j < LPanelNode.childNodes.length do
        begin
          LItemNode := LPanelNode.childNodes.item[j];

          if LItemNode.nodeName = 'Item' then
          begin
            LItem := TPanelItem.Create;
            FItems.Add(LItem);
            LCommand := TXMLHelper.GetStringAttribute(LItemNode, 'Type', '');
            if LCommand = 'open' then
              GetOpenItem(LItem, LItemNode);
            if LCommand = 'folder' then
              GetFolderItem(LItem, LItemNode);
          end;

          inc(j);
        end;
      end;

      inc(i);
    end;
  finally
    LXml := null;
  end;

  Result := True;
end;

procedure TShellPanelBarExtension.Hide;
begin
  UnregisterAppBar;
  FForm.Hide;
end;

procedure TShellPanelBarExtension.Show;
var
  LBarData: TAppBarData;
begin
  FPanelWidth := IconWidth + EDGE_OFFSET * 2;

  FForm.Color := FPanelBackgroundColor;
  FForm.Font.Color := FPanelSelectionColor;

  if FPanelPlacement = ppNone then
  begin
    UnregisterAppBar;
    FForm.Show;
    Exit;
  end;

  if not FAppBarRegistered then
  begin
    ZeroMemory(@LBarData, SizeOf(LBarData));
    LBarData.cbSize := SizeOf(LBarData);
    LBarData.hWnd := FForm.Handle;
    LBarData.uCallbackMessage := WM_APPBAR_NOTIFY;
    FAppBarRegistered := SHAppBarMessage(ABM_NEW, LBarData) <> 0;
  end;

  UpdateAppBarPos;
  FForm.Show;
end;

procedure TShellPanelBarExtension.UnregisterAppBar;
var
  LBarData: TAppBarData;
begin
  if FAppBarRegistered and Assigned(FForm) and FForm.HandleAllocated then
  begin
    ZeroMemory(@LBarData, SizeOf(LBarData));
    LBarData.cbSize := SizeOf(LBarData);
    LBarData.hWnd := FForm.Handle;
    SHAppBarMessage(ABM_REMOVE, LBarData);
  end;
  FAppBarRegistered := False;
end;

procedure TShellPanelBarExtension.UpdateAppBarPos;
var
  LBarData: TAppBarData;
begin
  if not FAppBarRegistered then
    Exit;

  ZeroMemory(@LBarData, SizeOf(LBarData));
  LBarData.cbSize := SizeOf(LBarData);
  LBarData.hWnd := FForm.Handle;

  case FPanelPlacement of
    ppLeft:   LBarData.uEdge := ABE_LEFT;
    ppRight:  LBarData.uEdge := ABE_RIGHT;
    ppTop:    LBarData.uEdge := ABE_TOP;
    ppBottom: LBarData.uEdge := ABE_BOTTOM;
  else
    Exit;
  end;

  LBarData.rc := Screen.MonitorFromWindow(FForm.Handle).BoundsRect;

  // ����������� ��������� ����� � ����������� ���
  SHAppBarMessage(ABM_QUERYPOS, LBarData);

  case LBarData.uEdge of
    ABE_LEFT:   LBarData.rc.Right  := LBarData.rc.Left + FPanelWidth;
    ABE_RIGHT:  LBarData.rc.Left   := LBarData.rc.Right - FPanelWidth;
    ABE_TOP:    LBarData.rc.Bottom := LBarData.rc.Top + FPanelWidth;
    ABE_BOTTOM: LBarData.rc.Top    := LBarData.rc.Bottom - FPanelWidth;
  end;

  SHAppBarMessage(ABM_SETPOS, LBarData);

  FForm.SetBounds(
    LBarData.rc.Left,
    LBarData.rc.Top,
    LBarData.rc.Right - LBarData.rc.Left,
    LBarData.rc.Bottom - LBarData.rc.Top
  );

  SHAppBarMessage(ABM_WINDOWPOSCHANGED, LBarData);
end;

procedure TShellPanelBarExtension.GetIcon(const AFullFileName: String; var AIcon: TIcon; AIconIndex: Integer; AIconWidth: Integer);
var
  LLargeIcon, LSmallIcon: HICON;
  LResHandle: HICON;
  LSmallIconSize: Integer;
  LFindSmallIcon: Boolean;
begin
  LSmallIconSize := GetSystemMetrics(SM_CXSMICON);
  LFindSmallIcon := AIconWidth <= LSmallIconSize;

  AIcon.Handle := 0;
  LLargeIcon := 0;
  LSmallIcon := 0;
  LResHandle := 0;

  // ��������� ������ ���� ������ ���� ������ (������ AIconIndex, ���������� = 1)
  if ExtractIconEx(PChar(AFullFileName), AIconIndex, LLargeIcon, LSmallIcon, 1) > 0 then
  begin
    if LFindSmallIcon then
    begin
      if LSmallIcon <> 0 then
      begin
        LResHandle := LSmallIcon;
        LSmallIcon := 0; // ��������, ����� �� ���������� ����
      end
      else if LLargeIcon <> 0 then
      begin
        LResHandle := LLargeIcon;
        LLargeIcon := 0;
      end;
    end
    else
    begin
      if LLargeIcon <> 0 then
      begin
        LResHandle := LLargeIcon;
        LLargeIcon := 0;
      end
      else if LSmallIcon <> 0 then
      begin
        LResHandle := LSmallIcon;
        LSmallIcon := 0;
      end;
    end;

    // ���������� ���������� ���������������� ������ �� ����
    if LSmallIcon <> 0 then
      DestroyIcon(LSmallIcon);
    if LLargeIcon <> 0 then
      DestroyIcon(LLargeIcon);
  end;

  // ���� �� ������� ������� �� ������� � ������� ������� ������ � 0 ��������
  if LResHandle = 0 then
    LResHandle := ExtractIcon(HInstance, PChar(AFullFileName), 0);

  AIcon.Handle := LResHandle;
end;

function TShellPanelBarExtension.GetFileNameFromLink(AParentWnd: HWND; const ALinkFileName: string; out AFileName: string): Boolean;
var
  LShellLink: IShellLinkW;
  LPersistFile: IPersistFile;
  LFindData: TWin32FindDataW;
  LBuffer: array[0..MAX_PATH - 1] of Char;
begin
  Result := False;
  AFileName := '';

  // ���������� Succeeded ������ �������� = S_OK � ����������� IPersistFile �� Winapi.ActiveX
  if Succeeded(CoCreateInstance(CLSID_ShellLink, nil, CLSCTX_INPROC_SERVER, IShellLinkW, LShellLink)) then
  begin
    if Supports(LShellLink, IPersistFile, LPersistFile) then
    begin
      if Succeeded(LPersistFile.Load(PChar(ALinkFileName), STGM_READ)) then
      begin
        // SLR_NO_UI: �� ���������� ������ ������
        // SLR_NOUPDATE: �� �������� ��������� ��� .lnk ���� �� ����� (�������� ������ � �������� ������� � �������)
        // $00010000: ������� 1 �� �� ����� ����
        LShellLink.Resolve(AParentWnd, SLR_NO_UI or SLR_NOUPDATE or $00010000);

        // �������� GetPath ���� ���� Resolve ������ ������ � ��� �������� �������� ���� ���� �� "������" ������
        LBuffer[0] := #0;
        if Succeeded(LShellLink.GetPath(@LBuffer[0], Length(LBuffer), LFindData, SLGP_UNCPRIORITY)) then
        begin
          AFileName := LBuffer; // Delphi ��� ��������� ������������ null-terminated ������ � string
          Result := AFileName <> '';
        end;
      end;
    end;
  end;
end;

function TShellPanelBarExtension.ExtractFileNameEx(const AFileName: String; AShowExtension: Boolean): String;
var
  LPos: Integer;
begin
  LPos := LastDelimiter('\/', AFileName);
  Result := Copy(AFileName, LPos + 1, MaxInt);

  if (not AShowExtension) and (Result <> '') then
  begin
    LPos := LastDelimiter('.', Result);
    if LPos > 1 then
      Delete(Result, LPos, MaxInt);
  end;
end;

procedure TShellPanelBarExtension.FormWndProc(var Message: TMessage);
var
  LBarData: TAppBarData;
begin
  case Message.Msg of
    WM_APPBAR_NOTIFY:
      begin
        case Message.WParam of
          ABN_POSCHANGED:
            // ���������� ������ ����� Windows ��� ������ AppBar � ������������� ���� �������
            UpdateAppBarPos;

          ABN_FULLSCREENAPP:
            // ������� ��� ������� ������������� ���������� (����, �����)
            if Boolean(Message.LParam) then
              // ������ ������ �� ������ ����, ����� �� ����������� ����
              SetWindowPos(FForm.Handle, HWND_BOTTOM, 0, 0, 0, 0,
                SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE)
            else
              // ���������� ������ ������ ������� ����
              SetWindowPos(FForm.Handle, HWND_TOPMOST, 0, 0, 0, 0,
                SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);

          ABN_STATECHANGE:
            // ��������� ����� ����������� ������ ����� Windows
            UpdateAppBarPos;
        end;
      end;

    WM_ACTIVATE:
      begin
        FOldFormWndProc(Message);
        if FAppBarRegistered then
        begin
          ZeroMemory(@LBarData, SizeOf(LBarData));
          LBarData.cbSize := SizeOf(LBarData);
          LBarData.hWnd := FForm.Handle;
          SHAppBarMessage(ABM_ACTIVATE, LBarData);
        end;
        Exit;
      end;

    WM_WINDOWPOSCHANGED:
      begin
        FOldFormWndProc(Message);
        if FAppBarRegistered then
        begin
          ZeroMemory(@LBarData, SizeOf(LBarData));
          LBarData.cbSize := SizeOf(LBarData);
          LBarData.hWnd := FForm.Handle;
          SHAppBarMessage(ABM_WINDOWPOSCHANGED, LBarData);
        end;
        Exit;
      end;
    WM_DISPLAYCHANGE:
      begin
        FOldFormWndProc(Message);
        if FAppBarRegistered then
          UpdateAppBarPos;
        Exit;
      end;

  end;

  FOldFormWndProc(Message);
end;

end.
