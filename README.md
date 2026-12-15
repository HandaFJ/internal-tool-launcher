# 社内ツールランチャー（iOS）

<img width="1170" height="2532" alt="iphone" src="https://github.com/user-attachments/assets/bf645750-40ee-43d6-87e8-53e863bd684b" />

社内のWebツールをスマホから素早く開くためのランチャーアプリです。
URLの追加・削除、JSONからの一括読み込み、長押しドラッグでの並び替えに対応しています。

## 必要な環境

- Mac（macOS）
- Xcode（Mac App Store 等からインストール済み）

## 動かし方（シミュレータで試す場合）

1. このリポジトリをダウンロード（または `git clone`）します。
2. プロジェクトフォルダ内の `.xcodeproj` ファイルをダブルクリックして Xcode で開きます。
3. Xcode 画面上部の再生ボタン（`▶`）の右側にある**実行先（Destination）**をクリックし、**iOS Simulators** の中から `iPhone ...` を選択します。
   - ※ `Any iOS` のまま変わらない場合は、上部メニューの **Product > Destination** からシミュレータを選択するか、**Window > Devices and Simulators** でシミュレータが用意されているか確認してください。
4. 左上の再生ボタン（`▶`）を押すと、シミュレータが起動してアプリが表示されます。

## 自分の iPhone 実機に入れる場合

1. iPhone をケーブルで Mac に接続します。
2. Xcode 左側のプロジェクト名をクリックし、**TARGETS > ターゲット名 > Signing & Capabilities** を開きます。
3. **Signing** の **Team** に、自分の Apple Account（無料の Personal Team でも可）を選択します。
4. **Bundle Identifier** が他の人と重複してエラーになる場合は、`com.example.tool-launcher-自分の名前` のように一意の値に変更します。
5. 上部の実行先で接続した iPhone を選び、再生ボタン（`▶`）を押します。
   - ※ iPhone 側に「信頼されていないデベロッパ」と出た場合は、iPhone の **設定 > 一般 > VPNとデバイス管理** から開発者Appを信頼してください。

## 使い方

- **開く**: タイルをタップすると WebView で開きます（戻る・進む・更新・共有に対応）。
- **並び替える**: タイルを長押ししてドラッグすると順番を入れ替えられます（自動で保存されます）。
- **削除する**: タイルを長押ししてメニューから「削除」を選びます。
- **追加する**: 右上の「＋」からタイトル・URL・アイコンを指定して追加できます。
- **JSONから一括読み込み**: 左上の「JSON読込」から、JSON URL の取得または JSON テキストの貼り付けで一括登録できます。

### JSON フォーマット例

```json
[
  {
    "title": "社内ポータル",
    "urlString": "[https://example.com/portal](https://example.com/portal)",
    "iconName": "globe"
  },
  {
    "title": "日報フォーム",
    "urlString": "[https://example.com/report](https://example.com/report)",
    "iconName": "doc.text"
  }
]
```

※ iconName は SF Symbols の名称を指定できます（省略時は "globe"）。{"tools": [...]} のような形式にも対応しています。

### 注意点

- 社内Webツールにアクセスする際は、社内ネットワークまたは VPN に接続してください。
- ブラウザ側のレイアウトがスマホ幅に最適化されていないページは、表示が崩れたり操作しづらかったりする場合があります。

## Bundle Identifier と署名・認証について

現在プロジェクトには仮の `PRODUCT_BUNDLE_IDENTIFIER`（例: `com.yourname.MyAppLauncher`）が設定されています。

- **余計な認証・署名エラーが出る原因**: このままの識別子で実機向けビルドや署名処理を行うと、Apple Account のログイン・認証ダイアログや、プロビジョニングプロファイル／デバイス登録に関するエラーが出ることがあります。
- **変更方法**:
  1. Xcode 左側のプロジェクトを選択し、**TARGETS > ターゲット名 > Signing & Capabilities** を開きます。
  2. **Bundle Identifier** を `com.あなたの名前または組織名.tool-launcher` のように被らない値に変更します。
  3. 実機に入れる場合は **Team** に自分の Apple Account（無料の Personal Team でも可）を選択します。
- **シミュレータのみで動かす場合**: Mac 上の iOS シミュレータで起動するだけなら、実行先（Destination）に `iPhone ...` を選べば実機用のプロファイル生成や認証なしで動かせます（実行先が `Any iOS` のままになっている場合はシミュレータへ切り替えてください）。
