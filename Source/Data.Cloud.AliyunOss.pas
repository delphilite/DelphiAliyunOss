{ *********************************************************************** }
{                                                                         }
{   Delphi AliyunOss 库，基于 Data.Cloud.AmazonAPI                        }
{                                                                         }
{   设计：Lsuper 2026.05.01                                               }
{   备注：                                                                }
{   审核：                                                                }
{   注意：参考 https://github.com/lmbelo/MinIO4Delphi 的实现              }
{                                                                         }
{   Copyright (c) 1998-2026 Super Studio                                  }
{                                                                         }
{ *********************************************************************** }

unit Data.Cloud.AliyunOss;

interface

uses
  System.SysUtils, System.Classes, Data.Cloud.CloudAPI, Data.Cloud.AmazonAPI;

type
  EAliyunOss = class(Exception);

  EAliyunOssInvalidFile = class(EAliyunOss);
  EAliyunOssMultipartUpload = class(EAliyunOss);
  EAliyunOssRegularUpload = class(EAliyunOss);

  TAliyunConnectionInfo = class(TAmazonConnectionInfo)
  private
    procedure SetEndpointUrl(const AEndpoint: string);
  public
    constructor Create(AOwner: TComponent); override;

    property  EndpointUrl: string write SetEndpointUrl;
  end;

  TAliyunStorageService = class(TAmazonStorageService)
  private
    const DefFileDataChunkSize = 10 * 1024 * 1024; { 10 MB }
  private
    function  FormatResponseInfo(const AResponseInfo: TCloudResponseInfo): string;
    procedure ValidateFile(const AFileName: string); inline;
  protected
    function  BuildStringToSignResources(QueryPrefix: string;
      QueryParameters: TStringList): string; override;
    function  PrepareRequest(const HTTPVerb: string; Headers, QueryParameters: TStringList;
      const QueryPrefix: string; var URL: string; var Content: TStream): TCloudHTTP; overload; override;
  public
    procedure UploadSmallFile(const ABucketName, AFileName: string; ARemoteFileName: string = '');
    procedure UploadLargeFile(const ABucketName, AFileName: string; ARemoteFileName: string = '';
      ADataChunkSize: integer = 0);
    procedure UploadFile(const ABucketName, AFileName: string; ARemoteFileName: string = '');
  end;

implementation

uses
  System.Generics.Collections, System.StrUtils, IdURI, IndyPeerImpl;

{ TAliyunConnectionInfo }

constructor TAliyunConnectionInfo.Create(AOwner: TComponent);
begin
  inherited;
  Self.UseDefaultEndpoints := False;
end;

procedure TAliyunConnectionInfo.SetEndpointUrl(const AEndpoint: string);
begin
  with TIdURI.Create(AEndpoint) do
  try
    if Protocol <> '' then
    begin
      Self.Protocol := Protocol;
      Self.StorageEndPoint := Host;
    end
    else begin
      Self.Protocol := 'https';
      Self.StorageEndPoint := AEndpoint;
    end;
  finally
    Free;
  end;
end;

{ TAliyunStorageService }

////////////////////////////////////////////////////////////////////////////////
//设讯??Lsuper 2026.05.05
//功能：生成 OSS 签名资源路径，使中文、空格对象键与实际请求 URL 的编码形式一致
//参数：QueryPrefix 为资源路径前缀；QueryParameters 为查询参数
////////////////////////////////////////////////////////////////////////////////
function TAliyunStorageService.BuildStringToSignResources(QueryPrefix: string;
  QueryParameters: TStringList): string;
var
  LQueryPrefix: string;
begin
  LQueryPrefix := QueryPrefix;
  if (LQueryPrefix <> '') and (Pos('%', LQueryPrefix) = 0) then
    LQueryPrefix := TIdURI.PathEncode(LQueryPrefix);

  Result := BuildQueryParameterString(LQueryPrefix, QueryParameters, True, False);
end;

function TAliyunStorageService.FormatResponseInfo(const AResponseInfo: TCloudResponseInfo): string;
begin
  Result := IntToStr(AResponseInfo.StatusCode) + ' - ' + AResponseInfo.StatusMessage;
end;

////////////////////////////////////////////////////////////////////////////////
//设计：Lsuper 2026.05.05
//功能：保留 Amazon 层生成的 OSS 虚拟主机 URL，仅合并查询参数，避免错误 path-style 与对象键损坏
//参数：HTTPVerb、Headers、QueryParameters、QueryPrefix、URL、Content 同基类 PrepareRequest
////////////////////////////////////////////////////////////////////////////////
function TAliyunStorageService.PrepareRequest(const HTTPVerb: string; Headers,
  QueryParameters: TStringList; const QueryPrefix: string; var URL: string;
  var Content: TStream): TCloudHTTP;
var
  LHost: string;
  LPath: string;
  LURI: TIdURI;
begin
  LURI := TIdURI.Create(URL);
  try
    LPath := LURI.Path + LURI.Document;
    if (LPath <> '') and (Pos('%', LPath) = 0) then
    begin
      LURI.Path := TIdURI.PathEncode(LURI.Path);
      LURI.Document := TIdURI.PathEncode(LURI.Document);
      URL := LURI.GetFullURI;
    end;
    LHost := LURI.Host;
  finally
    LURI.Free;
  end;

  // Amazon layer already builds virtual-hosted bucket URLs via TAmazonConnectionInfo.StorageURL.
  // Rebuilding URL from QueryPrefix breaks object keys (slashes removed) and forces path-style access,
  // which OSS rejects (SecondLevelDomainForbidden).
  // Several Issue* helpers merge QueryParameters into URL before calling PrepareRequest and still pass
  // the same TStringList here; merging twice corrupts the query string (OSS SignatureDoesNotMatch).
  if Assigned(QueryParameters) and (QueryParameters.Count > 0) and (Pos('?', URL) = 0) then
    URL := BuildQueryParameterString(URL, QueryParameters, False, True);
  if ContainsText(URL, '?') and (not EndsText('?', URL) and not ContainsText(URL, '=')) then
    URL := URL + '=';
  if LHost <> '' then
    Headers.Values['host'] := LowerCase(LHost);
  Result := inherited;
end;

procedure TAliyunStorageService.UploadFile(const ABucketName, AFileName: string;
  ARemoteFileName: string);
var
  LSize: Int64;
begin
  ValidateFile(AFileName);
  with TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite) do
  try
    LSize := Size;
  finally
    Free;
  end;
  if (LSize > DefFileDataChunkSize) then
    UploadLargeFile(ABucketName, AFileName, ARemoteFileName)
  else UploadSmallFile(ABucketName, AFileName, ARemoteFileName);
end;

procedure TAliyunStorageService.UploadLargeFile(const ABucketName, AFileName: string;
  ARemoteFileName: string; ADataChunkSize: integer);

  procedure RaiseMultipartUploadException(const AResponseInfo: TCloudResponseInfo);
  var
    S: string;
  begin
    S := FormatResponseInfo(AResponseInfo);
    raise EAliyunOssMultipartUpload.CreateFmt('An error occurred in the upload. %s', [S]);
  end;
var
  LBinaryReader: TBinaryReader;
  LChunk: TArray<byte>;
  LCompleted: Boolean;
  LPart: TAmazonMultipartPart;
  LParts: TList<TAmazonMultipartPart>;
  LResponseInfo: TCloudResponseInfo;
  LRet: Boolean;
  LUploadId: string;
begin
  ValidateFile(AFileName);

  if ARemoteFileName = '' then
    ARemoteFileName := ExtractFileName(AFileName);

  if (ADataChunkSize = 0) then
    ADataChunkSize := DefFileDataChunkSize;
  if ADataChunkSize < 0 then
    raise EAliyunOssInvalidFile.CreateFmt('Invalid data chunk size %d.', [ADataChunkSize]);

  LCompleted := False;
  LParts := TList<TAmazonMultipartPart>.Create;
  try
    LResponseInfo := TCloudResponseInfo.Create;
    try
      LUploadId := InitiateMultipartUpload(ABucketName, ARemoteFileName, nil, nil, amzbaPrivate, LResponseInfo);
      if LUploadId = '' then
        RaiseMultipartUploadException(LResponseInfo);
      try
        LBinaryReader := TBinaryReader.Create(AFileName);
        try
          LChunk := LBinaryReader.ReadBytes(ADataChunkSize);
          while Length(LChunk) > 0 do
          begin
            LRet := UploadPart(ABucketName, ARemoteFileName, LUploadId, Succ(LParts.Count),
              LChunk, LPart, '', LResponseInfo);
            if not LRet then
              RaiseMultipartUploadException(LResponseInfo);
            LParts.Add(LPart);
            LChunk := LBinaryReader.ReadBytes(ADataChunkSize);
          end;
        finally
          LBinaryReader.Free;
        end;

        LRet := CompleteMultipartUpload(ABucketName, ARemoteFileName, LUploadId, LParts, LResponseInfo);
        if not LRet then
          RaiseMultipartUploadException(LResponseInfo);
        LCompleted := True;
      except
        if not LCompleted then
          AbortMultipartUpload(ABucketName, ARemoteFileName, LUploadId, LResponseInfo);
        raise;
      end;
    finally
      LResponseInfo.Free;
    end;
  finally
    LParts.Free;
  end;
end;

procedure TAliyunStorageService.UploadSmallFile(const ABucketName, AFileName: string;
  ARemoteFileName: string);
var
  LData: TBytes;
  LFileSize: Int64;
  LResponseInfo: TCloudResponseInfo;
begin
  ValidateFile(AFileName);

  if ARemoteFileName = '' then
    ARemoteFileName := ExtractFileName(AFileName);

  with TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite) do
  try
    LFileSize := Size;
    SetLength(LData, LFileSize);
    if LFileSize > 0 then
      ReadBuffer(Pointer(LData)^, LFileSize);
  finally
    Free;
  end;

  LResponseInfo := TCloudResponseInfo.Create;
  try
    if not Self.UploadObject(ABucketName, ARemoteFileName, LData, False, nil, nil,
      amzbaPrivate, LResponseInfo) then
      raise EAliyunOssRegularUpload.CreateFmt('An error occurred in the upload. %s', [
        FormatResponseInfo(LResponseInfo)]);
  finally
    LResponseInfo.Free;
  end;
end;

procedure TAliyunStorageService.ValidateFile(const AFileName: string);
begin
  if not FileExists(AFileName) then
    raise EAliyunOssInvalidFile.CreateFmt('Invalid file %s.', [AFileName]);
end;

end.

