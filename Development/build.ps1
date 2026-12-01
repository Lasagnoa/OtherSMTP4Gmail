param([switch]$Package)

$ErrorActionPreference = 'Stop'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $compiler)) { throw '.NET FrameworkのC#コンパイラーが見つかりません。' }
& $compiler /nologo /codepage:65001 /target:exe /r:System.Web.Extensions.dll "/out:$PSScriptRoot\LocalSmtpHost.exe" "$PSScriptRoot\native\LocalSmtpHost.cs" "$PSScriptRoot\native\SettingsStore.cs" "$PSScriptRoot\native\CredentialStore.cs"
if ($LASTEXITCODE -ne 0) { throw "コンパイル失敗: $LASTEXITCODE" }
Write-Host 'LocalSmtpHost.exe を作成しました。'

if ($Package) {
    $root = Split-Path -Parent $PSScriptRoot
    $release = Join-Path $root 'Release'
    $files = [ordered]@{
        'LocalSmtpHost.exe' = Join-Path $PSScriptRoot 'LocalSmtpHost.exe'
        'LocalSmtpHost/install.ps1' = Join-Path $PSScriptRoot 'LocalSmtpHost/install.ps1'
        'LocalSmtpHost/smtp.example.ini' = Join-Path $PSScriptRoot 'LocalSmtpHost/smtp.example.ini'
        'LocalSmtpHost/README.md' = Join-Path $root 'README.md'
    }
    foreach ($name in 'background.js','compose.css','compose.js','manifest.json','page-token.js','popup.css','popup.html','popup.js','program.css') {
        $entry = "LocalSmtpHost/extension/$name"
        $files[$entry] = Join-Path $PSScriptRoot $entry
    }

    $archive = Join-Path $release 'OtherSMTP4Gmail.zip'
    $targets = @($release, (Join-Path $release 'LocalSmtpHost'), (Join-Path $release 'LocalSmtpHost/extension'), $archive)
    foreach ($file in $files.GetEnumerator()) { $targets += Join-Path $release $file.Key }
    foreach ($path in $targets) {
        $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "リンク先への書き込みを中止しました。$path" }
    }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    [void][IO.Directory]::CreateDirectory($release)
    $temporary = Join-Path $release ('.OtherSMTP4Gmail-' + [Guid]::NewGuid().ToString('N') + '.zip')
    try {
        $zip = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($file in $files.GetEnumerator()) {
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.Value, $file.Key)
            }
        } finally { $zip.Dispose() }
        foreach ($file in $files.GetEnumerator()) {
            $destination = Join-Path $release $file.Key
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
            [IO.File]::Copy($file.Value, $destination, $true)
        }
        Move-Item -LiteralPath $temporary -Destination $archive -Force
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
    Write-Host "配布ファイルとZIPを作成しました。$release"
}
