/* TOEIC Practice — download guide logic
   - device detection with manual override (persisted in localStorage)
   - latest APK info from the public GitHub releases API
   - self-QR for the desktop → phone handoff */

(function () {
  "use strict";

  var GITHUB_REPO = "minhduc074/toeic-lerning";
  var RELEASES_PAGE = "https://github.com/" + GITHUB_REPO + "/releases/latest";
  var RELEASES_API =
    "https://api.github.com/repos/" + GITHUB_REPO + "/releases/latest";
  var STORAGE_KEY = "toeic.guide.platform";

  var config = window.GUIDE_CONFIG || {};
  var webAppUrl = typeof config.webAppUrl === "string" ? config.webAppUrl : null;

  /* ── Device detection ─────────────────────────────────── */

  function detectPlatform() {
    var ua = navigator.userAgent || "";
    if (/android/i.test(ua)) return "android";
    if (/iphone|ipod/i.test(ua)) return "ios";
    // iPadOS reports as Macintosh but has touch.
    if (
      /ipad/i.test(ua) ||
      (/macintosh/i.test(ua) && navigator.maxTouchPoints > 1)
    ) {
      return "ios";
    }
    return "desktop";
  }

  var PLATFORM_LABELS = {
    android: "Android",
    ios: "iPhone / iPad",
    desktop: "Máy tính",
  };

  var detected = detectPlatform();
  var saved = null;
  try {
    saved = localStorage.getItem(STORAGE_KEY);
  } catch (_) {
    /* private mode etc. — detection still works */
  }
  var active =
    saved && PLATFORM_LABELS[saved] ? saved : detected;

  /* ── Tabs ─────────────────────────────────────────────── */

  var tabs = Array.prototype.slice.call(
    document.querySelectorAll(".tab")
  );
  var glider = document.getElementById("tab-glider");
  var detectLabel = document.getElementById("detect-label");
  var ORDER = ["android", "ios", "desktop"];

  function selectPlatform(platform, persist) {
    active = platform;
    if (persist) {
      try {
        localStorage.setItem(STORAGE_KEY, platform);
      } catch (_) {}
    }
    var index = ORDER.indexOf(platform);
    glider.style.transform = "translateX(" + index * 100 + "%)";
    tabs.forEach(function (tab) {
      var on = tab.dataset.platform === platform;
      tab.setAttribute("aria-selected", on ? "true" : "false");
    });
    ORDER.forEach(function (p) {
      document.getElementById("panel-" + p).hidden = p !== platform;
    });
    detectLabel.textContent = PLATFORM_LABELS[platform];
    if (platform === "desktop") renderQr();
  }

  tabs.forEach(function (tab) {
    tab.addEventListener("click", function () {
      selectPlatform(tab.dataset.platform, true);
    });
  });

  selectPlatform(active, false);

  /* ── Web app links (injected config) ──────────────────── */

  Array.prototype.forEach.call(
    document.querySelectorAll(".webapp-link"),
    function (link) {
      if (webAppUrl) {
        link.href = webAppUrl;
      } else {
        link.classList.add("is-disabled");
        link.removeAttribute("href");
        link.title = "Thiếu cấu hình — triển khai chưa hoàn tất";
      }
    }
  );

  /* ── Latest release info from GitHub ──────────────────── */

  var apkCta = document.getElementById("apk-cta");
  var apkVersion = document.getElementById("apk-version");
  var footerVersion = document.getElementById("footer-version");

  function formatSize(bytes) {
    var mb = bytes / (1024 * 1024);
    return (mb >= 10 ? Math.round(mb) : mb.toFixed(1)) + " MB";
  }

  fetch(RELEASES_API)
    .then(function (res) {
      if (!res.ok) throw new Error("GitHub API " + res.status);
      return res.json();
    })
    .then(function (release) {
      var tag = release.tag_name || "";
      var asset = (release.assets || []).filter(function (a) {
        return /\.apk$/i.test(a.name || "");
      })[0];
      if (asset) {
        apkCta.href = asset.browser_download_url;
        apkVersion.textContent =
          tag.replace(/^v/, "v") + " · " + formatSize(asset.size) + " · miễn phí";
      } else {
        apkVersion.textContent = tag + " · miễn phí";
      }
      if (tag) {
        footerVersion.textContent =
          "TOEIC Practice " + tag + " · Blue Study";
      }
    })
    .catch(function () {
      // Offline or rate-limited: CTA already points at the releases page.
    });

  /* ── Self QR (desktop handoff) ────────────────────────── */

  var qrRendered = false;

  function renderQr() {
    if (qrRendered || typeof qrcode !== "function") return;
    qrRendered = true;
    var canvas = document.getElementById("qr-canvas");
    if (!canvas) return;
    try {
      var qr = qrcode(0, "M");
      qr.addData(window.location.href.split(/[?#]/)[0]);
      qr.make();
      var count = qr.getModuleCount();
      var quiet = 2; // narrow quiet zone — the white frame adds more
      var total = count + quiet * 2;
      var scale = Math.floor(canvas.width / total);
      var size = scale * total;
      var offset = Math.floor((canvas.width - size) / 2);
      var ctx = canvas.getContext("2d");
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      ctx.fillStyle = "#10203a";
      for (var row = 0; row < count; row++) {
        for (var col = 0; col < count; col++) {
          if (qr.isDark(row, col)) {
            ctx.fillRect(
              offset + (col + quiet) * scale,
              offset + (row + quiet) * scale,
              scale,
              scale
            );
          }
        }
      }
    } catch (_) {
      // QR is a convenience — the page works fine without it.
    }
  }
})();
