{ *********************************************************************** }
{                                                                         }
{   AliyunOss 单元测试项目单元                                            }
{                                                                         }
{   设计：Lsuper 2026.05.01                                               }
{   备注：凭证读 Bin\UnitTest.ini；需 oss:ListBuckets                     }
{   审核：                                                                }
{                                                                         }
{   Copyright (c) 1998-2026 Super Studio                                  }
{                                                                         }
{ *********************************************************************** }

unit AliyunOssTests;

interface

uses
  System.SysUtils, TestFramework, Data.Cloud.AliyunOss, Data.Cloud.CloudAPI;

type
  TAliyunOssTest = class(TTestCase)
  private
    class var GRemoteTestObjectKey: string;
    class var GRemoteCNTestObjectKey: string;
  private
    FAccessKeyId: string;
    FAccessKeySecret: string;
    FBucketName: string;
    FConnectionInfo: TAliyunConnectionInfo;
    FEndpoint: string;
    FStorageService: TAliyunStorageService;
  private
    procedure CheckCloudFailure(const AFailed: Boolean;
      const AResponseInfo: TCloudResponseInfo);
    procedure ConnectStorage;

    procedure LoadConfig;

    procedure TestBucketListsSuccessfully(const ABucketName: string);
    procedure TestBucketObjectAbsent(const ABucketName, AObjectKey: string);
    procedure TestBucketObjectPresent(const ABucketName, AObjectKey: string);
  private
    procedure TearDownStorage;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestConnect;
    procedure TestListBuckets;
    procedure TestListFiles;

    procedure TestUploadFile;
    procedure TestDownloadFile;
    procedure TestDeleteFile;

    procedure TestUploadChineseFile;
    procedure TestDownloadChineseFile;
    procedure TestDeleteChineseFile;

    procedure TestDownloadFixedChineseFile;
    procedure TestDownloadFixedSpaceNameFile;
  end;

implementation

uses
  System.Classes, System.IniFiles, System.IOUtils, System.StrUtils, Data.Cloud.AmazonAPI;

const
  cUploadPayloadText    = 'Delphi Aliyun OSS unit test payload';
  cUploadCNPayloadText  = 'Delphi 阿里云 OSS 单元测试 - 中文内容验证';

{ TAliyunOssTest }

procedure TAliyunOssTest.CheckCloudFailure(const AFailed: Boolean;
  const AResponseInfo: TCloudResponseInfo);
begin
  if not AFailed then
    Exit;
  Fail(Format('OSS operation failed: %d - %s', [
    AResponseInfo.StatusCode, AResponseInfo.StatusMessage]));
end;

procedure TAliyunOssTest.ConnectStorage;
begin
  TearDownStorage;

  FConnectionInfo := TAliyunConnectionInfo.Create(nil);
  FConnectionInfo.AccountName := FAccessKeyId;
  FConnectionInfo.AccountKey := FAccessKeySecret;
  FConnectionInfo.EndpointUrl := FEndpoint;

  FStorageService := TAliyunStorageService.Create(FConnectionInfo);
end;

procedure TAliyunOssTest.LoadConfig;
var
  F: string;
begin
  F := GetModuleName(HInstance);
  F := ChangeFileExt(F, '.ini');

  Check(FileExists(F), 'Missing UnitTest.ini: ' + F);

  with TIniFile.Create(F) do
  try
    FAccessKeyId := ReadString('default', 'accessKeyId', '');
    FAccessKeySecret := ReadString('default', 'accessKeySecret', '');
    FBucketName := ReadString('default', 'bucketName', '');
    FEndpoint := ReadString('default', 'endpoint', '');
  finally
    Free;
  end;

  Check(FAccessKeyId <> '', 'accessKeyId missing in UnitTest.ini');
  Check(FAccessKeySecret <> '', 'accessKeySecret missing in UnitTest.ini');
  Check(FBucketName <> '', 'bucketName missing in UnitTest.ini');
  Check(FEndpoint <> '', 'endpoint missing in UnitTest.ini');
end;

procedure TAliyunOssTest.SetUp;
begin
  inherited;

  LoadConfig;
end;

procedure TAliyunOssTest.TearDown;
begin
  TearDownStorage;

  inherited;
end;

procedure TAliyunOssTest.TearDownStorage;
begin
  FreeAndNil(FStorageService);
  FreeAndNil(FConnectionInfo);
end;

procedure TAliyunOssTest.TestBucketListsSuccessfully(const ABucketName: string);
var
  LBucketInfo: TAmazonBucketResult;
  LOptionalParams: TStringList;
  LResponseInfo: TCloudResponseInfo;
begin
  LOptionalParams := TStringList.Create;
  try
    LOptionalParams.Values['delimiter'] := '/';
    LResponseInfo := TCloudResponseInfo.Create;
    try
      LBucketInfo := FStorageService.GetBucket(ABucketName, LOptionalParams, LResponseInfo);
      try
        CheckCloudFailure(not Assigned(LBucketInfo), LResponseInfo);
      finally
        LBucketInfo.Free;
      end;
    finally
      LResponseInfo.Free;
    end;
  finally
    LOptionalParams.Free;
  end;
end;

procedure TAliyunOssTest.TestBucketObjectAbsent(const ABucketName, AObjectKey: string);
var
  LBucketInfo: TAmazonBucketResult;
  LObjectInfo: TAmazonObjectResult;
  LResponseInfo: TCloudResponseInfo;
begin
  LResponseInfo := TCloudResponseInfo.Create;
  try
    LBucketInfo := FStorageService.GetBucket(ABucketName, nil, LResponseInfo);
    try
      CheckCloudFailure(not Assigned(LBucketInfo), LResponseInfo);
      for LObjectInfo in LBucketInfo.Objects do
        Check(not SameStr(LObjectInfo.Name, AObjectKey),
          'Object still present after delete: ' + AObjectKey);
    finally
      LBucketInfo.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;

procedure TAliyunOssTest.TestBucketObjectPresent(const ABucketName, AObjectKey: string);
var
  LBucketInfo: TAmazonBucketResult;
  LObjectInfo: TAmazonObjectResult;
  LFound: Boolean;
  LResponseInfo: TCloudResponseInfo;
begin
  LFound := False;
  LResponseInfo := TCloudResponseInfo.Create;
  try
    LBucketInfo := FStorageService.GetBucket(ABucketName, nil, LResponseInfo);
    try
      CheckCloudFailure(not Assigned(LBucketInfo), LResponseInfo);
      for LObjectInfo in LBucketInfo.Objects do
        if SameStr(LObjectInfo.Name, AObjectKey) then
      begin
        LFound := True;
        Break;
      end;
      Check(LFound, 'Uploaded object not listed: ' + AObjectKey);
    finally
      LBucketInfo.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;

procedure TAliyunOssTest.TestConnect;
var
  LBucketInfo: TAmazonBucketResult;
  LResponseInfo: TCloudResponseInfo;
begin
  ConnectStorage;
  LResponseInfo := TCloudResponseInfo.Create;
  try
    // Bucket-scoped probe (oss:ListObjects). Account-wide ListBuckets is validated in Step02.
    LBucketInfo := FStorageService.GetBucket(FBucketName, nil, LResponseInfo);
    try
      CheckCloudFailure(not Assigned(LBucketInfo), LResponseInfo);
    finally
      LBucketInfo.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;

procedure TAliyunOssTest.TestDeleteFile;
var
  LResponseInfo: TCloudResponseInfo;
begin
  Check(GRemoteTestObjectKey <> '',
    'Remote test key empty; TestUploadFile must run first in the suite.');

  ConnectStorage;

  LResponseInfo := TCloudResponseInfo.Create;
  try
    CheckCloudFailure(
      not FStorageService.DeleteObject(FBucketName, GRemoteTestObjectKey, LResponseInfo),
      LResponseInfo);
  finally
    LResponseInfo.Free;
  end;

  TestBucketObjectAbsent(FBucketName, GRemoteTestObjectKey);

  GRemoteTestObjectKey := '';
end;

procedure TAliyunOssTest.TestDeleteChineseFile;
var
  LResponseInfo: TCloudResponseInfo;
begin
  Check(GRemoteCNTestObjectKey <> '',
    'Remote CN test key empty; TestUploadChineseFile must run first in the suite.');

  ConnectStorage;

  LResponseInfo := TCloudResponseInfo.Create;
  try
    CheckCloudFailure(
      not FStorageService.DeleteObject(FBucketName, GRemoteCNTestObjectKey, LResponseInfo),
      LResponseInfo);
  finally
    LResponseInfo.Free;
  end;

  TestBucketObjectAbsent(FBucketName, GRemoteCNTestObjectKey);

  GRemoteCNTestObjectKey := '';
end;

procedure TAliyunOssTest.TestDownloadFile;
var
  LDownloadPath: string;
  LExpectedBytes: TBytes;
  LDownloadedBytes: TBytes;
  LResponseInfo: TCloudResponseInfo;
  LStream: TFileStream;
begin
  Check(GRemoteTestObjectKey <> '',
    'Remote test key empty; TestUploadFile must run first in the suite.');

  ConnectStorage;

  LExpectedBytes := TEncoding.UTF8.GetBytes(cUploadPayloadText);

  LDownloadPath := TPath.Combine(TPath.GetTempPath,
    'AliyunOssTests-download-' + StringReplace(GRemoteTestObjectKey, '/', '_', [rfReplaceAll]));
  try
    LStream := TFileStream.Create(LDownloadPath, fmCreate or fmOpenWrite);
    try
      LResponseInfo := TCloudResponseInfo.Create;
      try
        CheckCloudFailure(
          not FStorageService.GetObject(FBucketName, GRemoteTestObjectKey, LStream, LResponseInfo),
          LResponseInfo);
      finally
        LResponseInfo.Free;
      end;
    finally
      LStream.Free;
    end;

    LDownloadedBytes := TFile.ReadAllBytes(LDownloadPath);

    Check((Length(LDownloadedBytes) = Length(LExpectedBytes)) and
      CompareMem(Pointer(LDownloadedBytes), Pointer(LExpectedBytes), Length(LExpectedBytes)),
      'Downloaded file content mismatch');
  finally
    if TFile.Exists(LDownloadPath) then
      TFile.Delete(LDownloadPath);
  end;
end;

procedure TAliyunOssTest.TestDownloadChineseFile;
var
  LDownloadPath: string;
  LExpectedBytes: TBytes;
  LDownloadedBytes: TBytes;
  LResponseInfo: TCloudResponseInfo;
  LStream: TFileStream;
begin
  Check(GRemoteCNTestObjectKey <> '',
    'Remote CN test key empty; TestUploadChineseFile must run first in the suite.');

  ConnectStorage;

  LExpectedBytes := TEncoding.UTF8.GetBytes(cUploadCNPayloadText);

  // Use a pure ASCII temp path to avoid OS-level filename issues
  LDownloadPath := TPath.Combine(TPath.GetTempPath, 'AliyunOssTests-cn-download.tmp');
  try
    LStream := TFileStream.Create(LDownloadPath, fmCreate or fmOpenWrite);
    try
      LResponseInfo := TCloudResponseInfo.Create;
      try
        CheckCloudFailure(
          not FStorageService.GetObject(FBucketName, GRemoteCNTestObjectKey, LStream, LResponseInfo),
          LResponseInfo);
      finally
        LResponseInfo.Free;
      end;
    finally
      LStream.Free;
    end;

    LDownloadedBytes := TFile.ReadAllBytes(LDownloadPath);

    Check((Length(LDownloadedBytes) = Length(LExpectedBytes)) and
      CompareMem(Pointer(LDownloadedBytes), Pointer(LExpectedBytes), Length(LExpectedBytes)),
      'Downloaded CN file content mismatch');
  finally
    if TFile.Exists(LDownloadPath) then
      TFile.Delete(LDownloadPath);
  end;
end;

procedure TAliyunOssTest.TestDownloadFixedChineseFile;
var
  LDownloadPath: string;
  LDownloadedBytes: TBytes;
  LResponseInfo: TCloudResponseInfo;
  LStream: TFileStream;
const
  cFixedCNObjectKey = '中文测试.txt';
begin
  ConnectStorage;

  LDownloadPath := TPath.Combine(TPath.GetTempPath, 'AliyunOssTests-fixed-cn-download.tmp');
  try
    LStream := TFileStream.Create(LDownloadPath, fmCreate or fmOpenWrite);
    try
      LResponseInfo := TCloudResponseInfo.Create;
      try
        CheckCloudFailure(
          not FStorageService.GetObject(FBucketName, cFixedCNObjectKey, LStream, LResponseInfo),
          LResponseInfo);
      finally
        LResponseInfo.Free;
      end;
    finally
      LStream.Free;
    end;

    LDownloadedBytes := TFile.ReadAllBytes(LDownloadPath);
    Check(Length(LDownloadedBytes) > 0, 'Downloaded fixed CN file is empty');
  finally
    if TFile.Exists(LDownloadPath) then
      TFile.Delete(LDownloadPath);
  end;
end;

procedure TAliyunOssTest.TestDownloadFixedSpaceNameFile;
var
  LDownloadPath: string;
  LDownloadedBytes: TBytes;
  LResponseInfo: TCloudResponseInfo;
  LStream: TFileStream;
const
  cFixedSpaceObjectKey = 'AB 空格测试.txt';
begin
  ConnectStorage;

  LDownloadPath := TPath.Combine(TPath.GetTempPath, 'AliyunOssTests-fixed-space-download.tmp');
  try
    LStream := TFileStream.Create(LDownloadPath, fmCreate or fmOpenWrite);
    try
      LResponseInfo := TCloudResponseInfo.Create;
      try
        CheckCloudFailure(
          not FStorageService.GetObject(FBucketName, cFixedSpaceObjectKey, LStream, LResponseInfo),
          LResponseInfo);
      finally
        LResponseInfo.Free;
      end;
    finally
      LStream.Free;
    end;

    LDownloadedBytes := TFile.ReadAllBytes(LDownloadPath);
    Check(Length(LDownloadedBytes) > 0, 'Downloaded fixed space-name file is empty');
  finally
    if TFile.Exists(LDownloadPath) then
      TFile.Delete(LDownloadPath);
  end;
end;

procedure TAliyunOssTest.TestListBuckets;
var
  LBucketList: TStrings;
  LFound: Boolean;
  LResponseInfo: TCloudResponseInfo;
  I: Integer;
begin
  ConnectStorage;

  LFound := False;
  LResponseInfo := TCloudResponseInfo.Create;
  try
    LBucketList := FStorageService.ListBuckets(LResponseInfo);
    try
      CheckCloudFailure(not Assigned(LBucketList), LResponseInfo);
      for I := 0 to Pred(LBucketList.Count) do
        if SameText(LBucketList.Names[I], FBucketName) then
      begin
        LFound := True;
        Break;
      end;
      Check(LFound, Format('Bucket "%s" not found (expected from %s)', [FBucketName, FBucketName]));
    finally
      LBucketList.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;

procedure TAliyunOssTest.TestListFiles;
begin
  ConnectStorage;

  TestBucketListsSuccessfully(FBucketName);
end;

procedure TAliyunOssTest.TestUploadFile;
var
  LExpectedBytes: TBytes;
  LGuid: string;
  LLocalPath: string;
begin
  ConnectStorage;

  LGuid := StringReplace(TGUID.NewGuid.ToString, '-', '', [rfReplaceAll]);
  LGuid := StringReplace(LGuid, '{', '', [rfReplaceAll]);
  LGuid := StringReplace(LGuid, '}', '', [rfReplaceAll]);
  LGuid := LowerCase(LGuid);

  GRemoteTestObjectKey := Format('UnitTest/%s.txt', [LGuid]);

  LExpectedBytes := TEncoding.UTF8.GetBytes(cUploadPayloadText);

  LLocalPath := TPath.Combine(TPath.GetTempPath, 'AliyunOssTests-upload-' + LGuid + '.txt');
  try
    TFile.WriteAllBytes(LLocalPath, LExpectedBytes);
    FStorageService.UploadFile(FBucketName, LLocalPath, GRemoteTestObjectKey);
    TestBucketObjectPresent(FBucketName, GRemoteTestObjectKey);
  finally
    if TFile.Exists(LLocalPath) then
      TFile.Delete(LLocalPath);
  end;
end;

procedure TAliyunOssTest.TestUploadChineseFile;
var
  LExpectedBytes: TBytes;
  LGuid: string;
  LLocalPath: string;
begin
  ConnectStorage;

  LGuid := StringReplace(TGUID.NewGuid.ToString, '-', '', [rfReplaceAll]);
  LGuid := StringReplace(LGuid, '{', '', [rfReplaceAll]);
  LGuid := StringReplace(LGuid, '}', '', [rfReplaceAll]);
  LGuid := LowerCase(LGuid);

  // Remote object key uses Chinese characters; local temp file remains ASCII-safe
  GRemoteCNTestObjectKey := Format('UnitTest/中文文件名-%s.txt', [LGuid]);

  LExpectedBytes := TEncoding.UTF8.GetBytes(cUploadCNPayloadText);

  LLocalPath := TPath.Combine(TPath.GetTempPath, 'AliyunOssTests-cn-upload-' + LGuid + '.txt');
  try
    TFile.WriteAllBytes(LLocalPath, LExpectedBytes);
    FStorageService.UploadFile(FBucketName, LLocalPath, GRemoteCNTestObjectKey);
    TestBucketObjectPresent(FBucketName, GRemoteCNTestObjectKey);
  finally
    if TFile.Exists(LLocalPath) then
      TFile.Delete(LLocalPath);
  end;
end;

////////////////////////////////////////////////////////////////////////////////
//设计：Lsuper 2018.12.25
//功能：Register any test cases with the test runner
//参数：
////////////////////////////////////////////////////////////////////////////////
initialization
  RegisterTest(TAliyunOssTest.Suite);

end.
