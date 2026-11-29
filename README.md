# nagiyu-playwright-config

nagiyu の Web のサービスで共通に使う Playwright の E2E の設定を、`@nagiyu/playwright-config` として配る。

中身は次のとおり。

- デバイスは `chromium-desktop`・`chromium-mobile`・`webkit-mobile` の 3 つ。`chromium-mobile` だけ Service Worker をブロックする
- 環境変数 `PROJECT` にデバイスの名前を渡すと、そのデバイスだけを流す
- 環境変数 `CI` があると、リトライを 2 回、ワーカーを 1 本にし、タイムアウトを延ばす。webServer は `npm run start` で起動し、既に立っているサーバーを使わない。`CI` が無いときは `npm run dev` で起動し、既に立っているサーバーがあればそれを使う
- `baseURL` は環境変数 `BASE_URL` (無ければ `http://localhost:3000`)
- レポートは html (`playwright-report`)・json (`test-results/results.json`)・list

## 使い方

```sh
npm install --save-dev @nagiyu/playwright-config @playwright/test
```

```ts
// playwright.config.ts
import { createPlaywrightConfig } from '@nagiyu/playwright-config';

export default createPlaywrightConfig({
  webServerUrl: 'http://localhost:3000/api/health',
});
```

渡せるオプションは次のとおり。どれも省略できる。

| オプション | 内容 | 既定 |
|---|---|---|
| `testDir` | テストのディレクトリ | `./tests/e2e` |
| `webServerUrl` | webServer の起動を待つときに叩く URL | `http://localhost:3000` |
| `webServerEnv` | webServer のプロセスへ渡す追加の環境変数 | なし |
| `webServerTimeout` | webServer の起動を待つ上限 (ms) | 2 分 |
| `extraHTTPHeaders` | `use.extraHTTPHeaders` に足すヘッダ | なし |

webServer は、`playwright.config.ts` のあるディレクトリで `npm run dev` / `npm run start` を実行して起動する。`.env.test` などを読むときは、使う側で dotenv を呼んでから `createPlaywrightConfig` を呼ぶ。

運用ルール・skill・agent・docs の正本は [nagiyu-platform](https://github.com/nagiyu/nagiyu-platform) にある。

## ブランチとリリース

- 既定のブランチは `develop`。作業ブランチから `develop` へ PR で入れる
- リリースするときは、`develop` から `release/vX.Y.Z` を切って `package.json` の `version` を上げ (`npm version X.Y.Z --no-git-tag-version` で `package-lock.json` もそろう)、`master` へ PR を出す
- `master` に入ると、その版が未公開なら npmjs.com へ publish される。公開済みなら何もしない
- 依存には、ほかのパッケージの公開済みの版だけを使う
- 考え方は nagiyu-platform の [ブランチの規約](https://github.com/nagiyu/nagiyu-platform/blob/develop/docs/platform/rules/branching.md) と同じ

## ライセンス

MIT と Apache-2.0 のどちらかを選んで使える (`MIT OR Apache-2.0`)。

- [MIT License](./MIT_LICENSE)
- [Apache License 2.0](./Apache_LICENSE)
