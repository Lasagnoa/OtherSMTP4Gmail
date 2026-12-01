$ErrorActionPreference = 'Stop'
$hostName = 'jp.local_smtp_gmail'
$extensionId = 'kkppekckhlkhcckkceooiahihlaondia'
$root = Split-Path -Parent $PSScriptRoot
$hostExe = Join-Path $root 'LocalSmtpHost.exe'
$data = Join-Path $PSScriptRoot 'data'
$manifest = Join-Path $data 'native-host.json'
$configPath = Join-Path $data 'smtp.ini'
$key = 'HKCU:\Software\Google\Chrome\NativeMessagingHosts\' + $hostName
if (-not (Test-Path -LiteralPath $hostExe -PathType Leaf)) { throw "LocalSmtpHost.exe が見つかりません。$hostExe" }

$previousRoot = $null
$previousConfig = $null
if (Test-Path -LiteralPath $key) {
    $existing = (Get-Item -LiteralPath $key).GetValue('')
    if ($existing -and $existing -ne $manifest) {
        try {
            $previousManifest = $existing
            try {
                $manifestText = Get-Content -LiteralPath $previousManifest -Raw -Encoding UTF8
            } catch [System.Management.Automation.ItemNotFoundException] {
                if ([IO.Path]::GetFileName($existing) -ne 'native-host.json' -or [IO.Path]::GetPathRoot($existing).Length -lt 3) { throw }
                $previousManifest = $null
                if (Test-Path -LiteralPath $manifest -PathType Leaf) {
                    $previousManifest = $manifest
                    $manifestText = Get-Content -LiteralPath $previousManifest -Raw -Encoding UTF8
                }
            }
            if ($previousManifest) {
                $oldManifest = $manifestText | ConvertFrom-Json
                $manifestRoot = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($previousManifest))
                $oldHost = [IO.Path]::GetFullPath([IO.Path]::Combine($manifestRoot, [string]$oldManifest.path))
                $exeRoot = [IO.Path]::GetDirectoryName($oldHost)
                if ($oldManifest.name -ne $hostName -or $oldManifest.type -ne 'stdio' -or
                    [IO.Path]::GetFileName($oldHost) -ne 'LocalSmtpHost.exe' -or
                    ($manifestRoot -ne $exeRoot -and $manifestRoot -ne (Join-Path $exeRoot 'LocalSmtpHost\data')) -or
                    $oldManifest.allowed_origins -notcontains "chrome-extension://$extensionId/") { throw '別のアプリの登録です。' }
                $previousRoot = $exeRoot
                $previousConfig = Join-Path $manifestRoot 'smtp.ini'
            }
        } catch { throw '既存の連携先を確認できません。登録を変更せずに終了しました。' }
    }
}

foreach ($path in $PSScriptRoot, $data, $configPath, $manifest) {
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "リンク先への書き込みを中止しました。$path" }
}
Write-Host 'Chrome の連携先を、現在の Windows ユーザーのレジストリに登録します。'
Write-Host $key
[void][IO.Directory]::CreateDirectory($data)
if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    $localConfig = Join-Path $root 'smtp.ini'
    if (Test-Path -LiteralPath $localConfig -PathType Leaf) {
        $previousRoot = $root
        $previousConfig = $localConfig
    }
    $migrate = $previousConfig -and (Test-Path -LiteralPath $previousConfig -PathType Leaf)
    $source = if ($migrate) { $previousConfig } else { Join-Path $PSScriptRoot 'smtp.example.ini' }
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "smtp.ini のひな形が見つかりません。$source" }
    $temporary = $configPath + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::Copy($source, $temporary)
        if ($migrate) {
            $oldExe = Join-Path $previousRoot 'mailsend-go.exe'
            $newExe = Join-Path $root 'mailsend-go.exe'
            if ((Test-Path -LiteralPath $oldExe -PathType Leaf) -and -not (Test-Path -LiteralPath $newExe -PathType Leaf)) {
                $text = [IO.File]::ReadAllText($temporary, [Text.Encoding]::UTF8)
                $firstSection = [regex]::Match($text, '(?m)^[ \t]*\[')
                $prefix = if ($firstSection.Success) { $text.Substring(0, $firstSection.Index) } else { $text }
                $match = [regex]::Match($prefix, '(?im)^[ \t]*mailsend_path[ \t]*=[ \t]*(mailsend-go\.exe)[ \t]*\r?$')
                if ($match.Success) {
                    $value = $match.Groups[1]
                    $text = $text.Substring(0, $value.Index) + $oldExe + $text.Substring($value.Index + $value.Length)
                    [IO.File]::WriteAllText($temporary, $text, [Text.UTF8Encoding]::new($true))
                } elseif (-not [regex]::IsMatch($prefix, '(?im)^[ \t]*mailsend_path[ \t]*=')) {
                    $text = 'mailsend_path=' + $oldExe + [Environment]::NewLine + $text
                    [IO.File]::WriteAllText($temporary, $text, [Text.UTF8Encoding]::new($true))
                }
            }
        }
        [IO.File]::Move($temporary, $configPath)
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
    if ($migrate) { Write-Host '以前の smtp.ini を引き継ぎました。' }
    else { Write-Host '初回用の smtp.ini を作成しました。' }
}
$json = @{name=$hostName;description='Local SMTP Gmail bridge';path='..\..\LocalSmtpHost.exe';type='stdio';allowed_origins=@("chrome-extension://$extensionId/")} | ConvertTo-Json -Depth 4
[IO.File]::WriteAllText($manifest, $json, [Text.UTF8Encoding]::new($false))
if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
Set-Item -LiteralPath $key -Value $manifest
Write-Host 'Windows側の登録が完了しました。'
Write-Host "Chrome拡張機能ID: $extensionId"
Write-Host 'chrome://extensions で開発者モードを有効にし、LocalSmtpHost\extension フォルダーを読み込んでください。'
