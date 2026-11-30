# 减肥嘎 落地页

单页静态站点，指向安卓 APK 下载。无框架、无 CDN、无外链字体，断网双击 `index.html` 即可完整打开。

## 文件结构

```
site/
├── index.html            页面本体（7 屏 + FAQ + 页脚，含 3 个手机框占位）
├── og-preview.html       分享卡模板（1200×630），不是给用户看的页面
├── assets/
│   ├── style.css         全部样式，色值集中在 :root
│   ├── config.js         部署配置（当前只有 APK_URL）
│   ├── main.js           入场动画 + 锚点平滑滚动 + 下载地址注入
│   ├── favicon.svg       站标
│   ├── og.png            社交分享卡（由 og-preview.html 截图导出）
│   └── guga/             咕嘎三档立绘（透明底 PNG，来自 assets/guga3d/）
└── .gitignore            忽略 *.apk
```

## APK 放哪（重要）

安装包**不进 git**（单份约 100 MB，`site/.gitignore` 已忽略 `*.apk`）。

`assets/config.js` 里只有一个变量：

```js
var APK_URL = '../fittrack-2.5.2.apk';
```

三种部署方式，改这一个变量即可：

| 场景 | APK_URL 取值 |
| --- | --- |
| 本地预览（双击 `index.html`） | `'../fittrack-2.5.2.apk'`（默认，指向仓库根目录的 2.5.2 安装包） |
| 部署时把 APK 放进站点 | `'assets/fittrack-2.5.2.apk'`（把文件手放进去，不要提交） |
| 对象存储 / CDN 直链 | `'https://<你的域名或桶地址>/fittrack-2.5.2.apk'` |

`index.html` 里的 `href="../fittrack-2.5.2.apk"` 是无 JS 时的兜底值，正常不生效。

> ⚠️ 仓库根的 `app-release.apk` 是 **1.0.0 旧包**（versionCode 1），不要拿它做下载源。
> 正确来源是 `build/app/outputs/flutter-apk/app-release.apk`（versionName 2.5.2 / versionCode 2028）。
若 `config.js` 加载失败，`main.js` 会跳过注入，页面退回兜底链接，不会白屏或 404 报错。

## 上线前必须改

1. **`og:image` 换成绝对 URL**（现在是相对路径 `assets/og.png`，分享时抓不到图）：
   `<meta property="og:image" content="https://<域名>/assets/og.png">` —— 图本身已经是 1200×630。
   分享卡文案改了要重导：`chrome --headless=new --hide-scrollbars --window-size=1200,630 --screenshot=site/assets/og.png site/og-preview.html`
2. **`APK_URL` 换成真实下载地址**（见上表）。
3. 下载区的二维码占位方块（`#download .qr__box`）换成真实二维码图片。
4. 首屏手机框里的占位块（`.placeholder`）换成真机截图 375×812，建议 WebP。
5. 视 APK 实际体积核对「约 100 MB」文案（2.5.2 通用包 105,423,499 B ≈ 100.5 MiB，minSdk 24 = Android 7.0）。

## 事实口径

页面上每条产品事实都能在仓库里找到依据，改文案前请先核对：

- 版本号 `2.5.2+2028` → `pubspec.yaml`
- 咕嘎三档、按累计打卡 0/7/21 天升级、只升不降 → `lib/core/services/character_registry.dart`、`character_catalog.dart`
- 首页四问（本周变化 / 累计减重 / 还差多少 / 预计天数）→ `weight_highlight_card.dart`、`story_cards.dart`
- 本地 SQLite、无账号、备份导出 zip → `drift` + `archive` + `data_management_page.dart`
- 不承诺效果：四问数字标注「示意图」，FAQ 明确 iPhone 暂不支持
