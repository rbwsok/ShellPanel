object AboutForm: TAboutForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'About'
  ClientHeight = 95
  ClientWidth = 169
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object VersionLabel: TLabel
    Left = 8
    Top = 16
    Width = 57
    Height = 15
    Caption = 'Shell Panel'
  end
  object Label2: TLabel
    Left = 8
    Top = 37
    Width = 148
    Height = 15
    Caption = '(c) Konstantin Pevtsov '#39'2026'
  end
  object Button1: TButton
    Left = 48
    Top = 58
    Width = 75
    Height = 25
    Caption = 'Close'
    TabOrder = 0
    OnClick = Button1Click
  end
end
