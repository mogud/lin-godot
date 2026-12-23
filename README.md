# Parcel Shift · 分拣工厂

用 [Lin 0.20.2](https://github.com/linlang-dev/lin/releases/tag/0.20.2) 为 Godot 4.8 写一个原生节点。机械臂抓取、传送带、分拣规则和计数都在 Lin 中运行。按 **P** 就能给正在工作的机械臂换一条规则。

**[下载 Windows x64 试玩包](https://github.com/mogud/lin-godot/releases/latest/download/ParcelShift-Windows-x64.zip)** · [SHA-256](https://github.com/mogud/lin-godot/releases/latest/download/ParcelShift-Windows-x64.zip.sha256) · [高清截图](docs/preview.png)

![Parcel Shift 实机演示，青色闪电件在加载补丁后被送入黄色 B 箱](docs/parcel-shift.webp)

## 试玩

完整解压后双击 `ParcelShift.exe`。包内已有 Godot 运行时和 Lin 原生扩展，不需要安装编辑器或编译器。请保留同目录下的 DLL、PCK 和 `bin` 文件夹。该演示包未签名。

1. 先看带闪电标记的红色包裹进入 A 箱。默认按颜色分拣，红、黄、青分别对应 A、B、C。
2. 按 **P** 加载补丁。第四件是青色闪电件，它会进入黄色 B 箱。左下角显示当前目的地，目标箱上的指示灯也会点亮。
3. 等它入箱后再按 **P** 回滚。下一次抓取恢复按颜色分拣，计数与倍速保留。

机械臂在夹紧时确定目的地。临时加载或回滚补丁时，已经抓住的包裹会先送到原定的箱子。

| 空格 | F | M | P |
| --- | --- | --- | --- |
| 暂停或继续 | 切换 1× / 2× | 音效开关 | 加载或回滚补丁 |

## Lin 如何接入 Godot

[主场景](game/workshop.tscn)里有一个原生 `LinSorter` 节点。Godot 负责场景、渲染、声音和输入。程序运行时不依赖 GDScript 或 C++ 桥接代码。

| 可以观察的行为 | 对应实现 |
| --- | --- |
| Godot 加载 DLL 并创建节点 | [extension.lin](src/extension.lin) 导出 `parcel_init`，用 `ffi.CFunc.Of` 提供回调，`GcHandle` 管理每个节点的 Lin 状态 |
| 检查器显示 `speed`，按钮能调用 Lin 方法 | [lin.toml](lin.toml) 调用 [Lin 生成器](tools/register/main.lin) 读取 `@GodotNode`、`@Property`、`@GodotMethod`，生成注册与分发代码 |
| 机械臂抓取与投递 | [factory.lin](src/factory.lin) 推进分拣过程，[motion.lin](src/motion.lin) 计算双连杆逆运动学和夹爪姿态 |
| 送达后计数并响铃 | [hud.lin](src/hud.lin) 刷新面板，[members.lin](src/members.lin) 发出 `sorted` 信号，场景将它连到音效播放器 |
| 不停机切换规则 | [reload.lin](src/reload.lin) 通过 `std.hot` 加载 `bin/priority.lbc` 或调用 `RevertAll()` |

[预制补丁](patches/priority.lin)只改动 [原规则](src/policy.lin) 中的一个函数。分箱编号从 0 开始。

```diff
 pub fun LaneFor(color: I64, express: Bool) -> I64 {
+    if express { return 1 }
     color
 }
```

DLL 在运行期间保持加载。节点和当前运行状态留在原进程里，变化的是函数实现。`.lbc` 是可执行补丁，请只使用可信来源且与当前基线匹配的文件。

## 从源码运行

使用 Windows x64、[Godot 4.8 stable 标准版](https://godotengine.org/download/archive/4.8-stable/)和 PowerShell。在仓库根目录执行下面的命令，将 `GODOT4` 设为本机编辑器主程序的实际路径。

```powershell
$env:GODOT4 = 'D:\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64.exe'
.\scripts\setup.ps1
.\scripts\dev.ps1 run
```

`setup.ps1` 下载并校验官方 Lin 0.20.2，解压到项目的 `.work/sdk`。已有发行包时可以用 `-Zip` 指定本地压缩包。也可以跳过这一步，将 `LIN_BIN` 设为解压后的 `bin\lin.exe`。

仓库的 CI 在 `ubuntu-latest` 和 `windows-latest` 上使用官方 Lin 0.20.2 运行 `lin fetch`、`lin fmt --check`、`lin check --deny-warnings`、`lin test --no-cache`（Linux 额外运行 `--race`）以及共享库和热更新基线构建。完整的 Godot 集成测试需要本机安装 Godot 4.8 与 Windows x64 导出环境，通过 `just test` 或 `just package` 运行。

装有 [just](https://just.systems/) 时，可使用以下快捷命令。每个命令也可写成 `.\scripts\dev.ps1 <操作名>`。

| 命令 | 用途 |
| --- | --- |
| `just build` | 生成绑定、DLL、基线和示例补丁，并导入场景资源。首次用编辑器打开 `game/project.godot` 前先执行一次 |
| `just run` | 构建并打开演示窗口 |
| `just watch` | 打开演示并监听 `src/policy.lin` 的保存事件 |
| `just test` | 在无窗口的 Godot 中检查场景连线、抓取、落箱、计数、补丁、回滚和多实例释放 |
| `just package` | 使用已安装的 Godot 4.8 导出模板，复测导出的 PCK 和 EXE，生成 `dist/ParcelShift-Windows-x64.zip` 和校验文件 |

### 现场修改规则

执行 `just watch` 后，在 [src/policy.lin](src/policy.lin) 的 `color` 返回语句前加入 `if express { return 2 }` 并保存。观察下一件红色闪电件改送 C 箱。删除新增行并保存即可恢复原规则。

构建脚本用 `lin build --shared --hot-update --emit-meta` 生成基线。监听脚本在保存后运行 `lin patch`，只在编译成功后替换补丁文件。Godot 主线程每 250 毫秒轮询一次。编译失败会保留上一条有效规则。关闭窗口即可停止监听。

## 示例范围

原生绑定只覆盖本场景使用的 Godot 4.8 标准精度 Windows x64 接口，包括一个节点、整数属性、无参方法和一个信号。修改节点布局、方法签名或绑定后请关闭窗口并重新构建。生成文件位于 `.lin/gen/register/`，无需手工维护。

`game/` 里是可编辑的场景、GLB、着色器、图标和音效。仓库里的 GDScript 仅用于[集成测试](tests/integration.gd)和[导出许可信息](scripts/notices.gd)，不随游戏运行。Windows ZIP 中的 `licenses/` 目录包含 Godot 及其第三方组件和 Lin 的许可文本。
