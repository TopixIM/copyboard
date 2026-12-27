import { renderSVG } from "uqr";

const QR_STYLE_ID = "topix-qr-login-style";
const QR_MODAL_ID = "topix-qr-login-modal";
const QR_TOKEN_TTL_FALLBACK_MS = 120000;

function ensureStyles() {
  if (document.getElementById(QR_STYLE_ID)) return;
  const style = document.createElement("style");
  style.id = QR_STYLE_ID;
  style.textContent = `
    .topix-qr-backdrop {
      position: fixed;
      inset: 0;
      z-index: 9999;
      background: rgba(31, 27, 19, 0.56);
      backdrop-filter: blur(6px);
      -webkit-backdrop-filter: blur(6px);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 16px;
    }
    .topix-qr-dialog {
      width: 100%;
      max-width: 380px;
      background: var(--md-surface-container-low, #ffffff);
      color: var(--md-on-surface, #1f1b13);
      border: 1px solid var(--md-outline-variant, rgba(66, 52, 20, 0.12));
      border-radius: 24px;
      padding: 22px 20px 18px;
      box-shadow: 0 12px 36px rgba(31, 27, 19, 0.22);
      display: flex;
      flex-direction: column;
      gap: 14px;
      text-align: center;
    }
    .topix-qr-title {
      margin: 0;
      font-size: 17px;
      font-weight: 700;
    }
    .topix-qr-sub {
      margin: 0;
      font-size: 13px;
      color: var(--md-on-surface-variant, #615847);
      line-height: 1.5;
    }
    .topix-qr-box {
      width: 232px;
      height: 232px;
      margin: 2px auto;
      padding: 12px;
      border-radius: 16px;
      background: #ffffff;
      border: 1px solid var(--md-outline-variant, rgba(66, 52, 20, 0.12));
      display: flex;
      align-items: center;
      justify-content: center;
      position: relative;
      overflow: hidden;
    }
    .topix-qr-box svg {
      width: 100%;
      height: 100%;
      display: block;
    }
    .topix-qr-expired {
      opacity: 0.24;
      filter: blur(2px);
    }
    .topix-qr-video-wrap {
      width: 100%;
      aspect-ratio: 1 / 1;
      max-height: 300px;
      border-radius: 16px;
      background: #14120e;
      overflow: hidden;
      position: relative;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .topix-qr-video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      display: block;
    }
    .topix-qr-frame {
      position: absolute;
      width: 64%;
      height: 64%;
      border: 2px solid rgba(253, 236, 186, 0.9);
      border-radius: 14px;
      box-shadow: 0 0 0 9999px rgba(0, 0, 0, 0.34);
      pointer-events: none;
    }
    .topix-qr-status {
      font-size: 13px;
      font-weight: 600;
      color: var(--md-primary, #b8820a);
      min-height: 20px;
    }
    .topix-qr-error {
      font-size: 13px;
      color: var(--md-danger, #c62828);
      background: var(--md-danger-container, #ffdad6);
      padding: 10px 12px;
      border-radius: 12px;
      line-height: 1.5;
      text-align: left;
    }
    .topix-qr-actions {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 10px;
      flex-wrap: wrap;
    }
    .topix-qr-toast {
      position: fixed;
      top: 16px;
      left: 50%;
      transform: translateX(-50%);
      z-index: 10000;
      padding: 10px 16px;
      border-radius: 999px;
      background: #1f1b13;
      color: #ffffff;
      font-size: 13px;
      font-weight: 600;
      box-shadow: 0 6px 20px rgba(0, 0, 0, 0.2);
    }
  `;
  document.head.appendChild(style);
}

function showToast(message) {
  ensureStyles();
  const el = document.createElement("div");
  el.className = "topix-qr-toast";
  el.textContent = message;
  document.body.appendChild(el);
  window.setTimeout(() => el.remove(), 3600);
}

function closeExistingModal() {
  const existing = document.getElementById(QR_MODAL_ID);
  if (existing && typeof existing.__cleanup === "function") {
    existing.__cleanup();
  } else if (existing) {
    existing.remove();
  }
}

function createModal(onClose) {
  ensureStyles();
  closeExistingModal();

  const backdrop = document.createElement("div");
  backdrop.id = QR_MODAL_ID;
  backdrop.className = "topix-qr-backdrop";

  const dialog = document.createElement("div");
  dialog.className = "topix-qr-dialog";
  dialog.setAttribute("role", "dialog");
  dialog.setAttribute("aria-modal", "true");
  backdrop.appendChild(dialog);

  let closed = false;
  const cleanup = () => {
    if (closed) return;
    closed = true;
    window.removeEventListener("keydown", onKeyDown);
    if (typeof onClose === "function") {
      try {
        onClose();
      } catch (_err) {
        // ignore cleanup errors
      }
    }
    backdrop.remove();
  };

  const onKeyDown = (ev) => {
    if (ev.key === "Escape") cleanup();
  };

  backdrop.addEventListener("click", (ev) => {
    if (ev.target === backdrop) cleanup();
  });
  window.addEventListener("keydown", onKeyDown);
  backdrop.__cleanup = cleanup;
  document.body.appendChild(backdrop);

  return { backdrop, dialog, close: cleanup };
}

function extractQrToken(rawValue) {
  if (typeof rawValue !== "string") return null;
  const trimmed = rawValue.trim();
  if (!trimmed) return null;

  try {
    const parsed = new URL(trimmed, window.location.origin);
    const param = parsed.searchParams.get("qr_login");
    if (param && param.trim()) return param.trim();
  } catch (_err) {
    // fall through to raw token check
  }

  if (/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(trimmed)) {
    return trimmed;
  }
  return null;
}

async function exchangeQrToken(token) {
  const resp = await fetch("/api/auth/qr-exchange", {
    method: "POST",
    credentials: "same-origin",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ token }),
  });
  let data = null;
  try {
    data = await resp.json();
  } catch (_err) {
    data = null;
  }
  if (!resp.ok || !data || !data.ok) {
    const msg =
      (data && (data.error || data.message)) ||
      `扫码登录失败（HTTP ${resp.status}）`;
    throw new Error(msg);
  }
  return data;
}

export async function consumeQrLoginFromUrl() {
  const url = new URL(window.location.href);
  const token = url.searchParams.get("qr_login");
  if (!token || !token.trim()) return false;

  url.searchParams.delete("qr_login");
  window.history.replaceState(null, "", url.pathname + url.search + url.hash);

  try {
    await exchangeQrToken(token.trim());
    return true;
  } catch (err) {
    showToast(err instanceof Error ? err.message : "二维码已过期或无效，请重新扫码");
    return false;
  }
}

async function showQrLoginModal() {
  let timerId = null;
  const stopTimer = () => {
    if (timerId !== null) {
      window.clearInterval(timerId);
      timerId = null;
    }
  };

  const { dialog, close } = createModal(stopTimer);

  const title = document.createElement("h3");
  title.className = "topix-qr-title";
  title.textContent = "手机扫码登录";

  const sub = document.createElement("p");
  sub.className = "topix-qr-sub";
  sub.textContent = "使用手机 Copyboard「扫码登录」或系统相机扫描，自动登录当前账号";

  const qrBox = document.createElement("div");
  qrBox.className = "topix-qr-box";

  const statusEl = document.createElement("div");
  statusEl.className = "topix-qr-status";
  statusEl.textContent = "正在生成二维码...";

  const errorEl = document.createElement("div");
  errorEl.className = "topix-qr-error";
  errorEl.style.display = "none";

  const actions = document.createElement("div");
  actions.className = "topix-qr-actions";

  const refreshBtn = document.createElement("button");
  refreshBtn.type = "button";
  refreshBtn.className = "btn btn-primary btn-sm";
  refreshBtn.textContent = "刷新二维码";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "btn btn-sm";
  closeBtn.textContent = "关闭";
  closeBtn.addEventListener("click", close);

  actions.append(refreshBtn, closeBtn);
  dialog.append(title, sub, qrBox, statusEl, errorEl, actions);

  const loadQr = async () => {
    stopTimer();
    errorEl.style.display = "none";
    qrBox.classList.remove("topix-qr-expired");
    qrBox.textContent = "加载中...";
    statusEl.textContent = "正在生成二维码...";
    refreshBtn.disabled = true;

    try {
      const resp = await fetch("/api/auth/qr-token", {
        method: "POST",
        credentials: "same-origin",
      });
      const data = await resp.json().catch(() => null);
      if (!resp.ok || !data || !data.ok || !data.token) {
        const msg =
          (data && (data.error || data.message)) ||
          `生成登录二维码失败（HTTP ${resp.status}）`;
        throw new Error(msg);
      }

      const loginUrl = new URL(window.location.href);
      loginUrl.search = "";
      loginUrl.hash = "";
      loginUrl.searchParams.set("qr_login", data.token);

      qrBox.innerHTML = renderSVG(loginUrl.toString(), {
        ecc: "M",
        border: 2,
      });

      const ttlMs =
        typeof data.expires_in_ms === "number" && data.expires_in_ms > 0
          ? data.expires_in_ms
          : QR_TOKEN_TTL_FALLBACK_MS;
      const deadline = Date.now() + ttlMs;

      const updateCountdown = () => {
        const remainSec = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        if (remainSec > 0) {
          statusEl.textContent = `有效期内：剩余 ${remainSec} 秒`;
        } else {
          stopTimer();
          qrBox.classList.add("topix-qr-expired");
          statusEl.textContent = "二维码已过期，请点击刷新";
        }
      };

      updateCountdown();
      timerId = window.setInterval(updateCountdown, 1000);
    } catch (err) {
      qrBox.textContent = "";
      statusEl.textContent = "";
      errorEl.textContent =
        err instanceof Error ? err.message : "生成二维码失败，请重试";
      errorEl.style.display = "block";
    } finally {
      refreshBtn.disabled = false;
    }
  };

  refreshBtn.addEventListener("click", loadQr);
  await loadQr();
}

async function scanQrLoginModal() {
  let stream = null;
  let rafId = null;
  let stopped = false;

  const stopCamera = () => {
    stopped = true;
    if (rafId !== null) {
      window.cancelAnimationFrame(rafId);
      rafId = null;
    }
    if (stream) {
      for (const track of stream.getTracks()) {
        track.stop();
      }
      stream = null;
    }
  };

  const { dialog, close } = createModal(stopCamera);

  const title = document.createElement("h3");
  title.className = "topix-qr-title";
  title.textContent = "扫码登录";

  const sub = document.createElement("p");
  sub.className = "topix-qr-sub";
  sub.textContent = "将摄像头对准电脑端「账号 → 手机扫码登录」二维码";

  const statusEl = document.createElement("div");
  statusEl.className = "topix-qr-status";
  statusEl.textContent = "";

  const errorEl = document.createElement("div");
  errorEl.className = "topix-qr-error";
  errorEl.style.display = "none";

  const actions = document.createElement("div");
  actions.className = "topix-qr-actions";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "btn btn-sm";
  closeBtn.textContent = "关闭";
  closeBtn.addEventListener("click", close);
  actions.append(closeBtn);

  const showFallback = (reason) => {
    statusEl.textContent = "";
    errorEl.textContent = `${reason}。你也可以直接打开手机系统相机扫描电脑上的二维码，浏览器将自动完成登录。`;
    errorEl.style.display = "block";
  };

  const hasCamera =
    typeof navigator !== "undefined" &&
    navigator.mediaDevices &&
    typeof navigator.mediaDevices.getUserMedia === "function";
  const hasBarcodeDetector = typeof window.BarcodeDetector === "function";

  if (!hasCamera || !hasBarcodeDetector) {
    dialog.append(title, sub, errorEl, actions);
    showFallback(
      !hasBarcodeDetector
        ? "当前浏览器不支持网页内 BarcodeDetector 扫码"
        : "当前浏览器不支持摄像头访问"
    );
    return;
  }

  let detector = null;
  try {
    if (typeof window.BarcodeDetector.getSupportedFormats === "function") {
      const formats = await window.BarcodeDetector.getSupportedFormats();
      if (Array.isArray(formats) && !formats.includes("qr_code")) {
        dialog.append(title, sub, errorEl, actions);
        showFallback("当前浏览器不支持 QR 二维码识别");
        return;
      }
    }
    detector = new window.BarcodeDetector({ formats: ["qr_code"] });
  } catch (_err) {
    dialog.append(title, sub, errorEl, actions);
    showFallback("无法初始化浏览器二维码识别器");
    return;
  }

  const videoWrap = document.createElement("div");
  videoWrap.className = "topix-qr-video-wrap";

  const video = document.createElement("video");
  video.className = "topix-qr-video";
  video.setAttribute("playsinline", "");
  video.muted = true;
  video.autoplay = true;

  const frame = document.createElement("div");
  frame.className = "topix-qr-frame";

  videoWrap.append(video, frame);
  dialog.append(title, sub, videoWrap, statusEl, errorEl, actions);

  statusEl.textContent = "正在启动后置摄像头...";

  try {
    stream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: { ideal: "environment" } },
      audio: false,
    });
    if (stopped) {
      stopCamera();
      return;
    }
    video.srcObject = stream;
    await video.play();
    statusEl.textContent = "正在识别二维码...";
  } catch (_err) {
    stopCamera();
    videoWrap.remove();
    showFallback("未能获取摄像头权限或设备无可用摄像头");
    return;
  }

  let lastScanAt = 0;
  let exchanging = false;

  const tick = async (now) => {
    if (stopped) return;
    if (!exchanging && video.readyState >= 2 && now - lastScanAt >= 160) {
      lastScanAt = now;
      try {
        const codes = await detector.detect(video);
        for (const code of codes) {
          const token = extractQrToken(code.rawValue);
          if (token) {
            exchanging = true;
            statusEl.textContent = "已识别二维码，正在登录...";
            errorEl.style.display = "none";
            try {
              await exchangeQrToken(token);
              stopCamera();
              close();
              window.location.reload();
              return;
            } catch (err) {
              exchanging = false;
              statusEl.textContent = "正在识别二维码...";
              errorEl.textContent =
                err instanceof Error
                  ? err.message
                  : "二维码无效或已过期，请刷新后重试";
              errorEl.style.display = "block";
            }
          }
        }
      } catch (_err) {
        // ignore transient frame decode errors
      }
    }
    if (!stopped) {
      rafId = window.requestAnimationFrame(tick);
    }
  };

  rafId = window.requestAnimationFrame(tick);
}

export function installQrLoginHelpers() {
  window.__topixShowQrLogin = () => {
    void showQrLoginModal();
  };
  window.__topixScanQrLogin = () => {
    void scanQrLoginModal();
  };
}
