// 前のドメイン（nonet.astlog.dev）: 同じ Worker が答える。/updates/*・/download・/api/* は転送せず、
// ページは LEGACY_PAGES が "redirect" のときだけ正規のドメインへ 301（src/legacy.js）
import assert from "node:assert/strict";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { describe, test } from "node:test";

import { call, fixture, LEGACY_ORIGIN, makeEnv, ORIGIN, SITE_DIR } from "./support.js";

const TOML = readFileSync(join(SITE_DIR, "..", "cloudflare", "wrangler.toml"), "utf8");

function envWithRelease(vars) {
  const env = makeEnv(vars);
  env.UPDATES.put("appcast.xml", fixture("appcast.xml")).put("Nonet-1.2.0.dmg", "dmg").put("Nonet42-41.delta", "delta");
  return env;
}

// Worker に来るページ（run_worker_first の /・/en・/en/・*.html）と、ページの動画
const PAGES = ["/", "/en", "/en/", "/index.html", "/privacy.html", "/en/guide.html", "/buy.html", "/en/404.html", "/no-such-page.html", "/images/demo.mp4"];

describe("前のドメインのページ（LEGACY_PAGES = \"redirect\"）", () => {
  for (const path of PAGES) {
    test(`${path} は正規のドメインの同じパスへ 301`, async () => {
      const env = makeEnv({ LEGACY_PAGES: "redirect" });
      const response = await call(env, path, {}, LEGACY_ORIGIN);
      assert.equal(response.status, 301);
      assert.equal(response.headers.get("location"), `${ORIGIN}${path}`);
      assert.equal(response.headers.get("cache-control"), "public, max-age=86400");
      assert.equal(response.headers.get("x-content-type-options"), "nosniff");
      assert.equal(response.body, null);
      assert.equal(env.ASSETS.requests.length, 0, "アセットを読まない");
    });
  }

  test("query はそのまま付ける（Paddle の Default payment link の ?_ptxn= も）", async () => {
    const env = makeEnv({ LEGACY_PAGES: "redirect" });
    for (const path of ["/buy.html?_ptxn=txn_01aaaaaaaaaaaaaaaaaaaaaaaa", "/en/guide.html?from=app", "/en?ref=app", "/?a=1&b=%E3%81%82"]) {
      const response = await call(env, path, {}, LEGACY_ORIGIN);
      assert.equal(response.headers.get("location"), `${ORIGIN}${path}`, path);
    }
  });

  test("HEAD と POST も 301", async () => {
    for (const method of ["HEAD", "POST"]) {
      const response = await call(makeEnv({ LEGACY_PAGES: "redirect" }), "/privacy.html", { method }, LEGACY_ORIGIN);
      assert.equal(response.status, 301, method);
      assert.equal(response.headers.get("location"), `${ORIGIN}/privacy.html`, method);
    }
  });

  test("パスがどんな形でも、行き先は正規のドメインの中", async () => {
    for (const path of ["//evil.example/x.html", "/%2F%2Fevil.example/x.html", "/@evil.example/x.html", "/..%2F..%2Fx.html"]) {
      const response = await call(makeEnv({ LEGACY_PAGES: "redirect" }), path, {}, LEGACY_ORIGIN);
      assert.equal(response.status, 301, path);
      assert.equal(new URL(response.headers.get("location")).origin, ORIGIN, path);
    }
  });

  test("正規のドメインのページは、この設定でも転送しない", async () => {
    const env = makeEnv({ LEGACY_PAGES: "redirect" });
    for (const path of ["/", "/en/", "/privacy.html"]) {
      const response = await call(env, path);
      assert.equal(response.status, 200, path);
      assert.equal(response.headers.get("location"), null, path);
    }
  });
});

describe("前のドメインのページ（LEGACY_PAGES が \"redirect\" でないとき）", () => {
  for (const vars of [{ LEGACY_PAGES: "serve" }, {}, { LEGACY_PAGES: "" }, { LEGACY_PAGES: "Redirect" }, { LEGACY_PAGES: "true" }]) {
    test(`${JSON.stringify(vars)}: 正規のドメインと同じ中身を返す`, async () => {
      const env = makeEnv(vars);
      for (const path of ["/", "/en/", "/privacy.html"]) {
        const legacy = await call(env, path, {}, LEGACY_ORIGIN);
        const canonical = await call(env, path);
        assert.equal(legacy.status, 200, path);
        assert.equal(legacy.headers.get("location"), null, path);
        assert.equal(await legacy.text(), await canonical.text(), path);
      }
      const moved = await call(env, "/en?ref=app", {}, LEGACY_ORIGIN);
      assert.equal(moved.status, 301);
      assert.equal(moved.headers.get("location"), "/en/?ref=app", "/en は今までどおり同じホストの /en/ へ");
    });
  }
});

describe("前のドメインでも転送しないパス", () => {
  for (const LEGACY_PAGES of ["redirect", "serve"]) {
    test(`appcast・DMG・デルタは正規のドメインと同じ応答（LEGACY_PAGES = "${LEGACY_PAGES}"）`, async () => {
      for (const path of ["/updates/appcast.xml", "/updates/Nonet-1.2.0.dmg", "/updates/Nonet42-41.delta", "/updates/Nonet-9.9.9.dmg", "/updates", "/updates/"]) {
        const legacy = await call(envWithRelease({ LEGACY_PAGES }), path, {}, LEGACY_ORIGIN);
        const canonical = await call(envWithRelease({ LEGACY_PAGES }), path);
        assert.equal(legacy.status, canonical.status, path);
        assert.equal(legacy.headers.get("location"), null, path);
        assert.equal(legacy.headers.get("content-type"), canonical.headers.get("content-type"), path);
        assert.equal(legacy.headers.get("etag"), canonical.headers.get("etag"), path);
        assert.equal(await legacy.text(), await canonical.text(), path);
      }
    });

    test(`Sparkle の更新の確認（条件つきの GET）も 304 で返す（LEGACY_PAGES = "${LEGACY_PAGES}"）`, async () => {
      const env = envWithRelease({ LEGACY_PAGES });
      const first = await call(env, "/updates/appcast.xml", {}, LEGACY_ORIGIN);
      assert.equal(first.status, 200);
      const again = await call(env, "/updates/appcast.xml", { headers: { "if-none-match": first.headers.get("etag") } }, LEGACY_ORIGIN);
      assert.equal(again.status, 304);
    });

    test(`/api/* は licensing.js が答える（LEGACY_PAGES = "${LEGACY_PAGES}"）`, async () => {
      for (const [path, init] of [
        ["/api/paddle/webhook", { method: "POST", body: "{}" }],
        ["/api/license?transaction_id=txn_01aaaaaaaaaaaaaaaaaaaaaaaa", {}],
        ["/api/no-such", {}],
      ]) {
        const legacy = await call(makeEnv({ LEGACY_PAGES }), path, init, LEGACY_ORIGIN);
        const canonical = await call(makeEnv({ LEGACY_PAGES }), path, init);
        assert.equal(legacy.status, canonical.status, path);
        assert.notEqual(legacy.status, 301, path);
        assert.equal(legacy.headers.get("location"), null, path);
      }
    });
  }
});

// --- wrangler.toml: 2つの custom domain と、前のドメインのページを Worker が見られること

function siteHtmlFiles() {
  const files = [];
  const walk = (directory) => {
    for (const name of readdirSync(directory)) {
      const path = join(directory, name);
      if (statSync(path).isDirectory()) {
        walk(path);
      } else if (name.endsWith(".html")) {
        files.push(relative(SITE_DIR, path).split("\\").join("/"));
      }
    }
  };
  walk(SITE_DIR);
  return files.sort();
}

function workerFirstPatterns() {
  const line = /^run_worker_first\s*=\s*\[(.*)\]$/m.exec(TOML);
  assert.ok(line !== null, "wrangler.toml に run_worker_first がありません");
  return [...line[1].matchAll(/"([^"]+)"/g)].map((match) => match[1]);
}

// Cloudflare の静的なルーティングと同じ読み方（* は / もまたぐ。workers-shared の rules-engine の generateGlobOnlyRuleRegExp）
function routesToWorker(pathname) {
  return workerFirstPatterns().some((pattern) => {
    const source = pattern
      .split("*")
      .map((part) => part.replace(/[-/\\^$*+?.()|[\]{}]/g, "\\$&"))
      .join(".*");
    return new RegExp(`^${source}$`).test(pathname);
  });
}

describe("wrangler.toml", () => {
  test("正規のドメインと前のドメインの両方を custom domain にし、正規のほうを先に書く", () => {
    const routes = [...TOML.matchAll(/\{ pattern = "([^"]+)", custom_domain = true \}/g)].map((match) => match[1]);
    assert.deepEqual(routes, [new URL(ORIGIN).host, new URL(LEGACY_ORIGIN).host]);
  });

  test("LEGACY_PAGES は \"serve\" か \"redirect\"", () => {
    const value = /^LEGACY_PAGES = "([^"]*)"$/m.exec(TOML.split(/^\[vars\]$/m)[1])?.[1];
    assert.ok(value === "serve" || value === "redirect", `LEGACY_PAGES = ${value}`);
  });

  test("site/ のページはどれも Worker に来る（前のドメインで 301 にできる）", () => {
    for (const file of siteHtmlFiles()) {
      const path = `/${file}`.replace(/(^|\/)index\.html$/, "$1");
      assert.ok(routesToWorker(path), `${path} が run_worker_first に入っていません`);
      assert.ok(routesToWorker(`/${file}`), `/${file} が run_worker_first に入っていません`);
    }
    assert.ok(routesToWorker("/en"));
  });

  test("CSS・スクリプト・画像・robots.txt・sitemap.xml は Worker を通さない（静的なアセットのまま）", () => {
    for (const path of ["/style.css", "/script.js", "/buy.js", "/favicon.svg", "/apple-touch-icon.png", "/images/og-ja.png", "/robots.txt", "/sitemap.xml"]) {
      assert.equal(routesToWorker(path), false, path);
    }
  });
});
