object MainForm: TMainForm
  Left = 0
  Top = 0
  Caption = 'AliyunOss'
  ClientHeight = 681
  ClientWidth = 1008
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OldCreateOrder = True
  Position = poMainFormCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 15
  object pnlConnInfo: TPanel
    Left = 0
    Top = 0
    Width = 1008
    Height = 140
    Align = alTop
    TabOrder = 0
    object Label3: TLabel
      Left = 10
      Top = 44
      Width = 61
      Height = 15
      Caption = 'Access Key:'
    end
    object Label4: TLabel
      Left = 14
      Top = 76
      Width = 57
      Height = 15
      Caption = 'Secret Key:'
    end
    object Label2: TLabel
      Left = 20
      Top = 15
      Width = 51
      Height = 15
      Caption = 'Endpoint:'
    end
    object btnConnect: TButton
      Left = 327
      Top = 105
      Width = 75
      Height = 26
      Caption = 'Connect'
      TabOrder = 3
      OnClick = btnConnectClick
    end
    object editAccessKey: TEdit
      Left = 74
      Top = 44
      Width = 328
      Height = 23
      TabOrder = 1
      Text = 'AliyunOssadmin'
    end
    object editSecretKey: TEdit
      Left = 74
      Top = 76
      Width = 328
      Height = 23
      TabOrder = 2
      Text = 'AliyunOssadmin'
    end
    object editEndpoint: TEdit
      Left = 74
      Top = 12
      Width = 328
      Height = 23
      TabOrder = 0
      Text = '192.168.0.13:9000'
    end
  end
  object pnlStorageService: TPanel
    Left = 0
    Top = 140
    Width = 1008
    Height = 523
    Align = alClient
    TabOrder = 1
    DesignSize = (
      1008
      523)
    object lbPrefix: TLabel
      Left = 168
      Top = 13
      Width = 33
      Height = 15
      Caption = 'Prefix:'
    end
    object lbMax: TLabel
      Left = 375
      Top = 13
      Width = 26
      Height = 15
      Caption = 'Max:'
    end
    object btnClear: TButton
      Left = 847
      Top = 159
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akTop, akRight]
      Caption = 'Clear'
      TabOrder = 0
      OnClick = btnClearClick
    end
    object btnCreateBucket: TButton
      Left = 6
      Top = 458
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akLeft, akBottom]
      Caption = 'Create Bucket'
      TabOrder = 1
      OnClick = btnCreateBucketClick
    end
    object btnDelete: TButton
      Left = 847
      Top = 129
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akTop, akRight]
      Caption = 'Delete'
      TabOrder = 2
      OnClick = btnDeleteClick
    end
    object btnDeleteBucket: TButton
      Left = 6
      Top = 488
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akLeft, akBottom]
      Caption = 'Delete Bucket'
      TabOrder = 3
      OnClick = btnDeleteBucketClick
    end
    object btnDownload: TButton
      Left = 847
      Top = 99
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akTop, akRight]
      Caption = 'Download'
      TabOrder = 4
      OnClick = btnDownloadClick
    end
    object btnListBuckets: TButton
      Left = 6
      Top = 7
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Caption = 'Buckets'
      TabOrder = 5
      OnClick = btnListBucketsClick
    end
    object btnListFiles: TButton
      Left = 847
      Top = 39
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akTop, akRight]
      Caption = 'Files'
      TabOrder = 6
      OnClick = btnListFilesClick
    end
    object btnUpload: TButton
      Left = 847
      Top = 69
      Width = 155
      Height = 26
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akTop, akRight]
      Caption = 'Upload'
      TabOrder = 7
      OnClick = btnUploadClick
    end
    object edMax: TEdit
      Left = 407
      Top = 9
      Width = 58
      Height = 23
      TabOrder = 8
      Text = '1000'
    end
    object edPrefix: TEdit
      Left = 207
      Top = 9
      Width = 146
      Height = 23
      TabOrder = 9
    end
    object lbBuckets: TListBox
      Left = 6
      Top = 38
      Width = 155
      Height = 416
      Margins.Left = 2
      Margins.Top = 2
      Margins.Right = 2
      Margins.Bottom = 2
      Anchors = [akLeft, akTop, akBottom]
      ItemHeight = 15
      TabOrder = 10
      OnClick = lbBucketsClick
    end
    object lvBucketFiles: TListView
      Left = 168
      Top = 38
      Width = 672
      Height = 475
      Anchors = [akLeft, akTop, akRight, akBottom]
      Columns = <
        item
          Caption = 'Name'
          Width = 400
        end
        item
          Caption = 'Size'
          Width = 100
        end
        item
          Caption = 'Date'
          Width = 200
        end>
      TabOrder = 11
      ViewStyle = vsReport
    end
  end
  object StatusBar1: TStatusBar
    Left = 0
    Top = 663
    Width = 1008
    Height = 18
    Panels = <
      item
        Text = 'Waiting for connection...'
        Width = 50
      end>
  end
end
