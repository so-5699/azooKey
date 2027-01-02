# azooKey

azooKeyはiOS / iPadOS向けの日本語キーボードアプリです。Swiftで実装され、「ニューラルかな漢字変換システム Zenzai」を含む独自開発の高精度変換エンジン、ライブ変換、さらにカスタムキー・カスタムタブなどのユニークなカスタマイズ機能を提供します。

azooKeyは[App Store](https://apps.apple.com/jp/app/azookey-%E8%87%AA%E7%94%B1%E8%87%AA%E5%9C%A8%E3%81%AA%E3%82%AD%E3%83%BC%E3%83%9C%E3%83%BC%E3%83%89%E3%82%A2%E3%83%97%E3%83%AA/id1542709230)で公開しています。

azooKeyの変換エンジンについては[AzooKeyKanaKanjiConverter](https://github.com/azooKey/AzooKeyKanaKanjiConverter)を参照ください。

azooKeyのmacOS版については[azooKey-Desktop](https://github.com/azooKey/azooKey-Desktop)を参照ください。

## このフォークについて

このリポジトリは、azooKey の変換評価バックエンドを ZenzInfer に差し替える実験用のフォークです。本家との差分は次のとおりです。作業ブランチは `feat/zenzinfer-v35-full` で、変換エンジン側の対応するフォークは so-5699/AzooKeyKanaKanjiConverter の同名ブランチです。

- 候補の評価に ZenzInfer v0.2.0 を使えるようにした。モデルは zenz-v3.5-xsmall で、文脈長はモデルの上限に合わせて 256 に固定している。llama.cpp の経路も残してあり、バックエンドとして切り替えられる。
- 評価の手続きは本家の llama 版と同じ「候補をなぞりながら各トークンを判定する方式」を、ZenzInfer の低レベル API（tokenize / piece / evaluate）で再現した。
- スコア救済を追加した。なぞり方式で通った候補について、ZenzInfer の score で候補全体の合計スコアを比べ直し、合計で上回る候補があればそちらを採用する。たとえば右文脈に「を渡る」がある場合に「はし」から「橋」が選ばれるようになった。なぞり方式だけでは、合計スコアで勝つ候補が最初のトークンで僅差負けすると拾えないため、その保険として入れている。
- 速度面の調整として、救済採点の結果キャッシュ、プロンプトと候補テキストのトークン化キャッシュ、制約なし候補一覧の変換内での使い回し、評価の上位抽出の単一走査化を入れている。
- ZenzInfer のスレッド数を設定画面から変更できるようにした（2 / 3 / 4 / 6、既定は 4）。小さいモデルではスレッド同期の負荷が勝つ場合があるため、実機で比べられるよう選択式にしている。
- カスタムタブの JSON 読み込みを、SwiftUI の fileImporter から UIKit のドキュメントピッカーに変更した。検証環境（iOS 27.4 beta）で fileImporter の選択結果が届かなかったためで、読み込み処理そのものは変えていない。
- 辞書は本家の最新 beta 版を使っている。

## ビルドについて

このフォークのビルドは GitHub Actions の「Unsigned IPA」ワークフローで行います。このブランチへの push で起動し、署名なし IPA が GitHub Release（タグは `full-ipa-run-` に run 番号を続けたもの）に添付されます。端末へ入れるときは BariStore 等で署名してください。

## コミュニティ＆ベータ版

azooKeyの開発に参加したい方、使い方に質問がある方、要望や不具合報告がある方は、ぜひ[azooKeyのDiscordサーバ](https://discord.gg/dY9gHuyZN5)にご参加ください。

開発中のベータ版は[TestFlight](https://testflight.apple.com/join/x6TKEeB2)で利用できます。フィードバックをDiscordやIssue等でお寄せください。

## 開発ガイド
パフォーマンス改善、バグ修正、機能追加などのPull Requestを歓迎します。機能追加の場合は事前にIssueで議論した方がスムーズです。

開発は基本的に`main`で行います。新規にPRを作成する場合、まずこのレポジトリをフォークし、`main`からブランチを切ってください。

[Let's Contribute](docs/CONTRIBUTING.md)も合わせてお読みください。

### ビルド・利用方法

Apple Developer Account（無料）が必要です。開発環境は最新のXcodeを利用してください。

1. azooKeyを開発環境にクローンします。azooKeyはサブモジュールを利用しているため、`--recursive`オプションを必ず追加してください。

   ```
   git clone https://github.com/azooKey/azooKey --recursive
   ```

1. `azooKey.xcodeproj`を開き、Xcodeの指示に従って「Run (Command+R)」を実行してください。

1. アプリを開くとキーボードのインストール方法が説明されるので、従ってください。

### テスト方法
[Document](docs/tests.md)をご覧ください。

### 辞書の変更

標準辞書は[AzooKeyKanaKanjiConverter](https://github.com/azooKey/AzooKeyKanaKanjiConverter)の`KanaKanjiConverterModuleWithDefaultDictionary`に同梱されています。利用する辞書を変更する場合は、同リポジトリ側の辞書参照を変更してください。

### さらに詳しく

`docs/`内の[Document](./docs/overview.md)をご覧ください。

不明な点は気軽にIssue等でご質問ください。

## 今後のリリース
* 現在、v3.0.1に向けた作業を行っています。

## azooKeyを支援する
GitHub Sponsorsをご利用ください。

## ライセンス
Copyright (c) 2020-2025 Keita Miwa (ensan).

azooKeyはMIT Licenseでライセンスされています。詳しくは[LICENSE](./LICENSE)をご覧ください。
