---
sources:
  - package.json
  - src/index.ts
  - tsconfig.json
sources_hash: eaa456b2150c57d1352fde16aeffdd3ac9dc02bd71e2581f40725d50afc8d1d6
---

# 配るものと、その約束

Web のサービスの Playwright の E2E の設定を組み立てる関数 `createPlaywrightConfig` を配る。デバイスの構成と、CI とローカルで変える実行時の既定値を、この関数が決める。

## 配るもの

入口は `.` だけで、`createPlaywrightConfig` と、その引数の型 `CreatePlaywrightConfigOptions` を出す。中身は `src/index.ts` を tsc にかけた ESM の JS と型定義 (`dist/`) で、`prepack` で作る。

`createPlaywrightConfig(options)` は、呼んだ時点の環境変数を読んで、Playwright の設定のオブジェクトを返す。使う側の書き方や結果が変わる選択は次のとおり。

- デバイスは `chromium-desktop`・`chromium-mobile`・`webkit-mobile` の 3 つで、Service Worker をブロックするのは `chromium-mobile` だけ。環境変数 `PROJECT` にデバイスの名前を渡すと、そのデバイスだけを流す
- 環境変数 `CI` があると、リトライし、ワーカーを 1 本にし、`test.only` を禁止し、タイムアウトを延ばす
- webServer は、設定ファイルのあるディレクトリで、`CI` があれば `npm run start`、無ければ `npm run dev` を実行して起動する。既に立っているサーバーを使うのは `CI` が無いときだけ
- 接続先は環境変数 `BASE_URL` で変えられ、無ければ `http://localhost:3000`
- レポートは `playwright-report` (html) と `test-results/results.json` (json) に出す
- ファイルの中のテストも並列に流す

引数で変えられるのは、テストのディレクトリ、webServer の起動を待つ URL・追加の環境変数・待つ上限、`extraHTTPHeaders` で、どれも省略できる。

## 使う側が当てにしてよいこと

### 版の上げ方

使う側は、自分で版を上げるまで変更の影響を受けない。そのうえで、上げたときに何が起きうるかを版で知らせる。0.x の間は次のとおりにする。0.x の `^` の範囲はマイナーを越えないので、落ちうる変更をマイナーにすれば、使う側の `npm update` では入らない。

| 変更 | 上げ方 |
|---|---|
| 使う側で今通っているテストが落ちうる、または挙動が変わるもの (既定値を変える、デバイスを足す・外す、引数を外す、上の選択を変える) | マイナー |
| そうでないもの (引数を足す、文書だけを直す) | パッチ |

入口のパス (`.`) は変えない。

### 頼ってよい決めごと

上の選択はどれもマイナーで変わりうるが、次のものは使う側やその CI が名前や場所で頼っているので、特に変えないようにする。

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

peer の範囲は、下限を持ち、上は `@nagiyu/toolchain` の最新が固定する `@playwright/test` の版までにする。`@nagiyu/toolchain` を入れた使う側は、その版のほかを入れられない (`npm install` が `ERESOLVE` で止まる) ので、版 1 つに絞ると、使う側は `@nagiyu/toolchain` とこのパッケージを同時にしか上げられない。範囲にしておけば、`@nagiyu/toolchain` が `@playwright/test` を上げても、使う側はどちらを先に上げてもよい。範囲で動くことは、`npm run check:package` が範囲の下限と範囲内の最新の両方で確かめる。

`@nagiyu/toolchain` が新しい `@playwright/test` を固定したら、範囲の上を広げる。上を広げるだけで下限を変えない変更は、使う側で今通っているものを落とさないので、パッチで出す。下限を上げるのは、使う側で今通っているものが落ちうる変更なので、マイナーで出す。

### TypeScript で書き、JS にして配る

使う側の `playwright.config.ts` は TypeScript で、型が要る。一方、Playwright は `node_modules` の中の `.ts` を読めない (`ERR_UNSUPPORTED_NODE_MODULES_TYPE_STRIPPING`)。そのため、TypeScript で書いて `prepack` で JS と型定義にする。JS と型定義を手で書く案は、型を 2 か所で持つことになるので採らない。

ESM だけで出す。CommonJS の使う側からは、Node の `require(esm)` で読める。

### モノレポ向けの引数を持たない

npm workspaces のワークスペースを指定して起動する引数や、起動のディレクトリを変える引数は持たない。どちらもモノレポの中でしか意味を持たない。使う側は、設定ファイルのあるディレクトリに `start` と `dev` のスクリプトを持っていればよい。

### `.env` の読み込みは、使う側に残す

読むファイルの名前や置き場所は、サービスごとに違う。この関数は環境変数を読むだけにして、ファイルからの読み込みは、使う側が関数を呼ぶ前に済ませる。

### CI では `next start` を使う

CI では本番ビルド済みの成果物に対して起動し、開発サーバーの HMR や、その場のコンパイル、React StrictMode の二重の発火による揺れを避ける。ローカルは開発のしやすさのため、開発サーバーで起動する。
