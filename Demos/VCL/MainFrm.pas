unit MainFrm;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ComCtrls, Vcl.StdCtrls, Vcl.ExtCtrls, Data.Cloud.CloudAPI,
  Data.Cloud.AliyunOss, Data.Cloud.AmazonAPI;

type
  TMainForm = class(TForm)
    btnClear: TButton;
    btnConnect: TButton;
    btnCreateBucket: TButton;
    btnDelete: TButton;
    btnDeleteBucket: TButton;
    btnDownload: TButton;
    btnListBuckets: TButton;
    btnListFiles: TButton;
    btnUpload: TButton;
    editAccessKey: TEdit;
    editEndpoint: TEdit;
    editSecretKey: TEdit;
    edMax: TEdit;
    edPrefix: TEdit;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    lbBuckets: TListBox;
    lbMax: TLabel;
    lbPrefix: TLabel;
    lvBucketFiles: TListView;
    pnlConnInfo: TPanel;
    pnlStorageService: TPanel;
    StatusBar1: TStatusBar;
    procedure FormDestroy(Sender: TObject);
    procedure btnClearClick(Sender: TObject);
    procedure btnConnectClick(Sender: TObject);
    procedure btnCreateBucketClick(Sender: TObject);
    procedure btnDeleteBucketClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnDownloadClick(Sender: TObject);
    procedure btnListBucketsClick(Sender: TObject);
    procedure btnListFilesClick(Sender: TObject);
    procedure btnUploadClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure lbBucketsClick(Sender: TObject);
  private
    FConnectionInfo: TAliyunConnectionInfo;
    FStorageService: TAliyunStorageService;
  private
    function  GetConfigFile: string;
    procedure LoadConfig;
    procedure SaveConfig;

    procedure CheckConnected();
    procedure CheckOperation(const ARet: Boolean; const AResponseInfo: TCloudResponseInfo);

    function  GetSelectedBucket(): string;
    function  GetSelectedFile(): string;

    procedure ListBuckets();

    procedure ClearBucket(const ABucketName: string);
    procedure CreateBucket(const ABucketName: string);
    procedure DeleteBucket(const ABucketName: string);

    procedure DeleteFile(const ABucketName, ARemoteFileName: string);
    procedure DownloadFile(const ABucketName, ALocalFileName, ARemoteFileName: string);
    procedure ListFiles(const ABucketName: string);
    procedure UploadFile(const ABucketName, ALocalFileName, ARemoteFileName: string);
  end;

  EAliyunOssFailedToConnect = class(EAliyunOss);
  EAliyunOssNoBucketFileSelected = class(EAliyunOss);
  EAliyunOssNoBucketSelected = class(EAliyunOss);
  EAliyunOssNotConnected = class(EAliyunOss);
  EAliyunOssOperationFailed = class(EAliyunOss);

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

uses
  System.IniFiles;

{ TMainForm }

procedure TMainForm.btnClearClick(Sender: TObject);
begin
  ClearBucket(GetSelectedBucket());
  ShowMessage('Cleaned successfully.');
  ListFiles(GetSelectedBucket());
end;

procedure TMainForm.btnConnectClick(Sender: TObject);
begin
  with FConnectionInfo do
  begin
    AccountName := editAccessKey.Text;
    AccountKey := editSecretKey.Text;
    FConnectionInfo.EndpointUrl := editEndpoint.Text;
    FStorageService := TAliyunStorageService.Create(FConnectionInfo);
  end;
  try
    ListBuckets();
    pnlStorageService.Enabled := True;
    StatusBar1.Panels[0].Text := 'Connected!';
  except
    on E: Exception do
    begin
      StatusBar1.Panels[0].Text := 'Failed to connect.';
      raise EAliyunOssFailedToConnect.Create(
        'Failed to connect: ' + sLineBreak + E.Message);
    end;
  end;
end;

procedure TMainForm.btnCreateBucketClick(Sender: TObject);
var
  LBucketName: string;
begin
  CheckConnected();
  if InputQuery('New bucket', 'Bucket name', LBucketName) then
    CreateBucket(LBucketName);
  ListBuckets();
end;

procedure TMainForm.btnDeleteBucketClick(Sender: TObject);
begin
  CheckConnected();
  DeleteBucket(GetSelectedBucket());
  ShowMessage('Deleted successfully.');
  ListBuckets();
end;

procedure TMainForm.btnDeleteClick(Sender: TObject);
begin
  CheckConnected();
  DeleteFile(GetSelectedBucket(), GetSelectedFile());
  MessageDlg('Deleted successfully.', mtInformation, [mbOK], 0);
  ListFiles(GetSelectedBucket());
end;

procedure TMainForm.btnDownloadClick(Sender: TObject);
var
  F: string;
begin
  CheckConnected();

  with TSaveDialog.Create(nil) do
  try
    FileName := GetSelectedFile();
    if not Execute then
      Exit;
    F := FileName;
  finally
    Free;
  end;

  DownloadFile(
    GetSelectedBucket(), F, GetSelectedFile()
  );
  MessageDlg('Download complete.', mtInformation, [mbOK], 0);
end;

procedure TMainForm.btnListBucketsClick(Sender: TObject);
begin
  CheckConnected();
  ListBuckets();
end;

procedure TMainForm.btnListFilesClick(Sender: TObject);
begin
  CheckConnected();
  ListFiles(GetSelectedBucket());
end;

procedure TMainForm.btnUploadClick(Sender: TObject);
var
  F: string;
begin
  CheckConnected();

  with TOpenDialog.Create(nil) do
  try
    if not Execute then
      Exit;
    F := FileName;
  finally
    Free;
  end;

  UploadFile(
    GetSelectedBucket(), F, ExtractFileName(F)
  );
  MessageDlg('Upload complete.', mtInformation, [mbOK], 0);

  ListFiles(GetSelectedBucket());
end;

procedure TMainForm.CheckConnected;
begin
  if not Assigned(FStorageService) then
    raise EAliyunOssNotConnected.Create('Please, conenct first!');
end;

procedure TMainForm.CheckOperation(const ARet: Boolean; const AResponseInfo: TCloudResponseInfo);
begin
  if not ARet then
    raise EAliyunOssOperationFailed.CreateFmt('Unable to delete file: %d - %s', [
      AResponseInfo.StatusCode, AResponseInfo.StatusMessage]);
end;

procedure TMainForm.ClearBucket(const ABucketName: string);
var
  LBucketInfo: TAmazonBucketResult;
  LObjectInfo: TAmazonObjectResult;
  LResponseInfo: TCloudResponseInfo;
begin
  LResponseInfo := TCloudResponseInfo.Create();
  try
    LBucketInfo := FStorageService.GetBucket(ABucketName, nil, LResponseInfo);
    try
      CheckOperation(Assigned(LBucketInfo), LResponseInfo);
      for LObjectInfo in LBucketInfo.Objects do
        DeleteFile(ABucketName, LObjectInfo.Name);
    finally
      LBucketInfo.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;

procedure TMainForm.CreateBucket(const ABucketName: string);
var
  LResponseInfo: TCloudResponseInfo;
  LRet: Boolean;
begin
  LResponseInfo := TCloudResponseInfo.Create;
  try
    LRet := FStorageService.CreateBucket(
      ABucketName, TAmazonACLType.amzbaPrivate, TAmazonRegion.amzrNotSpecified, LResponseInfo
    );
    CheckOperation(LRet, LResponseInfo);
  finally
    LResponseInfo.Free;
  end;
end;

procedure TMainForm.DeleteBucket(const ABucketName: string);
var
  LResponseInfo: TCloudResponseInfo;
  LRet: Boolean;
begin
  LResponseInfo := TCloudResponseInfo.Create;
  try
    LRet := FStorageService.DeleteBucket(ABucketName, LResponseInfo);
    CheckOperation(LRet, LResponseInfo);
  finally
    LResponseInfo.Free;
  end;
end;

procedure TMainForm.DeleteFile(const ABucketName, ARemoteFileName: string);
var
  LResponseInfo: TCloudResponseInfo;
  LRet: Boolean;
begin
  LResponseInfo := TCloudResponseInfo.Create();
  try
    LRet := FStorageService.DeleteObject(ABucketName, ARemoteFileName, LResponseInfo);
    CheckOperation(LRet, LResponseInfo);
  finally
    LResponseInfo.Free;
  end;
end;

procedure TMainForm.DownloadFile(const ABucketName, ALocalFileName, ARemoteFileName: string);
var
  LResponseInfo: TCloudResponseInfo;
  LRet: Boolean;
  LStream: TFileStream;
begin
  LStream := TFileStream.Create(ALocalFileName, fmCreate or fmOpenWrite);
  try
    LResponseInfo := TCloudResponseInfo.Create();
    try
      LRet := FStorageService.GetObject(ABucketName, ARemoteFileName, LStream, LResponseInfo);
      CheckOperation(LRet, LResponseInfo);
    finally
      LResponseInfo.Free;
    end;
  finally
    LStream.Free;
  end;
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FConnectionInfo := TAliyunConnectionInfo.Create(Self);
  pnlStorageService.Enabled := False;

  LoadConfig;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  SaveConfig;
end;

function TMainForm.GetConfigFile: string;
begin
  Result := ChangeFileExt(Application.ExeName, '.ini');
end;

function TMainForm.GetSelectedBucket: string;
begin
  if (lbBuckets.ItemIndex < 0) then
    raise EAliyunOssNoBucketSelected.Create('Please, select a bucket in the list.');

  Result := lbBuckets.Items[lbBuckets.ItemIndex];
end;

function TMainForm.GetSelectedFile: string;
begin
  if not Assigned(lvBucketFiles.Selected) then
    raise EAliyunOssNoBucketFileSelected.Create('Please, select a file in the bucket files list.');

  Result := lvBucketFiles.Selected.Caption;
end;

procedure TMainForm.lbBucketsClick(Sender: TObject);
begin
  if lbBuckets.ItemIndex <> -1 then
    ListFiles(GetSelectedBucket());
end;

procedure TMainForm.ListBuckets;
var
  LResponseInfo: TCloudResponseInfo;
  LBucketList: TStrings;
  I: Integer;
begin
  LResponseInfo := TCloudResponseInfo.Create;
  try
    lbBuckets.Items.Clear;
    LBucketList := FStorageService.ListBuckets(LResponseInfo);
    try
      CheckOperation(Assigned(LBucketList), LResponseInfo);

      for I := 0 to Pred(LBucketList.Count) do
        lbBuckets.Items.Add(LBucketList.Names[I]);
    finally
      LBucketList.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;

procedure TMainForm.ListFiles(const ABucketName: string);
var
  LBucketInfo: TAmazonBucketResult;
  LItem: TListItem;
  LObjectInfo: TAmazonObjectResult;
  LOptionalParams: TStringList;
  LPrefix: string;
  LResponseInfo: TCloudResponseInfo;
begin
  lvBucketFiles.Clear();

  LOptionalParams := TStringList.Create();
  try
    LOptionalParams.Values['delimiter'] := '/';
    if (edPrefix.Text <> '') then
      LOptionalParams.Values['prefix'] := edPrefix.Text;
    if (edMax.Text <> '') then
      LOptionalParams.Values['max-keys'] := edMax.Text;

    LResponseInfo := TCloudResponseInfo.Create();
    try
      LBucketInfo := FStorageService.GetBucket(
        ABucketName, LOptionalParams, LResponseInfo);
      try
        CheckOperation(Assigned(LBucketInfo), LResponseInfo);
        for LObjectInfo in LBucketInfo.Objects do
        begin
          LItem := lvBucketFiles.Items.Add();
          LItem.Caption := LObjectInfo.Name;
          LItem.SubItems.Add(IntToStr(LObjectInfo.Size));
          LItem.SubItems.Add(LObjectInfo.LastModified);
        end;
        for LPrefix in LBucketInfo.Prefixes do
        begin
          LItem := lvBucketFiles.Items.Add();
          LItem.Caption := LPrefix;
        end;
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

procedure TMainForm.LoadConfig;
var
  F: string;
begin
  F := GetConfigFile;
  if FileExists(F) then
    with TIniFile.Create(F) do
  try
    editEndpoint.Text := ReadString('default', 'endpoint', editEndpoint.Text);
    editAccessKey.Text := ReadString('default', 'accessKeyId', editAccessKey.Text);
    editSecretKey.Text := ReadString('default', 'accessKeySecret', editSecretKey.Text);
  finally
    Free;
  end;
end;

procedure TMainForm.SaveConfig;
var
  F: string;
begin
  F := GetConfigFile;
  with TIniFile.Create(F) do
  try
    WriteString('default', 'endpoint', editEndpoint.Text);
    WriteString('default', 'accessKeyId', editAccessKey.Text);
    WriteString('default', 'accessKeySecret', editSecretKey.Text);
  finally
    Free;
  end;end;

procedure TMainForm.UploadFile(const ABucketName, ALocalFileName, ARemoteFileName: string);
begin
  FStorageService.UploadFile(ABucketName, ALocalFileName, ARemoteFileName);
end;

end.
