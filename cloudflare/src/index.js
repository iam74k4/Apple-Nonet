// nonet.opushall.dev（と前のドメイン nonet.astlog.dev）の Worker の入口。
// ここに来るのは wrangler.toml の run_worker_first に書いたパスだけで、ほかは静的なアセット（../site）が直に返す。
// 全体の作りは docs/hosting.md。

import { handleDownload } from "./download.js";
import { withoutBodyFor } from "./http.js";
import { legacyRedirect } from "./legacy.js";
import { handleLicensing, isLicensingPath } from "./licensing.js";
import { isMediaPath, serveMedia } from "./media.js";
import { isDirectoryIndex, redirectToDirectory, serveDirectoryIndex } from "./site.js";
import { handleUpdates } from "./updates.js";

export default {
  async fetch(request, env) {
    // 前のドメインのページを正規のドメインへ送る（設定しだい。/updates/*・/download・/api/* は送らない。src/legacy.js）
    const moved = legacyRedirect(request, env);
    if (moved !== null) {
      return moved;
    }
    const { pathname } = new URL(request.url);
    if (pathname === "/updates" || pathname.startsWith("/updates/")) {
      return withoutBodyFor(request, await handleUpdates(request, env, pathname));
    }
    // ライセンスキーを届ける（Paddle の通知と購入のページ）。設定が無ければ 503（src/licensing.js）
    if (isLicensingPath(pathname)) {
      return handleLicensing(request, env, pathname);
    }
    if (pathname === "/download") {
      return withoutBodyFor(request, await handleDownload(request, env));
    }
    if (pathname === "/en") {
      return redirectToDirectory(request, pathname);
    }
    if (isDirectoryIndex(pathname)) {
      return serveDirectoryIndex(request, env, pathname);
    }
    // ページの動画は Range に答える（Safari が 206 を要る。src/media.js）
    if (isMediaPath(pathname)) {
      return serveMedia(request, env);
    }
    // ページ（/privacy.html など。run_worker_first の /*.html）と、run_worker_first を変えてここに来るパスが増えたとき。
    // アセットの決まり（html_handling・404.html）と site/_headers のヘッダは、ASSETS のバインディングを通しても効く
    return env.ASSETS.fetch(request);
  },
};
