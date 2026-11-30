---
sources:
  - package.json
  - src/index.ts
  - tsconfig.json
sources_hash: 0000000000000000000000000000000000000000000000000000000000000000
---

# 配るものと、その約束

Web のサービスの Playwright の E2E の設定を組み立てる関数 `createPlaywrightConfig` を配る。デバイスの構成と、CI とローカルで変える実行時の既定値を、この関数が決める。

## 配るもの

入口は `.` だけで、`createPlaywrightConfig` と、その引数の型 `CreatePlaywrightConfigOptions` を出す。中身は `src/index.ts` を tsc にかけた ESM の JS と型定義 (`dist/`) で、`prepack` で作る。

`createPlaywrightConfig(options)` は、呼んだ時点の環境変数を読んで、Playwright の設定のオブジェクトを返す。決めるものは次のとおり。

| 決めるもの | 内容 |
|---|---|
| デバイス | `chromium-desktop` (Desktop Chrome、1920×1080)・`chromium-mobile` (Pixel 5、393×851、Service Worker をブロック)・`webkit-mobile` (iPhone 12、390×844) の 3 つ |
| デバイスの絞り込み | 環境変数 `PROJECT` があれば、その名前のデバイスだけを残す |
| CI での切り替え | 環境変数 `CI` があれば、リトライを 2 回、ワーカーを 1 本にし、`test.only` を禁止し、テストと expect と操作のタイムアウトを延ばす |
| webServer | `CI` があれば `npm run start`、無ければ `npm run dev` を、設定ファイルのあるディレクトリで実行する。既に立っているサーバーを使うのは `CI` が無いときだけ |
| 接続先 | `baseURL` は環境変数 `BASE_URL`、無ければ `http://localhost:3000` |
| 失敗の記録 | trace は最初のリトライで、スクリーンショットは失敗時に、動画は失敗したものだけ残す |
| レポート | html (`playwright-report`)・json (`test-results/results.json`)・list |
| 並列 | ファイルの中のテストも並列に流す (`fullyParallel`) |

引数で変えられるのは、テストのディレクトリ、webServer の起動を待つ URL・追加の環境変数・待つ上限、`extraHTTPHeaders` だけで、どれも省略できる。

## 使う側が当てにしてよいこと

### 版の上げ方

使う側は、自分で版を上げるまで変更の影響を受けない。そのうえで、上げたときに何が起きうるかを版で知らせる。0.x の間は次のとおりにする。0.x の `^` の範囲はマイナーを越えないので、落ちうる変更をマイナーにすれば、使う側の `npm update` では入らない。

| 変更 | 上げ方 |
|---|---|
| 使う側で今通っているテストが落ちうる、または挙動が変わるもの (既定値を変える、デバイスを足す・外す、引数を外す、上の表の決めごとを変える) | マイナー |
| そうでないもの (引数を足す、文書だけを直す) | パッチ |

入口のパス (`.`) は変えない。

### 頼ってよい決めごと

上の表の決めごとはどれもマイナーで変わりうるが、次のものは使う側やその CI が名前や場所で頼っているので、特に変えないようにする。

- デバイスの名前 (`chromium-desktop`・`chromium-mobile`・`webkit-mobile`)。CI が `PROJECT` に渡し、テストが名前で分岐することがある
- 環境変数の名前 (`CI`・`PROJECT`・`BASE_URL`)
- webServer を `npm run start` / `npm run dev` で起動すること。使う側は、この 2 つのスクリプトを持っていればよい
- `CI` があるときにワーカーが 1 本であること。データを共有するテストのファイルどうしの安全は、これに頼っている
- レポートの出力先。CI がこの場所からレポートを拾う
- 引数がすべて省略できること

返すのはただのオブジェクトなので、使う側は広げて上書きしてよい。ただし、上書きした部分はこの約束の外になる。

## 理由

### 設定を、値ではなく関数で配る

`CI` と `PROJECT` は、設定を読み込む時点の環境で決まる。値で配ると、import した時点で決まってしまい、使う側ごとの引数 (webServer の URL や環境変数) とも混ぜにくい。関数にして、呼んだ時点で環境変数を読み、引数と合わせて組み立てる。

### `@playwright/test` は peerDependencies にする

使う側のテストと設定は、同じ `@playwright/test` を使わないと動かない。`devices` の中身も、使う側が入れた版のものを使う。依存に持つと、版が食い違ったときに 2 つ入りうる。

### TypeScript で書き、JS にして配る

使う側の `playwright.config.ts` は TypeScript で、型が要る。一方、Playwright は `node_modules` の中の `.ts` を読めない (`ERR_UNSUPPORTED_NODE_MODULES_TYPE_STRIPPING`)。そのため、TypeScript で書いて `prepack` で JS と型定義にする。手で JS と型定義を書く案もあったが、型を 2 か所で持つことになるので採らなかった。

ESM だけで出す。CommonJS の使う側からは、Node の `require(esm)` で読める。

### モノレポ向けの引数を持たない

元にした nagiyu-platform の共通設定には、npm workspaces のワークスペースを指定して起動する引数と、起動のディレクトリを変える引数があった。どちらもモノレポの中でしか意味を持たず、リポジトリを分けた先では要らないので持たない。webServer は、設定ファイルのあるディレクトリでスクリプトを実行する。

### `.env` の読み込みは、使う側に残す

読むファイルの名前や置き場所は、サービスごとに違う。この関数は環境変数を読むだけにして、ファイルからの読み込みは、使う側が関数を呼ぶ前に済ませる。

### CI では `next start` を使う

CI では本番ビルド済みの成果物に対して起動し、開発サーバーの HMR や、その場のコンパイル、React StrictMode の二重の発火による揺れを避ける。ローカルは開発のしやすさのため、開発サーバーで起動する。
