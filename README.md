# Copyboard

跨设备云剪贴板，支持文本片段、图片与文件直传（腾讯云 COS v5 预签名 PUT），基于 Calcit WASI HTTP + Unionid + Respo Vite COS CDN 架构。

> Online app: https://copyboard.topix.im/
>
> Source viewer: <a href="https://repo.calcit-lang.org/calcit-viewer/?repo=TopixIM/copyboard" target="_blank" rel="noopener noreferrer">Calcit Viewer</a>

## 架构概览

- **后端 (`--entry http`)**：纯 Calcit WASI HTTP Component (`app.wasi.config`、`app.wasi.cos`、`app.wasi.domain`、`app.wasi.db`、`app.wasi.http`)，编译为 `build/program.wasm`，对接 Unionid 数据库（`db/schema.unid`、`db/migrations/0001_initial.unid`、`db/queries/*.unid`）。
  - 认证：Argon2id 密码哈希 + AEAD HttpOnly Session Cookie / HS256 Bearer JWT + `APP_INVITE_CODE` 注册邀请码门禁 + 严格按用户隔离。
  - 直传签名：`app.wasi.cos` 实现纯 Static-Core SHA-1 / HMAC-SHA1 与腾讯云 COS v5 `q-sign-algorithm=sha1` 预签名 `PUT` URL；未配置 `COS_SECRET_ID` / `COS_SECRET_KEY` / `COS_BUCKET` 时，`POST /api/uploads/presign` 返回 `503 cos_not_configured`，文本剪贴板与 `/health` 仍可正常工作。
- **前端 (`--entry web`)**：Respo + Vite (`index.html`、`client.mjs`、`app.wasi.web*`)，支持 Material Design 3 移动端/桌面端自适应布局、文本一键复制、图片内联预览、文件下载、搜索与类型过滤，以及全局 `Ctrl+V` / `⌘V` 粘贴截图或文件直接上传到 COS。
- **部署**：GitHub Actions (`.github/workflows/upload.yaml`) 将静态资源上传至 COS CDN，并将 `dist/index.html` 与 `build/program.wasm` 发布到 `ja` 节点运行。

## 本地校验与构建

需要 Calcit `>=0.80.6`、Caps、Node.js 24+ 与 Yarn 4.18.0。

```bash
caps --strict --ci --locked
yarn install --immutable
calcit calcit.cirru edit format
calcit calcit.cirru --entry http --check-only --all-defs --include-tests
calcit calcit.cirru --entry web --check-only --all-defs --include-tests
calcit calcit.cirru --entry http test app.wasi.cos --require-match
calcit calcit.cirru --entry http test app.wasi.config --require-match
calcit calcit.cirru --entry http test app.wasi.http --require-match
yarn build-wasi
yarn compile-page
yarn release-page
```

## 环境变量

- `APP_ENV`：设为 `dev` / `development` / `local` 允许本地开发默认密钥；生产环境必须显式提供密钥。
- `UNIONID_AUTH_TOKEN`、`APP_JWT_SECRET`（≥32 UTF-8 字节）、`APP_SESSION_KEY`（64 位 hex 或 32 UTF-8 字节，兼容 `APP_COOKIE_KEY_HEX`）。
- `APP_INVITE_CODE`：注册邀请码（未配置时关闭注册）。
- `COS_SECRET_ID`、`COS_SECRET_KEY`、`COS_BUCKET`、`COS_REGION`（默认 `ap-shanghai`）、`COS_PUBLIC_BASE_URL`（可选）、`COS_PREFIX`（默认 `copyboard/`）。

## License

MIT
