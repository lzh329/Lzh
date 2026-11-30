/**
 * 减肥嘎 落地页配置
 *
 * 只放「部署时要改的东西」，与页面结构无关。
 * 必须在 assets/main.js 之前加载（index.html 里已按此顺序 defer）。
 *
 * APK_URL —— 安卓安装包地址
 *   · 默认值 `../fittrack-2.5.2.apk` = 仓库根目录的 2.5.2 安装包
 *     （versionName 2.5.2 / versionCode 2028 / 105,423,499 B ≈ 100.5 MiB）。
 *     本地双击 site/index.html 预览时可以直接点下载（不会 404）。
 *   · ⚠️ 不要指向仓库根的 `app-release.apk`：那是 1.0.0 的旧包（versionCode 1）。
 *   · 上线部署时二选一：
 *       a) 把 APK 放到站点目录（如 site/assets/fittrack-2.5.2.apk），
 *          这里改成 'assets/fittrack-2.5.2.apk'；
 *       b) 传到对象存储 / CDN，这里改成完整的 https 直链。
 *   · 用 var 而不是 const：挂到 window 上，任何经典脚本都能读到，
 *     且 config.js 万一加载失败时 main.js 能安全降级（见 typeof 判断）。
 */
var APK_URL = '../fittrack-2.5.2.apk';
