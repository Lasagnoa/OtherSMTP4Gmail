# OtherSMTP4Gmail

Gmailの作成画面から、別途用意したSMTPサーバーを使ってテキストメールを送信する、Windows向けChrome拡張機能です。Chromeウェブストアを介さず、パッケージ化されていない拡張機能として読み込みます。

## 必要なもの

- Windows 10 / 11、Google Chrome
- SMTPサーバーの接続情報と、送信元アドレス
- [mailsend-go のWindows版](https://github.com/muquit/mailsend-go/releases)（別途ダウンロード）

本ツールにはmailsend-goを同梱していません。ダウンロードしたZIPを展開し、`mailsend-go-v1.0.14-windows-amd64.exe` のようなexeの場所を確認してください。バージョンによってファイル名は変わります。

## インストール

1. [GitHub Releases](https://github.com/Lasagnoa/OtherSMTP4Gmail/releases) から `OtherSMTP4Gmail.zip` を入手し、使用し続けるフォルダーに展開します。現在のソースからZIPを作る手順は「構成」にあります。旧版のZIPを使う場合は同梱のREADMEに従ってください。
2. `LocalSmtpHost.exe` がある展開先をエクスプローラーで開き、アドレス欄に `powershell` と入力してPowerShellを開きます。
3. `.\LocalSmtpHost\install.ps1` を実行します。Chromeの連携先を現在のWindowsユーザーのレジストリ（`HKCU\Software\Google\Chrome\NativeMessagingHosts\jp.local_smtp_gmail`）に登録します。管理者権限は不要です。
4. Chromeで `chrome://extensions` を開き、デベロッパーモードを有効にします。
5. 「パッケージ化されていない拡張機能を読み込む」で、展開先の `LocalSmtpHost\extension` フォルダーを選びます。旧構成から更新する場合は、Chromeで旧フォルダーの登録を解除してから新しいフォルダーを読み込みます。
6. 拡張機能のアイコンから設定を開き、mailsend-goのexeファイル名まで含むフルパスを入力して保存します。
7. 「送信元を追加」からSMTP設定を登録し、Gmailを再読み込みします。アドレスは `sender@example.com` のような形式です。サーバー名、ユーザー名、ポートは利用中のメール事業者の指定に従ってください。

別のフォルダーへ移動した場合は、移動先でインストーラーを再実行し、Chromeで移動先の拡張機能フォルダーを読み込み直してください。同じアプリの以前の登録を確認でき、移動先に設定がない場合は、以前の `smtp.ini` を引き継ぎます。移動先の設定が優先されます。mailsend-goの場所が変わった場合は設定画面で指定し直してください。別アプリなどの登録を確認した場合は変更せずに停止します。

### インストーラーを実行できない場合

PowerShellで `install.ps1` が見つからないと表示された場合は、開いているフォルダーに合わせて次のコマンドを実行してください。先頭の `.\` は現在のフォルダーを指定します。

| PowerShellを開いたフォルダー | コマンド |
| --- | --- |
| `LocalSmtpHost.exe` がある展開先 | `.\LocalSmtpHost\install.ps1` |
| `install.ps1` がある `LocalSmtpHost` フォルダー | `.\install.ps1` |

Windows PowerShell 5.1で「デジタル署名されていません」と表示される場合は、`Get-ExecutionPolicy` で実行ポリシーを確認します。`RemoteSigned` の場合は、ZIPをこのリポジトリのGitHub Releasesから入手したことを確認し、`LocalSmtpHost` フォルダーで次の2行を実行してください。ブロックを解除するのは `install.ps1` だけです。

```powershell
Unblock-File -LiteralPath .\install.ps1
.\install.ps1
```

`AllSigned` など、組織の設定で署名が必須の場合は、管理者に確認してください。

## 使い方

設定画面で最大10件のSMTPアカウントを登録し、上下ボタンでGmail通常送信を含む選択肢の順序を変更できます。一覧の先頭が新規メールや返信の初期値になります。作成画面で送信元、宛先、件名、本文、添付を確認してから送信してください。返信時は元メールの識別子を取得し、返信ヘッダーを付けます。

送信履歴が必要な場合は、SMTP設定の「送信履歴 Bcc」に受信用アドレスを指定します。Gmailのフィルタとラベルを設定すると履歴をまとめられます。これは受信したコピーであり、Gmail標準の「送信済み」には入りません。Bccを空欄にするとコピーは送信されません。

## 設定と資格情報

SMTPサーバーの設定は、展開先の `LocalSmtpHost\data\smtp.ini` に保存します。インストーラーは同じフォルダーにChrome連携用の `native-host.json` を作成します。パスワードは現在のWindowsユーザーの資格情報マネージャーに保存します。設定編集時にパスワードを空欄にすると、保存済みの値を維持します。認証不要のサーバーではユーザー名とパスワードを両方空欄にします。

資格情報は現在のWindowsユーザーとPCに紐付くため、別の環境にINIだけをコピーした場合はパスワードを再入力してください。以前のINIにパスワードがある場合、初回読み込み時に資格情報へ移してINIから該当項目を削除します。移行前のバックアップには平文パスワードが残る場合があります。

暗号化方式の初期ポートはSTARTTLSが587、SSL/TLSが465、暗号化なしが25です。事業者の指定に合わせて変更できます。暗号化なしではパスワードやメール内容が通信経路上で見える可能性があります。通常は暗号化と証明書の検証を有効にしてください。

## 制限と注意

- 日本語を含むプレーンテキストメールに対応します。本文内画像、HTML書式、Googleドライブのファイルチップは送信しません。
- 添付ファイルは最大10個、合計10 MiBまでです。アップロードが完了してから送信してください。
- 空の本文と、本文中の文字列 `\n` には対応していません。
- Gmail画面の仕様に依存するため、Google側の変更によって動作しなくなる場合があります。返信元や添付が正しく取得できない場合は送信を中止します。
- 送信後にGmailの下書きを破棄します。送信中に内容が変わった場合や破棄できなかった場合は下書きが残ります。
- 通信エラーやタイムアウト時は送信済みの場合があります。再送前に履歴や相手への到達状況を確認してください。
- 送信処理中、本文と添付を `%TEMP%` 内の送信ごとのフォルダーに置き、終了時に削除を試みます。異常終了時には残る場合があります。

## 構成

- `Development` にC#ソース、Chrome拡張機能のソース、インストーラー、ビルドスクリプトがあります。
- `Release` 直下に `LocalSmtpHost.exe` と配布用の `OtherSMTP4Gmail.zip` があり、拡張機能とインストーラーは `LocalSmtpHost` フォルダーにあります。

リポジトリのルートで `.\Development\build.ps1` を実行すると、`Development\LocalSmtpHost.exe` をビルドします。`-Package` を付けると `Release` の配布ファイルとZIPも更新します。ZIPには初期設定のひな形が入ります。SMTP設定とChrome連携用のファイルはインストール時に生成されます。
