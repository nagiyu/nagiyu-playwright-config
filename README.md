# nagiyu-playwright-config

nagiyu の Web のサービスで共通に使う Playwright の E2E の設定を、`@nagiyu/playwright-config` として配る。

何を決めていて、使う側が何を当てにしてよいか、なぜその形かは [配るものと、その約束](./docs/package.md) にある。

## 使い方

```sh
npm install --save-dev @nagiyu/playwright-config "@playwright/test@$(npm view @nagiyu/playwright-config 'peerDependencies.@playwright/test')"
```

`@playwright/test` の版を指定しないと、このパッケージの peer の範囲の外の最新が選ばれることがある。そのときは、`npm install` が `ERESOLVE` で止まるか、警告だけで通って、あとの `npm ci` が止まる。そのため、範囲を npm から読んで渡す。

```ts
// playwright.config.ts
import { createPlaywrightConfig } from '@nagiyu/playwright-config';

export default createPlaywrightConfig({
  webServerUrl: 'http://localhost:3000/api/health',
});
```

webServer は、`playwright.config.ts` のあるディレクトリで `npm run dev` / `npm run start` を実行して起動する。`.env.test` などを読むときは、使う側で dotenv を呼んでから `createPlaywrightConfig` を呼ぶ。

運用ルール・skill・agent・docs の正本は [nagiyu-platform](https://github.com/nagiyu/nagiyu-platform) にある。

## docs のサイト

`docs/` の文書を、VitePress のサイト (`docs-site/`) で、このリポジトリの GitHub Pages に公開する。公開先は `https://nagiyu.github.io/nagiyu-playwright-config/`。

- PR では、`.github/workflows/check.yml` の `docs-site` ジョブが、サイトの lint・整形・テスト・型・ビルドを確かめる。文書が `docs/layout.json` の配置に当たらないと、ビルドが落ちる
- `develop` への push で、`.github/workflows/docs-pages-deploy.yml` が公開する
- `docs-site/` は、ルートとは別の npm プロジェクトである。サイトの依存を、配るパッケージの依存と lockfile に混ぜないためである
- 手元で見るときは、`docs-site/` で `npm ci` と `npm run dev` を実行する

## ブランチとリリース

- 既定のブランチは `develop`
- 配るもの (npm に出すパッケージの中身・依存・設定) を変える変更は、Issue のマイルストーンの版の `integration/vX.Y.Z` へ PR で入れる。その版の integration が無ければ、`develop` から作る。配るものを変えない変更 (docs、運用ルールなど) は、作業ブランチから `develop` へ PR で入れる
- 版は `package.json` の `version` に持つ。リリースするときは、`integration/vX.Y.Z` の上で版を上げ (`npm version X.Y.Z --no-git-tag-version` で `package-lock.json` もそろう)、`integration/vX.Y.Z` から `develop` へ、`develop` から `master` へ、PR で出す。`release/vX.Y.Z` は使わない
- `master` に入ると、その版が未公開なら npmjs.com へ publish される。公開済みなら何もしない
- dev 環境へデプロイする資材を持たないので、dev のロックは使わない
- 依存には、ほかのパッケージの公開済みの版だけを使う
- 考え方と進め方は nagiyu-platform の [ブランチの規約](https://github.com/nagiyu/nagiyu-platform/blob/develop/docs/platform/rules/branching.md) と [リリースの規約](https://github.com/nagiyu/nagiyu-platform/blob/develop/docs/platform/rules/release.md) にある

## ライセンス

MIT と Apache-2.0 のどちらかを選んで使える (`MIT OR Apache-2.0`)。

- [MIT License](./MIT_LICENSE)
- [Apache License 2.0](./Apache_LICENSE)
