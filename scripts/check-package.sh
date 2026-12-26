#!/usr/bin/env bash
# pack した tarball を別のディレクトリに入れ、使う側と同じ形で設定を読み込めるかを確かめる。
# files や exports、ビルドの書き損じは、リポジトリの中のファイルを直接見ても気づけず、publish してから表に出るため、tarball で見る
set -euo pipefail

# 呼び出し元の環境に PROJECT があるとデバイスが絞られ、3 つそろうかを見られない
unset PROJECT

repo_dir=$(cd "$(dirname "$0")/.." && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT

# npm pack は prepack でビルドするので、publish と同じ中身になる。
# ビルドのエラーは標準出力に出て、tarball の名前だけを取り出すと消えるので、いったんファイルに受ける
(cd "$repo_dir" && npm pack --loglevel error --pack-destination "$work_dir") > "$work_dir/pack.log" || {
  cat "$work_dir/pack.log" >&2
  exit 1
}
tarball=$(tail -n 1 "$work_dir/pack.log")

# typescript と @types/node は @nagiyu/toolchain が束ねていて、devDependencies に版が無いため、入っている版を node_modules から読む。
# どの peer の版で確かめるときも同じものを使う
tool_deps=$(node -e '
  const path = require("node:path");
  const repo = process.argv[1];
  const version = (n) => require(path.join(repo, "node_modules", n, "package.json")).version;
  console.log(["typescript", "@types/node"].map((n) => `${n}@${version(n)}`).join(" "));
' "$repo_dir")

# 使う側は peer の範囲のどの版を入れていてもよいので、範囲の下限と、範囲内の最新の両方で確かめる
peer_range=$(node -p 'require(process.argv[1]).peerDependencies["@playwright/test"]' "$repo_dir/package.json")
peer_versions=$(npm view "@playwright/test@$peer_range" version --json | node -e '
  const v = [].concat(JSON.parse(require("node:fs").readFileSync(0, "utf8")));
  // npm view の並びは版の番号の順とは限らないので、下限と最新を取る前に並べ直す。
  // 範囲の指定はプレリリースを含まないので、数字の大小だけで比べれば足りる
  v.sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
  console.log([...new Set([v[0], v[v.length - 1]])].join(" "));
')

# --list は webServer を起動せず、ブラウザも要らない
list_projects() {
  # テストは 1 件なので、デバイスごとに 1 行ずつ出る。同じ名前が重なれば 2 行になる
  npx --no-install playwright test --list | sed -nE 's/^ *\[([^]]+)\] .*/\1/p' | sort | tr '\n' ' '
}

# 引数の版の @playwright/test を入れた使う側を作り、設定を読み込めるかを確かめる
check_consumer() {
  # npm install などのエラーには確かめている版が出ないので、どこで落ちても分かるように先に出す
  echo "check: @playwright/test@$1"
  local consumer="$work_dir/consumer-$1"
  mkdir -p "$consumer/tests/e2e"
  cd "$consumer"
  # package.json に type を書かず、CommonJS として読まれる使う側 (Web のサービスと同じ) で確かめる
  npm init -y >/dev/null
  # peerDependencies は使う側が入れるものなので、ここで入れる
  # shellcheck disable=SC2086
  npm install --loglevel error --no-save --no-package-lock --ignore-scripts "$work_dir/$tarball" "@playwright/test@$1" $tool_deps

  cat > playwright.config.ts <<'CONFIG'
import { createPlaywrightConfig } from '@nagiyu/playwright-config';

export default createPlaywrightConfig({
  webServerUrl: 'http://localhost:3000/api/health',
  extraHTTPHeaders: { 'X-Test-Mode': 'true' },
});
CONFIG

  cat > tests/e2e/sample.spec.ts <<'SPEC'
import { test } from '@playwright/test';

test('sample', () => {});
SPEC

  # 型が any に落ちず、配った型で検査されていることを、モノレポ向けで持たないオプションが型エラーになることで見る
  cat > types-check.ts <<'TYPES'
import { createPlaywrightConfig } from '@nagiyu/playwright-config';

// @ts-expect-error workspace はモノレポの中でしか意味を持たないので持たない
createPlaywrightConfig({ workspace: '@nagiyu/sample-web' });
TYPES
  npx --no-install tsc --noEmit --strict --skipLibCheck --module nodenext --moduleResolution nodenext --types node playwright.config.ts types-check.ts

  local projects
  projects=$(list_projects) || {
    echo "::error::@playwright/test@$1 で playwright test --list が失敗した"
    exit 1
  }
  if [ "$projects" != "chromium-desktop chromium-mobile webkit-mobile " ]; then
    echo "::error::@playwright/test@$1 で 3 つのデバイスが読み込まれていない: $projects"
    exit 1
  fi

  projects=$(PROJECT=chromium-mobile list_projects) || {
    echo "::error::@playwright/test@$1 で PROJECT を渡した playwright test --list が失敗した"
    exit 1
  }
  if [ "$projects" != "chromium-mobile " ]; then
    echo "::error::@playwright/test@$1 で PROJECT でデバイスを絞れていない: $projects"
    exit 1
  fi

  echo "ok: @playwright/test@$1"
}

for version in $peer_versions; do
  check_consumer "$version"
done

echo "ok: @nagiyu/playwright-config"
