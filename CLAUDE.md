# CLAUDE.md

## 運用ルール

運用ルール・skill・agent・docs は [nagiyu-platform](https://github.com/nagiyu/nagiyu-platform) にある。
このリポジトリだけでセッションが始まったら、nagiyu-platform を add_repo で足して、その CLAUDE.md を読むこと。

## このリポジトリ固有のこと

- 配る設定の中身 (`src/index.ts`) を変えると、使う側すべての E2E の流れ方が変わる。変えるときは、何が変わるかを PR に書く
- Playwright は `node_modules` の中の `.ts` を読めないので、`prepack` で tsc にかけた `dist/` を配る。`dist/` はコミットしない
- `files`・`exports`・依存・ビルドの設定を変えたら `npm run check:package` で確かめる。pack した tarball を、`@playwright/test` の peer の範囲の下限と範囲内の最新の 2 つの CommonJS の使う側に入れて、型の検査と、`playwright test --list` でデバイスの数と `PROJECT` の絞り込みを見ている
- 配るものの仕様と理由は `docs/package.md` に書く。frontmatter の `sources` のファイルが変わると、`sources_hash` を直すまで PR の検査 (`.github/workflows/docs-sources.yml`) が落ちる。`sources` のファイルを変えたら、文書の本文が今のコードと合っているかを確かめ、push の前に手元で `sources_hash` を計算して書く。計算の仕方は nagiyu-workflows の README の「sources_hash の更新」にある。PR のコメントに出る値は、検査が落ちたときの確かめに使う
