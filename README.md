<img src="docs/images/icon.png" width="96" alt="">

# Nonet

**トラックパッドを強く押し込んで少し止めると、アプリごとに変わる 3×3 の9つのボタンが開く macOS のメニューバーアプリ。**

![platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-222226?style=flat-square&logo=apple&logoColor=white)
![language: Swift](https://img.shields.io/badge/language-Swift-F05138?style=flat-square&logo=swift&logoColor=white)
![license: All Rights Reserved](https://img.shields.io/badge/license-All%20Rights%20Reserved-555555?style=flat-square)

![ポインタの周りに、9つのアイコンが輪になって開いている。右下はトラックパッドの上の指の動き](docs/images/screen.png)

## 機能

- トラックパッドを強く押し込んで（強めのクリックの2段目）少し止めると、ポインタの周りに9つのアイコン（HUD）が開く。アイコンで離すと実行する。キーは使わない
- 押し込んでいる間のクリックは、下のボタンやリンクに届かない
- 設定の「開き方」で、上の縁に1本指を置いて下へ滑らせる方法や、その両方も選べる
- アイコンの輪の外で離すか、キーを押すと、何も実行せずに閉じる
- 前面のアプリごとに最大3ページ・36ボタン。1ページは 4・6・8・9・12 マスから選ぶ
- 輪のすぐ外の右・左で止めるとページ、下でどのアプリでも同じ「ユーティリティ」、上でグローバルのページへ移る
- プリセット・メニューからの割り当て・ランチャー・触覚・スクリプトと AI

## 動作要件

- macOS 14 以降
- マルチタッチのトラックパッド（MacBook の内蔵か Magic Trackpad）
- 「アクセシビリティ」の許可
- AI のアクションは、macOS 26 以降で Apple Intelligence が使える Mac

## インストール

[nonet.opushall.dev](https://nonet.opushall.dev/) からダウンロードする。

非公開の `MultitouchSupport.framework` を使うので、Mac App Store ではなく直販（Developer ID 署名と公証、Sparkle でアップデート）。

## 使い方

[利用ガイド](docs/user-guide.md)（[English](docs/user-guide.en.md)）。

## 価格

14日間の試用のあと、買い切り。

## プライバシー

アカウントもサーバーもない。詳しくは [docs/privacy.md](docs/privacy.md)。

## 開発

Xcode 27 以降（Swift 6 のツール）と XcodeGen（`brew install xcodegen`）が必要。

```bash
scripts/build.sh              # Debug ビルド（build/DerivedData）。できた .app の場所を表示する
open "$(scripts/build.sh)"    # ビルドして起動する
scripts/test.sh               # テスト一式（CI と同じ）。失敗したら 0 以外で終わる
```

リポジトリの構成とスクリプトの説明は [docs/development.md](docs/development.md)。

## ドキュメント

| 文書 | 中身 |
|---|---|
| [docs/development.md](docs/development.md) | 開発の始め方、リポジトリの構成、リリースのあらまし |
| [docs/architecture.md](docs/architecture.md) | 設計・担当・共通の決まり・操作と機能の仕様 |
| [docs/feature-plan.md](docs/feature-plan.md) | 機能の検討（モックからの整理） |
| [docs/spike-results.md](docs/spike-results.md) | フェーズ0の技術検証の結果 |
| [docs/release.md](docs/release.md) | リリースと販売の手順、公開前のチェックリスト |
| [docs/hosting.md](docs/hosting.md) | 販売ページとアップデートの配布（Cloudflare）・GitHub の設定 |
| [docs/user-guide.md](docs/user-guide.md) | 利用ガイド（利用者向け） |
| [docs/user-guide.en.md](docs/user-guide.en.md) | User guide (English) |
| [docs/glossary.md](docs/glossary.md) | 英語用語集（英語にするときの訳語の基準） |
| [docs/privacy.md](docs/privacy.md) | プライバシーポリシー（日本語・英語） |

## ライセンス

Copyright © 2026 Takanari Okazaki. All Rights Reserved.
