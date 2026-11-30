# petpipe —— 视频 → 首页动作素材

把「一段视频」变成 Flutter 首页能播的透明动作动画。流程参考
[PC2005-cloud/dsh-pet](https://github.com/PC2005-cloud/dsh-pet) 的素材链，但输出格式换过：
它发布的是 VP9-alpha `.webm`（喂给网页 `<video>`），Flutter 安卓端不支持透明视频播放，
这里统一转成**透明 WebP 动画**（`Image` 组件原生可播）。

## 用法

```bash
# 1) 已带 alpha 的视频（dsh-pet 的 webm、PR 导出的 ProRes 4444 mov）
python tools/petpipe/make_pet.py -i video/idle.webm -n idle -o assets/pet/guga

# 2) 绿幕视频（AI 视频模型按提示词配方生成的 mp4）
python tools/petpipe/make_pet.py -i video/待机.mp4 -n idle -o assets/pet/guga

# 3) 人物范围自动检测不准时手动指定
python tools/petpipe/make_pet.py -i a.mp4 -n wave -o out --bbox 236:266:198:62
```

每个动作产出两个文件：`<name>.webp`（动画）+ `<name>.png`（首帧静帧，首屏未解码时兜底）。

## 关键参数

| 参数 | 默认 | 说明 |
| --- | --- | --- |
| `--size` | 192 | 输出边长。首页展示约 120–160dp，192 在 2x 屏足够 |
| `--fps` | 12 | 10 秒源片 24fps 降到 12fps，体积减半且肉眼看不出 |
| `--quality` | 50 | WebP 质量。45 以下边缘开始发糊 |
| `--pad` | 0.10 | 包围盒外留白，防止动作顶点贴边被裁 |
| `--seconds` | 0 | 只取前 N 秒（0 = 全片）。待机这类首尾一致的可以截到 5 秒省一半体积 |

体积基准（640×360 源片、10 秒）：`192px / 12fps / q50` ≈ **780–960 KB** 一个动作。
压到 `160px / 10fps / q45` 约 550 KB，600ms 呼吸循环这类慢动作建议这么做。

## 三个技术要点（踩过的坑）

1. **VP9 的 alpha 必须显式解码**
   `ffmpeg -i x.webm` 默认解码器会把 alpha side data 丢掉，输出全不透明。
   必须 `-c:v libvpx-vp9`，否则抠出来的是一片实心矩形。脚本已自动处理。
   判断视频是否带 alpha 也不能看 `pix_fmt`（VP9 仍显示 `yuv420p`），要看 `ALPHA_MODE` 元数据。

2. **人物范围靠 alpha 通道检测**
   `alphaextract,cropdetect=limit=8:reset=0` 把 alpha 转灰度再找非黑区，
   比按亮度检测准得多（浅色角色 + 浅色背景时亮度法会失效）。

3. **统一正方形画布**
   各动作包围盒大小不同（待机 236×266、开心跃动 268×308），若按各自包围盒裁切，
   换动作时角色会跳一下。脚本按包围盒中心取正方形，保证脚底位置恒定。

## 素材从哪来

源片有两种获取方式：

- **现成素材**：dsh-pet 仓库 `dsh-pet/assets/webm/` 共有 114 段 640×360 透明动画。
  注意形象授权是 CC BY-NC-SA 4.0（署名 · 非商业 · 相同方式共享），仅适合本地验证。
- **自己生成**：需要一段 10 秒绿幕视频。dsh-pet 的
  [`prompts/桌面宠物 10 秒动作提示词.md`](https://github.com/PC2005-cloud/dsh-pet/blob/main/prompts/%E6%A1%8C%E9%9D%A2%E5%AE%A0%E7%89%A9%2010%20%E7%A7%92%E5%8A%A8%E4%BD%9C%E6%8F%90%E7%A4%BA%E8%AF%8D.md)
  把镜头语言写得很死，核心约束照抄即可：
  纯绿幕 `#00FF00`（跨片段色值必须一致）、16:9、头顶在画面 20% 高度、脚底在 85%、
  全程禁止 X/Y 平移（只允许原地轴转）、首尾帧必须回到标准正面站立。

## 依赖

`ffmpeg`（脚本默认取 `.tools/bin/ffmpeg.exe`）。
当前这份是 ffmpeg 4.2.2 win32 便携版，含 libvpx / libwebp，够用。
