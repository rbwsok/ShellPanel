unit XMLHelper;

interface

uses System.Variants, System.SysUtils;

type
  TXMLHelper = class
  public
    class function GetStringNodeValue(ANode: Variant): String;
    class function GetIntNodeValue(ANode: Variant): Int64;
    class function GetFloatNodeValue(ANode: Variant): Double;

    class function GetStringAttribute(ANode: Variant; const AAttributeName: String; const ADefaultValue: String = ''): String;
    class function GetIntAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Int64 = 0): Int64;
    class function GetFloatAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Double = 0): Double;
    class function GetRawByteStringAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: RawByteString): RawByteString;
    class function GetBoolAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Boolean): Boolean;
    class function GetColorAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Cardinal): Cardinal; // TColor
  end;

implementation

uses FloatHelper;

class function TXMLHelper.GetStringNodeValue(ANode: Variant): String;
var
  LValue: Variant;
begin
  Result := '';
  if ANode.childNodes.Length > 0 then
  begin
    LValue := ANode.childNodes[0].nodeValue;
    if VarIsNull(LValue) = False then
      Result := LValue;
  end;
end;

class function TXMLHelper.GetIntNodeValue(ANode: Variant): Int64;
var
  LValue: Variant;
begin
  Result := 0;
  if ANode.childNodes.Length > 0 then
  begin
    LValue := ANode.childNodes[0].nodeValue;
    if VarIsNull(LValue) = False then
      Result := LValue;
  end;
end;

class function TXMLHelper.GetStringAttribute(ANode: Variant; const AAttributeName, ADefaultValue: String): String;
var
  LValue: Variant;
begin
  Result := ADefaultValue;
  LValue := ANode.getAttribute(AAttributeName);

  if not VarIsNull(LValue) then
    Result := LValue;
end;


class function TXMLHelper.GetFloatAttribute(ANode: Variant;
  const AAttributeName: String; ADefaultValue: Double): Double;
var
  LValue: Variant;
  LStr: String;
begin
  Result := ADefaultValue;
  LValue := ANode.getAttribute(AAttributeName);

  if not VarIsNull(LValue) then
  begin
    LStr := LValue;

    TFloatHelper.TryStrToFloatAny(LStr, Result);
  end;
end;

class function TXMLHelper.GetFloatNodeValue(ANode: Variant): Double;
var
  LValue: Variant;
begin
  Result := 0;
  if ANode.childNodes.Length > 0 then
  begin
    LValue := ANode.childNodes[0].nodeValue;
    if VarIsNull(LValue) = False then
      Result := LValue;
  end;
end;

class function TXMLHelper.GetIntAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Int64): Int64;
var
  LValue: Variant;
  LIntString: String;
begin
  Result := ADefaultValue;
  LValue := ANode.getAttribute(AAttributeName);

  if not (VarIsNull(LValue) or VarIsEmpty(LValue)) then
  begin
    LIntString := Trim(VarToStr(LValue));
    if (LIntString <> '') and (LIntString[1] = '#') then
      LIntString[1] := '$';
    Result := StrToInt64Def(LIntString, ADefaultValue);
  end;
end;

class function TXMLHelper.GetRawByteStringAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: RawByteString): RawByteString;
var
  LValue: Variant;
begin
  Result := ADefaultValue;
  LValue := ANode.getAttribute(AAttributeName);

  if not VarIsNull(LValue)then
    Result := RawByteString(VarToStr(LValue));
end;

class function TXMLHelper.GetBoolAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Boolean): Boolean;
var
  LValue: Variant;
  LBoolString: String;
begin
  Result := ADefaultValue;
  LValue := ANode.getAttribute(AAttributeName);
  if VarIsNull(LValue) or VarIsEmpty(LValue) then
    Exit;

  case (VarType(LValue) and VarTypeMask) of
    varBoolean:
      Result := LValue;
    varOleStr, varString, varUString:
      begin
        LBoolString := Trim(LowerCase(VarToStr(LValue)));
        if (LBoolString = 'false') or (LBoolString = '0') or (LBoolString = 'no') then
          Result := False
        else
        if (LBoolString = 'true') or (LBoolString = '1') or (LBoolString = 'yes') then
          Result := True;
      end;
    varSmallint, varInteger, varByte, varShortInt, varWord, varLongWord, varInt64, varUInt64:
      Result := LValue <> 0;
  end;
end;

class function TXMLHelper.GetColorAttribute(ANode: Variant; const AAttributeName: String; ADefaultValue: Cardinal): Cardinal;

  function ParseColor(const AColorString: String): Cardinal;
  var
    LColorString: String;
  begin
    LColorString := Trim(AColorString);
    if LColorString.StartsWith('#') then
      Delete(LColorString, 1, 1);

    if Length(LColorString) = 6 then
      LColorString := LColorString + 'FF';

    Result := StrToInt64Def('$' + LColorString, 0);

    // RRGGBBAA -> AABBGGRR
    Result := ((Result and $000000FF) shl 24) or
              ((Result and $0000FF00) shl 8) or
              ((Result and $00FF0000) shr 8) or
              ((Result and $FF000000) shr 24);
  end;

var
  LValue: Variant;
  LColorString: String;
begin
  Result := ADefaultValue;
  LValue := ANode.getAttribute(AAttributeName);
  if not VarIsNull(LValue) then
  begin
    LColorString := VarToStr(LValue);
    if LColorString <> '' then
      Result := ParseColor(LColorString);
  end;
end;



end.
