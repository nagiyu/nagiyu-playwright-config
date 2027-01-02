# nagiyu-playwright-config

nagiyu の Web のサービスで共通に使う Playwright の E2E の設定を、`@nagiyu/playwright-config` として配る。

何を決めていて、使う側が何を当てにしてよいか、なぜその形かは [配るものと、その約束](./docs/package.md) にある。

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

webServer は、`playwright.config.ts` のあるディレクトリで `npm run dev` / `npm run start` を実行して起動する。`.env.test` などを読むときは、使う側で dotenv を呼んでから `createPlaywrightConfig` を呼ぶ。

運用ルール・skill・agent・docs の正本は [nagiyu-platform](https://github.com/nagiyu/nagiyu-platform) にある。

## docs のサイト

`docs/` の文書を、VitePress のサイト (`docs-site/`) で、このリポジトリの GitHub Pages に公開する。公開先は `https://nagiyu.github.io/nagiyu-playwright-config/`。

- PR では、`.github/workflows/check.yml` の `docs-site` ジョブが、サイトの lint・整形・テスト・型・ビルドを確かめる。文書が `docs/layout.json` の配置に当たらないと、ビルドが落ちる
- `develop` への push で、`.github/workflows/docs-pages-deploy.yml` が公開する
- `docs-site/` は、ルートとは別の npm プロジェクトである。サイトの依存を、配るパッケージの依存と lockfile に混ぜないためである
- 手元で見るときは、`docs-site/` で `npm ci` と `npm run dev` を実行する

## ブランチとリリース

ブランチの扱いとリリースの流れは、nagiyu-platform の [仕事の進め方](https://github.com/nagiyu/nagiyu-platform/blob/develop/docs/platform/rules/how-we-work.md) と [ブランチの規約](https://github.com/nagiyu/nagiyu-platform/blob/develop/docs/platform/rules/branching.md) に従う。このリポジトリに固有のことは次のとおり。

- 既定のブランチは `develop`
- 版は `package.json` の `version` に持つ。リリースのときに、`release` に向けた PR で上げる (`npm version X.Y.Z --no-git-tag-version` で `package-lock.json` もそろう)
- `master` に入ると、その版が未公開なら npmjs.com へ publish される。公開済みなら何もしない
- dev 環境へデプロイする資材を持たないので、dev のロックは使わない

## ライセンス

MIT と Apache-2.0 のどちらかを選んで使える (`MIT OR Apache-2.0`)。

- [MIT License](./MIT_LICENSE)
- [Apache License 2.0](./Apache_LICENSE)
