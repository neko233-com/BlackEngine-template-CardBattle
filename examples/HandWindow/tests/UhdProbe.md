# 离屏渲染探针

从 `examples/HandWindow/` 运行，依赖本示例已锁定的 wang-gui 和可见的 OpenGL 窗口。首次准备依赖见上级 README。测试只写 `build/uhd-test/`。

```powershell
. ../../../BlackEngine/scripts/guard.ps1
. ../../../BlackEngine/tools/resolve-gui.ps1
if (Test-Path build/wang-home/.verified) {
    $env:WANG_HOME = (Resolve-Path build/wang-home).Path
}
[void](Get-BeGuiRoot -Editor $PWD.Path)
$wang = Get-Wang
$env:WANG_BUILD_JOBS = 4
Invoke-BeProcess $wang @('build-bin', 'tests/UhdProbe.wang', '--backend', 'native', '--no-plugins', '-o', 'build/uhd-test/bin') 120
$name = if ($IsWindows) { 'starfall-hand-window.exe' } else { 'starfall-hand-window' }
$exe = (Resolve-Path (Join-Path 'build/uhd-test/bin' $name)).Path
Invoke-BeProcess $exe @('--soak') 120
```

探针在 270×480 窗口的上下文中创建独立的 HD 和 4K 帧缓冲，分别导出 720×1280、2160×3840 的 PNG。Wang 解码两张图片，核对四角、中心交替单像素细节及不透明度。完成后检查原帧缓冲、窗口尺寸和窗口背缓冲的颜色。运行 `--soak` 时，另用相同缓冲连续导出 60 帧 HD，覆盖同一份 `preview.png` 并核对最后一帧移动点。省略该参数则运行两帧。

## 接入

在窗口已轮询、无排队绘制时调用 `Begin(v, width, height)`。用目标像素计算布局，窗口本身的宽高保持不变。绘制期间不调用 `gui.begin`、`gui.present` 或按宿主窗口裁剪的 `gui.clip`。同一上下文中用 `End(v, target, path)` 结束每次捕获。保存的是不透明合成结果，alpha 恒为 255。

同尺寸序列可在循环前调用 `NewPreview(width, height)` 一次，每次绘制后用 `EndPreview(v, target, preview, path)` 结束。按帧传入不同文件名即可保留完整序列。预览对象复用最终 PNG 的字节数组和校验状态，每次只临时分配原生读回缓冲；GPU 帧缓冲、颜色和深度附件在保存前释放。

## 实测范围

macOS Apple M4 的 HD、4K 和窗口恢复通过。60 次 HD 覆盖写入耗时 11.53 秒，含绘制、读回和 PNG 编码。先完成两档单帧验证，再在序列期间抽样进程工作集，约从 267.0 增至 270.3 MiB，未做长期泄漏结论。Windows、Linux、其他分辨率均未验证。

## 小窗口实时呈现

同一目录下使用上面的环境设置，改用以下命令验证实时缩小。只有探针会显式读取窗口像素。

```powershell
Invoke-BeProcess $wang @('build-bin', 'tests/UhdLiveProbe.wang', '--backend', 'native', '--no-plugins', '-o', 'build/uhd-test/live-bin') 120
$exe = (Resolve-Path (Join-Path 'build/uhd-test/live-bin' $name)).Path
Invoke-BeProcess $exe @() 60
```

窗口启动后调用一次 `NewLive(v, 720, 1280)`。每帧用 `BeginLive(v, live)` 开始，按 720×1280 提交绘制，再把与指针换算完全相同的等比矩形传给 `EndLive(v, live, x, y, w, h)`，最后 `gui.present(v)`。窗口关闭前调用 `ReleaseLive(v, live)`。

实测 Apple M4 在 450×700 窗口中连续两帧复用 720×1280 帧缓冲，显示于 (27,19) 起的 360×640 区域。相邻红蓝像素缩小时混合为 RGB(128,0,128)。实际窗口高度受屏幕限制，等大和放大首帧未做硬件验证，这两种情况仅采样基础层。
