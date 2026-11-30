/**
 * 减肥嘎 落地页脚本
 *
 * 职责范围（刻意保持极小，无框架、无外链）：
 *   1. 标记 JS 可用（html.js），入场动画只在 JS 可用时生效，
 *      因此禁用 JS 或脚本 404 时页面内容照常完整显示。
 *   2. 滚动入场动画（IntersectionObserver），并尊重 prefers-reduced-motion。
 *   3. 平滑滚动锚点（CSS scroll-behavior 的兜底，兼容不支持该属性的浏览器）。
 *   4. 把 assets/config.js 的 APK_URL 注入下载按钮（APK 不进 git，地址随环境变）。
 *
 * 不做的事：不发任何网络请求、不读取任何存储、不采集任何访问数据。
 */
(function () {
  'use strict';

  var doc = document;
  var root = doc.documentElement;

  /* ---------- 1. 能力标记 ---------- */
  root.classList.add('js');

  /** 用户是否要求减少动态效果 */
  var prefersReducedMotion = false;
  try {
    prefersReducedMotion =
      window.matchMedia &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  } catch (err) {
    prefersReducedMotion = false;
  }

  /* ---------- 2. 滚动入场动画 ---------- */

  /**
   * 让单个元素立刻可见（无动画）。
   * @param {Element} el 目标元素
   */
  function showNow(el) {
    el.classList.add('is-visible');
  }

  /**
   * 按文档顺序为同批元素加上依次延迟，避免整屏同时弹入。
   * @param {Element[]} list 元素数组
   * @param {number} stepMs 每个元素之间递增的延迟毫秒数
   * @param {number} maxMs 延迟上限，防止长列表末尾等待过久
   */
  function stagger(list, stepMs, maxMs) {
    for (var i = 0; i < list.length; i += 1) {
      var delay = Math.min(i * stepMs, maxMs);
      list[i].style.transitionDelay = delay + 'ms';
    }
  }

  /**
   * 初始化入场动画。任何异常都退回「全部直接可见」，保证内容不被藏住。
   */
  function initReveal() {
    var items = Array.prototype.slice.call(doc.querySelectorAll('.reveal'));
    if (items.length === 0) return;

    // 减少动态效果或不支持 IntersectionObserver：直接全部可见
    if (prefersReducedMotion || !('IntersectionObserver' in window)) {
      items.forEach(showNow);
      return;
    }

    var observer = new IntersectionObserver(
      function (entries) {
        var batch = [];

        entries.forEach(function (entry) {
          if (!entry.isIntersecting) return;
          batch.push(entry.target);
          observer.unobserve(entry.target);
        });

        // 同一次回调里出现的元素做轻微错峰
        stagger(batch, 90, 360);
        batch.forEach(showNow);
      },
      {
        // 元素进入视口约 12% 时触发；底部留 40px 提前量
        threshold: 0.12,
        rootMargin: '0px 0px -40px 0px'
      }
    );

    items.forEach(function (el) {
      observer.observe(el);
    });

    // 首屏元素通常已在视口内，立即触发一次，避免等到滚动才出现
    window.setTimeout(function () {
      items.forEach(function (el) {
        var rect = el.getBoundingClientRect();
        if (rect.top < window.innerHeight * 0.92) {
          observer.unobserve(el);
          showNow(el);
        }
      });
    }, 60);
  }

  /* ---------- 3. 平滑滚动锚点 ---------- */

  /** 固定头部高度 + 呼吸间距，锚点落位时预留的空间（像素） */
  var SCROLL_OFFSET = 68;

  /**
   * 滚动到页面内目标元素。
   * @param {Element} target 目标元素
   * @param {boolean} smooth 是否使用平滑滚动
   */
  function scrollToElement(target, smooth) {
    var top =
      target.getBoundingClientRect().top + window.pageYOffset - SCROLL_OFFSET;
    if (top < 0) top = 0;

    if (smooth && typeof window.scrollTo === 'function') {
      try {
        window.scrollTo({ top: top, behavior: 'smooth' });
        return;
      } catch (err) {
        // 老浏览器不支持 options 对象，落到下面的普通滚动
      }
    }
    window.scrollTo(0, top);
  }

  /**
   * 拦截所有站内锚点链接（href="#xxx"），统一做平滑滚动与焦点移交。
   */
  function initAnchors() {
    var links = doc.querySelectorAll('a[href^="#"]');

    Array.prototype.forEach.call(links, function (link) {
      var href = link.getAttribute('href');
      if (!href || href === '#') return;

      var id = href.slice(1);
      var target = doc.getElementById(id);
      if (!target) return;

      link.addEventListener('click', function (event) {
        // 保留浏览器默认行为以外的修饰键语义（新窗口打开等）
        if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) {
          return;
        }
        event.preventDefault();
        scrollToElement(target, !prefersReducedMotion);

        // 键盘/读屏用户：把焦点交给目标区，避免焦点留在原处
        if (!target.hasAttribute('tabindex')) {
          target.setAttribute('tabindex', '-1');
        }
        target.focus({ preventScroll: true });

        // 同步地址栏，便于复制分享
        if (window.history && window.history.replaceState) {
          window.history.replaceState(null, '', href);
        }
      });
    });
  }

  /* ---------- 4. 下载地址注入 ---------- */

  /**
   * 把 assets/config.js 里的 APK_URL 写到所有下载入口上。
   *
   * 为什么不在 HTML 里写死：APK 不进 git（见 site/.gitignore），
   * 部署地址会随环境变化，集中一处配置比散落在 HTML 里可靠。
   * HTML 里的 href 是兜底值，所以本函数失败也不影响下载。
   */
  function initDownloadLinks() {
    var url = '';

    // config.js 加载失败时 typeof 为 'undefined'，此时保留 HTML 里的兜底 href
    if (typeof APK_URL === 'string') {
      url = APK_URL;
    }
    if (!url) return;

    var links = doc.querySelectorAll('#apk-download, [data-apk]');
    Array.prototype.forEach.call(links, function (link) {
      link.setAttribute('href', url);
    });
  }

  /* ---------- 5. 启动 ---------- */

  /**
   * 入口：DOM 就绪后初始化。
   */
  function boot() {
    initReveal();
    initAnchors();
    initDownloadLinks();
  }

  if (doc.readyState === 'loading') {
    doc.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();
