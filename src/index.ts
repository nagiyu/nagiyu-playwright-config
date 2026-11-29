import { defineConfig, devices, type PlaywrightTestConfig, type Project } from '@playwright/test';

export interface CreatePlaywrightConfigOptions {
  /** テストのディレクトリ (既定は `./tests/e2e`) */
  testDir?: string;
  /** webServer の起動を待つときに叩く URL (既定は `http://localhost:3000`) */
  webServerUrl?: string;
  /** webServer のプロセスへ渡す追加の環境変数 */
  webServerEnv?: Record<string, string>;
  /** webServer の起動を待つ上限 (ms。既定は 2 分) */
  webServerTimeout?: number;
  /** `use.extraHTTPHeaders` に足すヘッダ */
  extraHTTPHeaders?: Record<string, string>;
}

/**
 * Web のサービスの E2E の共通設定を作る。
 *
 * デバイスは `chromium-desktop`・`chromium-mobile`・`webkit-mobile` の 3 つで、
 * 環境変数 `PROJECT` にプロジェクト名を渡すと、そのデバイスだけに絞る。
 * 環境変数 `CI` があると、リトライ・ワーカー数・タイムアウトを CI 向けにする。
 */
export function createPlaywrightConfig(
  options: CreatePlaywrightConfigOptions = {},
): PlaywrightTestConfig {
  const isCI = !!process.env.CI;
  const {
    testDir = './tests/e2e',
    webServerUrl = 'http://localhost:3000',
    webServerEnv,
    webServerTimeout = 2 * 60 * 1000,
    extraHTTPHeaders,
  } = options;

  // CI では本番ビルド済みの output に対して `next start` を使い、HMR / JIT compile /
  // React StrictMode の二重発火による flaky を抑止する。ローカルは開発体験のため `next dev`。
  const webServerCommand = isCI ? 'npm run start' : 'npm run dev';

  const projects: Project[] = [
    {
      name: 'chromium-desktop',
      use: {
        ...devices['Desktop Chrome'],
        viewport: { width: 1920, height: 1080 },
        deviceScaleFactor: 1,
      },
    },
    {
      name: 'chromium-mobile',
      use: {
        ...devices['Pixel 5'],
        viewport: { width: 393, height: 851 },
        deviceScaleFactor: 2.75,
        serviceWorkers: 'block',
      },
    },
    {
      name: 'webkit-mobile',
      use: {
        ...devices['iPhone 12'],
        viewport: { width: 390, height: 844 },
        deviceScaleFactor: 3,
      },
    },
  ];
  const projectFilter = process.env.PROJECT;

  return defineConfig({
    testDir,
    fullyParallel: true,
    forbidOnly: isCI,
    retries: isCI ? 2 : 0,
    workers: isCI ? 1 : undefined,
    // CI のリソース変動を吸収するため、テスト全体のタイムアウトと expect の auto-retry を延長する。
    timeout: isCI ? 60 * 1000 : 30 * 1000,
    expect: {
      timeout: isCI ? 15 * 1000 : 5 * 1000,
    },
    reporter: [
      ['html', { outputFolder: 'playwright-report' }],
      ['json', { outputFile: 'test-results/results.json' }],
      ['list'],
    ],
    use: {
      baseURL: process.env.BASE_URL || 'http://localhost:3000',
      trace: 'on-first-retry',
      screenshot: 'only-on-failure',
      video: 'retain-on-failure',
      actionTimeout: isCI ? 15 * 1000 : 0,
      navigationTimeout: 30 * 1000,
      ...(extraHTTPHeaders ? { extraHTTPHeaders } : {}),
    },
    projects: projectFilter ? projects.filter((p) => p.name === projectFilter) : projects,
    webServer: {
      command: webServerCommand,
      url: webServerUrl,
      reuseExistingServer: !isCI,
      timeout: webServerTimeout,
      ...(webServerEnv ? { env: webServerEnv } : {}),
    },
  });
}
