# Starfall 手牌回放

[打开 HD / 4K 原生手牌窗口](examples/HandWindow/README.md) 可查看八张动态卡牌。以下是独立的 CPU 回归入口，用于复验手牌规则与旧版画面。

在 CardBattle 仓库根目录用 PowerShell 7.7+ 运行。以下命令使用同级 BlackEngine 的进程守护和本机 Wang 编译器。执行当前目录里的源码，输出到本地 `build/hand/`。

```powershell
. ../BlackEngine/scripts/guard.ps1
$wang = Get-Wang
$env:WANG_BUILD_JOBS = 4
Invoke-BeProcess $wang @('check', 'src/Hand.wang', '--ownership') 60
foreach ($test in 'tests/Hand.test.wang', 'tests/CardAtlas.test.wang') {
    Invoke-BeProcess $wang @('test', $test, '--strict') 90
    Invoke-BeProcess $wang @('test', $test, '--native', '--strict') 90
}
Invoke-BeProcess $wang @('build-bin', 'src/main.wang', '--backend', 'native', '--no-plugins', '-o', 'build/hand-cli') 180
$name = if ($IsWindows) { 'blackengine-template-cardbattle.exe' } else { 'blackengine-template-cardbattle' }
$exe = (Resolve-Path (Join-Path 'build/hand-cli' $name)).Path
Invoke-BeProcess $exe @('--hand') 120
Invoke-BeProcess $exe @('--hand', '--classic') 120
```

`--hand` 输出 720×1280 的 `fan.png`、`drag.png`、`play.png`。默认示例把 2 号 RAVEN 放到中路，能量由 3 降至 1。`--classic` 对同一组输入使用原有程序化卡面，写入 `classic-` 前缀文件。两条路径共用镜头背景、卡位、文字和手牌逻辑，可以直接比较。每次保存打印状态、三路卡号、剩余能量、非黑像素和帧哈希。

## 输入

按发生顺序传入 `事件,指针编号,x,y`。自定义序列只保存最后一帧到 `replay.png` 或 `classic-replay.png`。每次启动从同一副初始手牌开始。

```powershell
# 悬停提牌
Invoke-BeProcess $exe @('--hand', 'move,0,180,520') 120
# 拖到中路，松手打出
Invoke-BeProcess $exe @('--hand', 'down,1,180,520', 'move,1,211,323', 'up,1,180,306') 120
# 模拟失焦，取消拖动
Invoke-BeProcess $exe @('--hand', 'down,1,180,520', 'move,1,211,323', 'cancel,1,0,0') 120
```

- 原点在左上，逻辑视口为 360×640，Y 轴向下。等比缩放后先扣除留黑边距，再换算逻辑坐标。三路中心为 (70,306)、(180,306)、(290,306)。
- 接入宿主时用 `Hand.Deal(costs, energy)` 初始化。一个发牌周期共用同一份有序费用表。每次输入以 `Hand.Step(state, costs, kind, pointer, x, y)` 的返回值替换当前状态。失焦时给正在捕获的指针发 `cancel`。
- 支持 0–8 张手牌。按发牌顺序分配从 0 开始的 ID，出牌后其余 ID 保持不变。重叠位置先选最上层。未按住时 `move` 提起卡牌，按住后仅接受同一指针。每路只能放一张牌，越界、已占用或能量不足都不扣费。示例只展示一轮布阵。
- 预览由 `HandView.Bake` 一次性准备卡面和背景，`HandView.Draw` 在同一帧缓冲上绘制。现有 3D 软件渲染器提供背景及程序化卡面，手牌界面用 2D 图层合成。此入口验证离线输入和 HUD 命中。独立窗口已在 Apple M4 上验证 GPU 回读和合成事件，真实鼠标与设备触控未验证。

## 资源

`src/resources/hand-scene.txt` 先列三张对手牌，再列五张手牌。`src/resources/starfall.png` 是 2×2 的不透明 RGBA8 非隔行图集，采用 stored DEFLATE。读取时限制 PNG 窗口为 8 MiB，解码后最多 6,290,064 字节（当前资源 1254×1254）。替换图集须按相同格式和上限导出。风格编号 1、0、4、3 分别取左上白狐、右上船长、左下鸦骑士、右下金龙。采样保留边距，卡名、费用、战力和边框单独绘制。缺图、解码失败或非法事件返回失败。默认入口所有权检查仍有 63 处错误，集中在已有 CardRender、CardScene、Frame、Png 和 Wang 标准库 png。手牌规则模块独立通过严格检查。
