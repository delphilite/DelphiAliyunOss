# DelphiOssAPI

![Version](https://img.shields.io/badge/version-v1.0-yellow.svg)
![License](https://img.shields.io/github/license/delphilite/DelphiOssAPI)
![Lang](https://img.shields.io/github/languages/top/delphilite/DelphiOssAPI.svg)
![Stars](https://img.shields.io/github/stars/delphilite/DelphiOssAPI.svg)

DelphiOssAPI is a Delphi client library for [Alibaba Cloud OSS](https://www.aliyun.com/product/oss) (Object Storage Service). It is built on top of the standard `Data.Cloud.AmazonAPI` unit, leveraging the S3-compatible interface of Aliyun OSS to provide seamless integration into existing Delphi cloud storage workflows.

## Features

* Support **Win32** and **Win64** platform.
* Support Delphi **XE2 and later** versions.
* Compatible with the standard `TAmazonStorageService` / `TAmazonConnectionInfo` API.
* Automatic upload strategy: small files use a single PUT, large files use **multipart upload** (default chunk size: 10 MB).
* Full bucket management: list buckets, create bucket, delete bucket.
* Full object management: upload, download, delete, list objects.
* Includes a ready-to-run **VCL demo** application.
* Includes **DUnit** unit tests.

## Requirements

* Delphi XE2 or later (Win32 / Win64)
* `Data.Cloud.AmazonAPI` (ships with Delphi; requires RAD Studio XE2 or later)
* Indy (`IndyPeerImpl`, `IdURI`) â€? bundled with Delphi

## Installation: Manual

1. Clone the repository:

    ```sh
    git clone https://github.com/delphilite/DelphiOssAPI.git
    ```

2. Add the `DelphiOssAPI\Source` directory to your project or IDE's library search path.

3. Add `Data.Cloud.AliyunOss` to the `uses` clause of the unit where you need it.

## Installation: Delphinus-Support

DelphiOssAPI should now be listed in the [Delphinus package manager](https://github.com/Memnarch/Delphinus/wiki/Installing-Delphinus).

Be sure to restart Delphi after installing via Delphinus, otherwise the units may not be found in your projects.

## Usage

### Creating a Connection

Create a `TAliyunConnectionInfo` in the same way as `TAmazonConnectionInfo`:

```pascal
var
  LConnInfo: TAliyunConnectionInfo;
begin
  LConnInfo := TAliyunConnectionInfo.Create(nil);
  LConnInfo.AccountName  := 'your_access_key_id';
  LConnInfo.AccountKey   := 'your_access_key_secret';
  LConnInfo.EndpointUrl  := 'your_endpoint_url'; { https://oss-cn-hangzhou.aliyuncs.com }
end;
```

> `EndpointUrl` accepts a full URL; the library parses the scheme and host automatically.

### Creating a Storage Service

Create a `TAliyunStorageService` in the same way as `TAmazonStorageService`:

```pascal
var
  LService: TAliyunStorageService;
begin
  LService := TAliyunStorageService.Create(LConnInfo);
end;
```

### Uploading Files

```pascal
// Auto-select strategy based on file size (recommended)
LService.UploadFile('your-bucket', 'C:\local\file.zip', 'remote/file.zip');

// Force single-part upload (suitable for small files)
LService.UploadSmallFile('your-bucket', 'C:\local\note.txt', 'remote/note.txt');

// Force multipart upload with a custom chunk size (bytes)
LService.UploadLargeFile('your-bucket', 'C:\local\video.mp4', 'remote/video.mp4', 5 * 1024 * 1024);
```

### Downloading and Deleting Files

These operations are available directly through the inherited `TAmazonStorageService` API:

```pascal
var
  LStream: TFileStream;
  LResponseInfo: TCloudResponseInfo;
begin
  // Download
  LStream := TFileStream.Create('C:\local\file.zip', fmCreate);
  try
    LResponseInfo := TCloudResponseInfo.Create;
    try
      LService.GetObject('your-bucket', 'remote/file.zip', LStream, LResponseInfo);
    finally
      LResponseInfo.Free;
    end;
  finally
    LStream.Free;
  end;

  // Delete
  LResponseInfo := TCloudResponseInfo.Create;
  try
    LService.DeleteObject('your-bucket', 'remote/file.zip', LResponseInfo);
  finally
    LResponseInfo.Free;
  end;
end;
```

### Listing Buckets and Objects

```pascal
var
  LBucketList: TStrings;
  LBucketInfo: TAmazonBucketResult;
  LResponseInfo: TCloudResponseInfo;
begin
  LResponseInfo := TCloudResponseInfo.Create;
  try
    // List all buckets
    LBucketList := LService.ListBuckets(LResponseInfo);
    try
      // LBucketList.Names[i] = bucket name
    finally
      LBucketList.Free;
    end;

    // List objects in a bucket
    LBucketInfo := LService.GetBucket('your-bucket', nil, LResponseInfo);
    try
      for var LObj in LBucketInfo.Objects do
        Writeln(LObj.Name, '  ', LObj.Size);
    finally
      LBucketInfo.Free;
    end;
  finally
    LResponseInfo.Free;
  end;
end;
```

## Running the Demo

Open `Demos\VCL\Demo.dproj` in Delphi, build and run. Enter your endpoint URL, Access Key ID, and Access Key Secret, then click **Connect**.

## Running the Unit Tests

1. Create `Bin\UnitTest.ini` and fill in your credentials:

    ```ini
    [default]
    accessKeyId     = your_access_key_id
    accessKeySecret = your_access_key_secret
    bucketName      = your-test-bucket
    endpoint        = your_endpoint_url
    ```

2. Run `Test.cmd` (or open `UnitTest\UnitTest.dproj` and run from the IDE).

The test suite requires `oss:ListBuckets`, `oss:ListObjects`, `oss:PutObject`, `oss:GetObject`, and `oss:DeleteObject` permissions on the configured bucket.

## Contributing

Contributions are welcome! Please fork this repository and submit pull requests with your improvements.

## License

This project is licensed under the Mozilla Public License 2.0. See the [LICENSE](LICENSE) file for details.
