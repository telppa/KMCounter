# KMCounter  
Use heatmap to show mouse and keyboard usage.  
使用热力图显示鼠标与键盘使用情况的工具。  

## Usage (用法)  
* After running, KMCounter will stay in the tray menu for statistics, click the tray icon to view the results when needed.  
* 运行后，KMCounter 将常驻托盘菜单进行统计，需要时点击托盘图标查看结果。  
![](https://raw.githubusercontent.com/telppa/KMCounter/main/screenshots/4.png)  

* On the GUI of statistics, PageUp and PageDown or Up and Down or Mouse Wheel can view the historical statistics.  
* 在统计界面下，使用 翻页键 或 上下键 或 鼠标滚轮 可以查看历史结果。  
![](https://raw.githubusercontent.com/telppa/KMCounter/main/screenshots/3.gif)  

## Features (特性)  
> Multi-Language  
> Mouse      Info  
> Keyboard   Info  
> Single Key Info  
> History    Info  

> 支持查看鼠标信息。  
> 支持查看键盘信息。  
> 支持查看单键信息。  
> 支持查看历史信息。  
> 支持设置历史时长。  
> 支持设置屏幕尺寸。  
> 支持设置键盘布局。  
> 支持设置开机启动。  
> 支持区分真实模拟。  
> 支持高分辨率屏幕。  
> 支持低分辨率屏幕。  
> 更准确的统计方法。  
> 更完善的数据管理。  
> 键盘布局总是对齐。  
> 默认使用莫兰迪色。  
> 不想用了直接删除。  
> 不写系统不留垃圾。  

## Note (注意)  
* KMCounter uses the hook to statistics mouse and keyboard info, so antivirus may be a false alarm risk, just add to the trust list.  
* KMCounter 使用钩子统计键鼠使用情况，所以杀软可能会误报风险，加白名单即可。  

## Download (下载)  
* ver 3.7  
[Github Releases](https://github.com/telppa/KMCounter/releases)  
[蓝奏云](https://ahk.lanzoux.com/iK6zunucjqf)  

## History and totals (历史记录与总计)

The source version preserves saved daily records when browsing history or changing
the history display range. `0` shows all saved dates; a positive number limits the
visible range to today and that many preceding calendar days. Missing dates are
skipped. This setting no longer automatically deletes old records.

源码版本在查看历史或修改显示范围时保留已保存的每日记录。`0` 显示全部记录；
正整数显示今天及此前指定天数的记录，跳过没有数据的日期。该设置不再自动删除旧记录。

At startup, each cumulative counter uses the larger of its saved lifetime value
and the sum of the available daily records. This repairs undercounts that can be
reconstructed from retained history, without lowering lifetime totals when older
daily records are missing. Reading another day does not reset unsaved counters.
Records already deleted by an earlier version cannot be recovered this way.

启动时，每项总计取「已保存总计」与「现有每日记录之和」中较大的值，修复可从历史记录
还原的偏小总计，同时保留历史不完整时较高的累计值。查看其他日期不会重置尚未保存的
累计数据；此前已被删除的记录无法通过此方式恢复。

Back up `KMCounter.ini` before changing versions. The new display setting is stored
as `[history] view_days`; existing `storage` values are used on first migration.
Values outside `0..36500` fall back to show-all. Saving writes the legacy `storage`
field as `36500` so older versions do not interpret show-all as zero-day retention.
An older version still applies its own deletion policy; keep the backup when
rolling back. The new behavior applies to the source build, not an older release
executable downloaded from the links above.

换版本前请备份 `KMCounter.ini`。新显示范围保存为 `[history] view_days`，首次迁移时
读取旧 `storage` 值；超出 `0..36500` 的值按显示全部处理。保存时将旧 `storage` 写为
`36500`，避免旧版把「全部」当成零天保留期。旧版仍有自己的删除逻辑，回退时请保留备份。
此行为适用于源码构建，以上旧版发布包不会因此自动改变。

## Persistence regression tests (数据回归测试)

With AutoHotkey v1.1 (tested on Unicode 32-bit v1.1.33.06):

```text
AutoHotkeyU32.exe /ErrorStdOut=UTF-8 tests\CounterStore.tests.ahk
```

Optionally append an existing output directory as the first script argument. The
test creates a uniquely named subdirectory containing synthetic INI fixtures and
prints its results to stdout. It exits with `0` on success and `1` on failure.
It loads the production persistence module without starting KMCounter, installing
input hooks, displaying a GUI, or reading the user's real INI. The fixtures remain
available for inspection. No GUI libraries are required for these tests.

可在命令末尾指定一个已存在的输出目录。测试只在唯一命名的子目录中读写虚构记录，
通过标准输出报告结果；成功返回 `0`，失败返回 `1`。测试直接调用数据处理模块，
不会启动 KMCounter、安装输入钩子、显示界面或读取用户的真实 INI，也不需要界面库。
测试完成后保留虚构数据以供检查。

## Screenshots (截图)  
![](https://raw.githubusercontent.com/telppa/KMCounter/main/screenshots/3.gif)  
![](https://raw.githubusercontent.com/telppa/KMCounter/main/screenshots/1.png)  
![](https://raw.githubusercontent.com/telppa/KMCounter/main/screenshots/2.png)  
![](https://raw.githubusercontent.com/telppa/KMCounter/main/screenshots/4.png)  

## 4 ways to customize your own keyboard layout (4种方法定制键盘布局)  
1. Modify the LoadControlList() in the code.  
   修改 LoadControlList() 相关代码。  

2. Have more than a thousand people with the same needs.  
   有1000人以上具有相同需求。  

3. I have the same keyboard.  
   我有一个同样的键盘。  

4. Donate 100RMB or more.  
   捐赠 100RMB 以上。  

## Thanks (感谢)  
[fwt](https://www.autoahk.com/archives/35133)  
[SKAN](https://www.autohotkey.com/boards/viewtopic.php?f=6&t=76881)  
[just me](https://github.com/AHK-just-me)  
[robodesign](https://github.com/marius-sucan)  

## 定期保存、跨日与退出诊断

程序每 5 秒检查日期和保存间隔。计数有变化时约每 60 秒保存一次，空闲时跳过写入。跨日会在当前进程内切换日期并保存。休眠期间未使用的日期不会产生记录，时钟回拨时继续已有日期的计数。

较小的历史文件仍直接保存到 `KMCounter.ini`。当正文达到 32,768 个 UTF-16 代码单元（约 64 KiB）时，定期保存只更新 `KMCounter.ini.pending`。它记录上次完整保存后有变化的日期和累计计数的绝对值。每 30 次有变化的定期保存、跨日、应用设置、正常退出时都会尝试写回完整 INI。程序内始终显示当前计数。

**备份、导出和降级**　仅仅读取主 INI 的外部工具可能看不到最新计数。请先正常退出程序，再复制 INI、编辑文件或使用旧版本。意外退出后如需搬迁，请一起保留 `KMCounter.ini`、`KMCounter.ini.pending` 和存在的 `.previous` 副本，使用支持增量保存的版本启动一次并正常退出。

写入时先在同目录生成 UTF-16 临时文件，检查长度、刷新并回读验证后再替换目标。主文件和增量文件各保留一个 `.previous` 副本。启动时程序先校验增量文件和对应的主文件，再合并计数并加载历史。最新增量损坏时会尝试上一份增量副本，并以 `.invalid-` 加时间戳保留损坏文件。与主文件不匹配的文件会以 `.unmatched-` 加时间戳留存，避免覆盖其他历史。若无法安全读取或恢复，请先备份整个目录，再查看日志。

保存失败时保留内存中的计数并重试。可取消的退出若保存失败，程序会提示并继续运行。磁盘满、文件锁定、强制结束或断电仍可能导致上次成功保存后的计数丢失。

`KMCounter-runtime.log` 记录启动、每五分钟的心跳、保存结果、跨日和退出原因／退出码；单文件约 2 MiB 时轮转为 `.1`。`KMCounter-runtime.state` 用于在下次启动时识别上一次没有正常退出的情况。日志不记录输入的文字、逐个按键顺序或剪贴板内容，也不联网。它能提供后续排查证据，不能凭缺失日志推断历史退出的唯一原因。

测试仅使用新建目录和虚构计数，不安装输入钩子、不打开主程序、不读取用户历史，也不影响已经运行的 KMCounter。使用 AutoHotkey **v1 Unicode** 和 Python 3：

```text
python tests/run-tests.py "C:\path\to\AutoHotkeyU32.exe" "C:\existing-test-output"
```

测试覆盖历史浏览、跨日与时钟回退、正常退出、增量恢复、文件损坏、写入失败重试和强制结束专用测试进程后的重启。结果保存在新建的输出目录中。

可选的性能测试使用 800 天的虚构数据，连续触发 60 次有变化的定期保存，输出每次保存耗时、进程写入字节数和增量文件大小。进程写入量包含备份与日志，并不等于磁盘的物理写入量。

```text
AutoHotkeyU32.exe /ErrorStdOut tests\CheckpointBenchmark.ahk "C:\existing-test-output"
```
