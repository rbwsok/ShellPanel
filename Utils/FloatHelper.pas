unit FloatHelper;

interface

uses System.SysUtils;

type
  TFloatHelper = class
  public
    class function TryStrToFloatAny(const AInValue: String; var AOutValue: Double): Boolean;
    class function StrToFloatDefAny(const AInValue: String; ADefaultValue: Double): Double;
  end;

implementation

class function TFloatHelper.TryStrToFloatAny(const AInValue: String; var AOutValue: Double): Boolean;
var
  LTempStr: string;
  i: Integer;
begin
  LTempStr := Trim(AInValue);

  for i := 1 to Length(LTempStr) do
  begin
    if (LTempStr[i] = '.') or (LTempStr[i] = ',') then
      LTempStr[i] := FormatSettings.DecimalSeparator;
  end;

  Result := TryStrToFloat(LTempStr, AOutValue);
end;

class function TFloatHelper.StrToFloatDefAny(const AInValue: string; ADefaultValue: Double): Double;
begin
  if TryStrToFloatAny(AInValue, Result) then
    exit;

  Result := ADefaultValue;
end;

end.
