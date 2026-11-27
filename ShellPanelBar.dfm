object ShellPanelForm: TShellPanelForm
  Left = 0
  Top = 0
  Caption = 'ShellPanelBarForm'
  ClientHeight = 155
  ClientWidth = 168
  Color = clBtnFace
  DoubleBuffered = True
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  PopupMenu = PopupMenu
  Scaled = False
  ShowHint = True
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnMouseLeave = FormMouseLeave
  OnMouseMove = FormMouseMove
  OnMouseUp = FormMouseUp
  OnPaint = FormPaint
  TextHeight = 13
  object PopupMenu: TPopupMenu
    OnPopup = PopupMenuPopup
    Left = 24
    Top = 48
    object RestartMenuItem: TMenuItem
      Caption = 'Restart'
      OnClick = RestartMenuItemClick
    end
    object N1: TMenuItem
      Caption = '-'
    end
    object About1: TMenuItem
      Caption = 'About'
      OnClick = About1Click
    end
    object N2: TMenuItem
      Caption = '-'
    end
    object ExitMenuItem: TMenuItem
      Caption = 'Exit'
      OnClick = ExitMenuItemClick
    end
  end
end
