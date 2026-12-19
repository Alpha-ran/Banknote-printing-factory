# 地下印钞工厂 · Soi 17

0.2.10-dev 面向 Apple 芯片 Mac 的 25% 试玩验收。按 V1.2 设计文档开发，固定酒吧开局。设计文档原件单独存放在私人项目页，未打进游戏。

## 下载试玩

在本次提交对应的 Actions 页面确认 build 和 apple-silicon 均为绿色，下载 Soi17-0.2.10-Mac 开头的产物。解压外层归档，内含 Soi17-macOS.zip、SHA256SUMS.txt 和验证日志。再解压内层 ZIP，打开《地下印钞工厂》。这是临时签名的内部测试版，未进行 Apple 公证。macOS 可能阻止启动。不要关闭系统安全功能。若启动被拦截，请记录提示和系统版本。

## 第一班怎么玩

先到工厂，打开「今日加单」。夜市急单限时 26 游戏分钟，红匣完成两批加 ฿95。双店联单限时 32 游戏分钟，青轮和红匣各交一批加 ฿175。可以先跑青轮，第一批入账后立刻改派红匣。请把阿猜走路的时间也算进去。

每天只能接一份，接单即开始计时。接单前已交付的订单不计入目标，未完成的进度仍保留。截止那一刻及之后交付只结基础款。奖金记入账本，下一天重新开放接单。首单完成后工人继续值守，休息需要主动安排或等到过劳。旧版存档首次加载时默认没有加单。

## 云端工作流

.github/workflows/soi17.yml 在 codex/soi17-mvp 及其带连字符后缀的分支推送时运行。先用 Linux 云端环境和 Godot 4.4.1 运行规则与交互测试，采集两档分辨率的截图，导出候选包并独立启动其中的 PCK。再在 macOS 云端检查 arm64、签名、图形界面交互、跨日结算以及重新打包后的独立启动。只有最终的 Soi17-0.2.10-Mac 产物是交给玩家的候选版本。Soi17-evidence 存放日志与画面，人工验收需复核截图、跟随、点击、帧率等。

正式 Developer ID 签名及 Apple 公证尚未配置。工作流不使用个人证书、不发布 Release。未运行或任何失败都要单独记录。

## Blender 资产构建

在项目根目录使用安装了 NumPy 的 Blender 运行 `blender --background --factory-startup --python-exit-code 1 --python tools/workshop.py`，然后 `godot --headless --import`。可编辑场景和预览位于 build/models，游戏加载 models/Workshop.glb。云端流程已自动执行这些步骤。

## 云端启动

使用 Godot 4.3 或更高的兼容 4.x 标准版，图形模式为 GL Compatibility。让 godot 指向云端安装的引擎，或给检查脚本设置 GODOT_BIN。图形检查需要支持 OpenGL 的显示服务和中文字体。所有命令均在 project.godot 所在目录执行。

1. 先运行 bash tools/cloud_check.sh。它检查工程导入、探索入口、场景往返和经营规则，保留 build/ 下的日志。脚本返回失败时先定位第一个错误。
2. 在图形环境执行 godot --path . -- --m1。只看三层往返、巡视、跟随和手动日夜。
3. 执行 godot --path . 进入经营试验。默认从下午四点和 ฿3000 开始。1× 下每两秒走一分钟。切层、开卡和打开账本不会暂停，无离线收益。
4. 用 godot --path . --resolution 1280x720 --script res://tests/capture.gd 采集画面，改成 1920x1080 再采集一次。核查 build/evidence 下图片实际尺寸及内容。需另录跟随与切层视频。
5. 在装好与引擎匹配的导出模板、Bash 和 Python 3.9+ 的云端执行 bash tools/package_macos.sh --graphics。目标为 build/Soi17-macOS.zip，检查脚本会读取 ZIP、Info.plist、可执行文件的 arm64 架构和游戏数据包，检查 ZIP 执行位，再在隔离目录用云端 Godot 加载导出的 PCK，输出 SHA-256。请核对 build/pack-check.log 以及本次打包成功消息，只交付该次校验通过的包。这是导出候选包，后续须完成 apple-silicon 作业。

## 首班操作

街头点击店门或双击店面，酒吧点击右侧楼梯。右下角可直接进酒吧、下楼或回酒吧。酒吧返回街道请打开左上角「管理」。Tab 开关管理菜单，Esc 优先关闭菜单。地图固定朝向。滚轮和管理菜单的加减键可选 100%、120%、150%、200%。双击阿猜跟随，F 聚焦已选目标，空格恢复全景。小房间全景下保持静止。放大时跟随受地图边缘限制。Esc 先关卡片，再解除跟随。C 调整侧墙，L 切换照明。

先派阿猜去青轮。趁进度未满改派红匣，确认青轮暂停。红匣完成一批自动收款 ฿125，青轮每批 ฿240。工作时长分别是 9、15 游戏分钟，移动另计。每台设备第五批后需检修。过劳自动去休息，恢复后手动派工。奶茶单在开局 25 游戏分钟后出现，30 分钟内可花 ฿35 降低疲劳，超时自动婉拒。查看账本，午夜结算日薪、酒吧和设备维护共 ฿445。以上数值均为试验参数。

存档保存在 Godot 的 user://soi17.sav。读档需确认。上一个可用版本从账本里的备份按钮恢复。损坏的槽位不会自动覆盖当前进度。

## 代码分工

- scenes/main.tscn 和 scripts/main.gd 负责入口、点击命令、切层与展示同步。
- scripts/camera 和 scripts/art 负责镜头和程序化场景。详细清单见 docs/ASSETS.md。
- scripts/core/simulation.gd 持有固定步状态，scripts/core/save_slot.gd 负责版本、校验和、临时文件和备份。
- scripts/ui/hud.gd 负责中文卡片与事件。data/opening.json 定义固定开局。
- tests 和 tools 负责验证、截图和 macOS 打包。已做检查与限制见 docs/ACCEPTANCE.md。
