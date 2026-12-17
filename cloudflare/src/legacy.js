// 前のドメイン（nonet.astlog.dev）に来た要求の扱い。custom domain は外さず、この Worker が答える（wrangler.toml の routes）。
//
// - /updates/*・/download・/api/* は、転送せずに正規のドメインと同じように答える。配布済みのアプリ（1.0.x）の Sparkle は
//   前のドメインの appcast を見に来て（アプリに焼き込み）、Paddle の通知は前のドメインの /api/paddle/webhook に POST で届く
//   （Paddle の設定）。301 にすると、転送をたどるかは送り手しだいになり（POST は転送で GET に変わることもある）、
//   通知と更新の確認がこちらの外の振る舞いに頼ることになる
// - ページ（Worker に来るのは run_worker_first の /・/en・/en/・*.html と /images/*.mp4）は、LEGACY_PAGES が "redirect" の
//   ときだけ、同じパスと query のまま正規のドメインへ 301。ほかの値なら今までどおり返す（ページの canonical は正規のドメイン）。
//   Paddle の購入画面はドメインごとの承認が要り、承認の前に購入のページを移すと買えなくなるので、切り替えを設定に置く
// - CSS・画像などは Worker を通らないので、前のドメインでもそのまま返る（ページが移れば、読みに来るのは正規のドメイン）

import { FILE_SECURITY_HEADERS, LEGACY_ORIGIN, UPDATES_ORIGIN } from "./http.js";
import { isLicensingPath } from "./licensing.js";

const LEGACY_HOST = new URL(LEGACY_ORIGIN).host;

// 前のドメインでも転送しないパス（index.js が答えるパスのうち、ページではないもの）
export function keepsLegacyHost(pathname) {
  return pathname === "/updates" || pathname.startsWith("/updates/") || pathname === "/download" || isLicensingPath(pathname);
}

// 前のドメインのページで、正規のドメインへ送るものなら、その 301 を返す。送らないなら null
export function legacyRedirect(request, env) {
  const url = new URL(request.url);
  if (url.host !== LEGACY_HOST || env.LEGACY_PAGES !== "redirect" || keepsLegacyHost(url.pathname)) {
    return null;
  }
  return new Response(null, {
    status: 301,
    headers: {
      ...FILE_SECURITY_HEADERS,
      // pathname はいつも / で始まるので、行き先のホストは変わらない（//evil.example のようなパスでも正規のドメインの中）
      location: `${UPDATES_ORIGIN}${url.pathname}${url.search}`,
      // /en の 301 と同じ。間違えて切り替えたときに、ブラウザに長く残さない
      "cache-control": "public, max-age=86400",
    },
  });
}
