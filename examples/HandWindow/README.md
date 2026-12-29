# Starfall · 原生动态手牌

拖动中间的冰霜法师 RAVEN 到中路。青色亮边表示可以释放，红色表示能量不足或位置被占用。出牌后蓝色能量宝石从 3 颗降到 1 颗，其余牌重新排开。右键取消，R 重新发牌，Esc 退出。按 1–8 放大查看任一卡面，再按同一数字或单击返回。

![实际 HD 画布的 72 帧回放](Starfall.webp)

## 启动

在 CardBattle 仓库根目录运行。需要同级 BlackEngine 的进程守护与 GUI 依赖验证工具、宿主 Wang 编译器、pwsh 7.7+ 和 OpenGL 兼容上下文。窗口默认运行上限 600 秒，可传 `-Seconds` 调整。首次缺缓存时加 `-Prepare`，它会在受管临时目录解析标签并核对本示例的 `wang.lock`。缓存位于示例的 build 目录。GUI 依赖单独锁定 wang-gui v0.7.0 的 `946c36be976a566874c49dea9a332193668d8904`。请使用支持 `const`、`var` 和 PascalCase 注解的 Wang。

```powershell
pwsh -NoProfile -File ./examples/HandWindow/run.ps1 -Prepare
pwsh -NoProfile -File ./examples/HandWindow/run.ps1
pwsh -NoProfile -File ./examples/HandWindow/run.ps1 -Mode play4k
```

| 模式 | 内容 |
| --- | --- |
| play、play4k | 默认 720×1280 或显式 2160×3840，始终等比呈现至实际窗口 |
| hd、4k | 直接从目标帧缓冲读回 table-720.png 或 table-2160.png |
| smoke、smoke4k | 两档窗口注入按下、取消、拖动和释放，回读窗口 fan、cancel、drag、play 的 BMP 与 PNG |
| once | 手动首次出牌保存 pointer.png 并退出 |
| motion | 固定 50 毫秒一步，保存 motion-0.png 至 motion-71.png |
| gallery | 每张卡 24 帧，固定 65 毫秒一步，保存 gallery-0.png 至 gallery-191.png |
| build | 只编译 |

每次运行会复用 `examples/HandWindow/build/` 内的同名输出。请串行运行。两个序列约占 975 MB，单张截图与游玩不需要先生成序列。运行中断后重新执行相同模式即可。

## 原画和动效

`art/` 内四张 PNG 是为 Starfall 生成的原创奇幻插画及界面素材。Observatory 是 941×1672 桌面，Regalia 包含标题、卡槽、徽记和能量水晶。Dawn 与 Dusk 为两张 2×2 图集，每张牌取样约 510×760 或 519×740。卡名、蓝色费用和红色战力与 `src/resources/hand-scene.txt` 同步校验。修改这些字段时须同步提供相符的画面和校验表。

卡面主体是静态插画。Wang 按各自局部坐标绘制日焰、紫光、浪花、狐火、余烬、冰晶、萤光和冠冕闪光。光带、粒子和扫光使用可重放的视觉时间。持牌判定和扣费仍由 Hand.Step 完成。窗口复用 GPU 帧缓冲，插画与缩小呈现使用三线性过滤。4K 表示实际渲染尺寸，插画细节受图集分辨率限制。

## 复验

```powershell
foreach ($mode in 'smoke','smoke4k','hd','4k','motion','gallery') {
    pwsh -NoProfile -File ./examples/HandWindow/run.ps1 -Mode $mode
    if ($LASTEXITCODE) { throw "HandWindow $mode" }
}
. ../BlackEngine/scripts/guard.ps1
$wang = Get-Wang
$prior = $env:WANG_HOME
Push-Location examples/HandWindow
try {
    if (Test-Path build/wang-home/.verified) { $env:WANG_HOME = (Resolve-Path build/wang-home).Path }
    Invoke-BeProcess $wang @('build-bin','tests/TableProbe.wang','--backend','native','--no-plugins','-o','build/check-table') 120
    $name = if ($IsWindows) { 'starfall-hand-window.exe' } else { 'starfall-hand-window' }
    Invoke-BeProcess (Resolve-Path "build/check-table/$name").Path @() 150
} finally {
    $env:WANG_HOME = $prior
    Pop-Location
}
```

macOS Apple M4 上，两档内部画布都在 720×953 客户区完成合成拖放，取消前后同一视觉时间的 CRC 一致，出牌后中路编号为 2，剩余能量为 1。TableProbe 解码两档画布，检查 4K 相邻像素、固定时刻重放、每张卡在桌面和放大视图中的像素变化。另见[一像素网格和窗口恢复](tests/UhdProbe.md)。真实键鼠、物理 4K 显示器、持续帧率、Windows 和 Linux 未验证。原生 AOT 可运行，严格所有权检查仍报告 GUI 及标准库共 9 项诊断。
