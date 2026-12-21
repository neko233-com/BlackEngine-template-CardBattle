# Starfall 原生手牌窗口

从 CardBattle 仓库根目录用 PowerShell 7.7+ 启动。需要同级 BlackEngine 的进程守护、GUI 锁验证工具和本机 Wang 编译器。本示例只在自己的 `wang.toml` 中依赖 wang-gui v0.3.3，`wang.lock` 锁定 `272c580254fddfc210600609ddd042a1499f6961`。

```powershell
# 已有锁定缓存时，编译并跑 6 帧有界自检
pwsh -NoProfile -File ./examples/HandWindow/run.ps1 -Mode smoke

# 缺缓存时，显式拉取官方 Git 标签到示例 build 目录，再编译自检
pwsh -NoProfile -File ./examples/HandWindow/run.ps1 -Mode smoke -Prepare

# 交互窗口，默认 600 秒期限
pwsh -NoProfile -File ./examples/HandWindow/run.ps1

# 手动拖动，第一次成功出牌后保存 pointer.png 并退出
pwsh -NoProfile -File ./examples/HandWindow/run.ps1 -Mode once -Seconds 180
```

悬停可提牌，左键拖到空位松开，右键取消，R 重置，Esc 退出。试着将中间的 RAVEN 拖到中路，成功后能量从 3 降至 1。窗口按 9∶16 等比适配。一次只运行一个窗口，构建产物和截图文件名由各次运行复用。

## 工作方式

- `-Mode build` 只编译，其他模式在模板根目录运行产物。首次准备通过受管临时探针解析标签，再比对已提交的锁。不会覆盖模板清单、接入同级 GUI 源码或改写用户目录里的包。
- 读取模板的插画图集和场景，用现有 HandView 烘焙一次背景和五张透明牌面。挂载纹理后，窗口通过 wang-gui 的投影四边形绘制手牌，使用 Hand.Step 处理命中、拖动与出牌。画牌时使用 OpenGL 的原纹理颜色并恢复状态，避免 v0.3.3 投影着色在本机 Apple Silicon 上产生的红色偏差。
- 自检启动真实原生窗口，使用相同的事件处理函数注入按下、取消、再次按下、拖动和释放。实际执行指针捕获并验证状态。通过 wang-gui 的 `capture_path` 读取 GPU 后缓冲，再用 Wang 将 BMP 逐像素转存为 PNG。验证初始和取消画面一致，拖动态、打出态各自不同，并检查底部费用徽章蓝色像素。
- 结果在 `examples/HandWindow/build/`，包括 `fan.png`、`cancel.png`、`drag.png`、`play.png` 及对应 BMP。自检最长 90 秒，需要可用的图形会话。实测 macOS Apple M4 405×720，原生窗口和合成事件已验证，真实鼠标拖放、Windows、Linux 未验证。
