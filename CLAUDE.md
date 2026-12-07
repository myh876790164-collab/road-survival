# 全民穿越公路求生 3D 版 — 开发说明（给 Claude 看的）

## 叫法（2026-12-04 起，照网页版）
- 资源 `scrap` 在界面上叫「零件」（废土货币）；车辆改装用的零件（`D.PARTS`、`car.inv`）叫「改装件」。别再写「废料」。

## 关于用户
- 说中文，几乎没有编程经验：用大白话解释，所有回复用中文。
- 代码和技术全交给 Claude；用户只提想法、看效果。
- 计划和问卷在网页版仓库：`C:\Users\myh87\Projects\bonfire-camp\tasks\公路求生3D移植-开发计划.md`、`…-计划问卷.md`。网页版在 `bonfire-camp`，数值、台词、像素图都可以从那里搬。

## 技术
- Godot 4.7.2，路径 `C:\Users\myh87\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe`。只用 GDScript（C# 版不能导出网页）。
- 所有东西用代码搭（`main.tscn` 只有一个根节点）；脚本之间用 `preload` 常量引用，不用 `class_name`。
- 画风已定：**低多边形 3D**（2026-12-04 用户选的；2.5D 像素纸片已删掉）。
- 坐标：公路沿 +X 方向无限延伸，车道 z = -3.5 / 0 / 3.5；1 单位 = 1 米。调数值改 `scripts/data.gd`。
- 加了新图片要先导入：`Godot…console.exe --headless --path . --import`。

## 安装包和手机（2026-12-07）
- Windows：`sh tools/build_win.sh` → `build/RoadSurvival3D-Setup-版本.exe`（导出模板在 `%APPDATA%\Godot\export_templates\4.7.2.stable`，只解压了 Windows 64 位和 iOS；Inno Setup 在 `C:\Users\myh87\Tools\InnoSetup`）。版本号改 `project.godot`、`tools/setup.iss`、`export_presets.cfg` 三处。
- iOS：`.github/workflows/ios.yml` 在云端 Mac 上打没签名的 ipa（手动点 Run workflow；改了 ios.yml 推上去也会自动跑）。云端 Mac 的 Xcode 不能比 Godot 模板用的旧（4.7.2 要 Xcode 26）。仓库：github.com/myh876790164-collab/road-survival。在 Windows 上能试到「导出 Xcode 工程」这一步：`--export-release iOS build/ios/RoadSurvival3D.ipa`。给用户的步骤在 `tasks/安装包说明.md`。
- 存档文件夹是 `%APPDATA%\RoadSurvival3D`（`_move_old_save()` 第一次会从旧位置抄过来）。
- `main.phone`：手机，或者测试参数 `phone`（电脑上假装是有刘海的手机）。手机用自带字体 `assets/font/NotoSansSC.ttf`（新 iPhone 的苹方读不了）、默认中画质、没有 SSAO / 全屏 / 退出按钮。测手机画面：`Godot…console.exe --path . --rendering-method mobile --resolution 1560x720（或 540x1170）-- fresh testsave phone shot=… at=5`。
- 避开刘海：`CanvasLayer` 下面铺满的 Control 会自动缩进（`_safe_one`），里面铺满的 ColorRect 自动补满全屏；所以新界面的根节点照常用 FULL_RECT 就行。
- 触屏：左下角摇杆、单指转镜头、两指缩放；`tools/touchtest.gd` 模拟手指测试。车身喷了新字要重新跑 `tools/make_font.py`（笔画重叠的字 TextMesh 画不出来）。

## 改装件
- `data.gd` 的 `PARTS`：每个零件 kinds（能装的挂载点类型：roof / front / side / rear / engine / tires / chassis）、tmin / tmax（品阶范围）、look（外观，parts2.gd 按它画）、weapon（type：mg / shotgun / cannon / flamer / pierce / chain / rocket / grav；res = 用什么资源，use = 每发用多少）。
- 零件数值在 `car.apply_mounts()` 里汇总（正面数值按品阶放大）。

## 聊天室
- 台词数据在 `data/chat.json`（从网页版 roadchat*.js 导出：在网页里执行 JS，把 RC_ARCH / RC_VIPS / rcBuildNpcs() 等 JSON.stringify 后发回本地保存）。以后导出游戏时要在导出设置里把 `data/*.json` 加进「非资源文件」。
- 测试参数：`chat`（打开聊天面板）、`chatfast`（世界事件马上来）、`chatdrop`（来一个空投并自动去抢）、`trade`（打开商人交易）、`extort`（铁颅帮勒索对话框）、`gang`（铁颅帮马上来袭）。

## 副本
- `scripts/dungeon.gd`（规则、主题、场景）+ `scripts/dun_ui.gd`（界面）。主题在 `THEMES`（hp / dmg = 怪物倍数，wave = 刷怪间隔，npc_goal = 别人完成目标的速度，regions = 在哪些地区出现）。
- 进副本时公路（`road`）隐藏并停掉、怪清空、天气收起来；车 `dun_drive`（stop / go / boost）接管速度、不耗油；`block_x` = 被大门 / 能量核心挡住。出来时车回到进副本前的位置，副本里不存档。
- 副本专用怪在 `monster.gd` 的 KINDS 里标 `dun`（block = 挡路，boss = 首领，lit = 要车灯照才吃满伤害）；首领用 `pace` 跑在车前。
- 测试参数：`dun=主题`（trial / mine / ghost / fort / abase，马上进一场）、`dunfast`（比赛只有 40 秒、结算后自动回公路）、`dunalarm`（马上拉响传送警报）。截图时会打印 `dun=` 状态（名次、分数、各家分数）。跑整场用 `TMO=150 sh run_test.sh 名字 dun=fort warp=4 at=225`。

## 开始界面、人物和装扮
- 打开游戏先到开始界面 `scripts/title.gd`（继续游戏 / 新游戏 / 退出；背景是 3D 小场景，车用 `show_car.gd` 摆设）。新游戏：`look_ui.gd` 创建人物（24 款 + 名字）→ 选车 → `_start`。
- **用户要求：人物开局选定，游戏里不能再换人物。衣服不是随便自定义，而是像车辆零件一样「收集」**每件衣服有效果（2026-12-05 做的，见下）。
- `scripts/clothes.gd`：服装图鉴（从 24 款人物身上的衣服 + 别的颜色自动生成，约 130 件，id 固定）、8 个穿衣位置（上衣 / 下装 / 鞋 / 头饰 / 眼部 / 颈部 / 耳饰 / 手部）、品阶、风格标签（不同建筑出不同风格：`BUILDING_TAGS`）、`roll()` 掉落、`dress()` 人物穿上衣服的样子。来源：搜建筑（30%）、副本冠军 60% / 前三 25%、商人卖一件。多余的可以拆成零件。
- **衣服效果**（`clothes.gd` 的 `EFF_STYLE` / `EFF_UNIT` / `SETS`）：款式决定加什么（上衣 ×1.5），品阶越高加得越多；同一种风格穿够 4 件触发套装（休闲 / 工装 / 战术 / 体面 / 舞台 / 医护 / 科研，鞋子算所有风格）；`EFF_CAP` 是上限。主角用 `hero.ce()` 取合计（换衣服自动重算），接在：减伤、防辐射、血量上限、回血、随身武器伤害和攻速、走路速度、需求下降速度（hero.gd），搜建筑速度、搜到的东西和改装件概率（main.gd `finish_search`），研究速度（car.gd `_research_progress`）。效果只按图鉴算，不存档。
- 主角存 `hero.look`（人物）+ `hero.wear`（位置 -> 衣服）+ `hero.closet`（衣服 -> 件数）；`hero.dressed()` = 现在的样子。衣柜界面 `scripts/wardrobe_ui.gd`（按 L）。
- `scripts/looks.gd`：`LOOKS`（24 款人物）、`TOPS / BOTS / ACCS / COLORS`（衣服种类名字和颜色）、`build()` 搭 3D 小人、`icon()` / `icon_look()` 像素头像、`for_person(id)`。
- 测试参数：`title`（显示开始界面）、`title newgame`（直接点新游戏 → 创建人物）、`look=f5`（人物）、`clothes=all` / `clothes=20`（收集全部 / 随机 20 件）、`wearf=f5`（穿上 f5 那套）、`cloth`（搜建筑必出衣服）、`wearset=mil`（每个位置穿上这种风格最好的衣服并打印效果）、`wardrobe`（1 秒后打开衣柜）、`pick`、`pickveh`。截图时打印 `look=人物/上衣 closet=件数`。

## 仪表盘
- `scripts/dash.gd`：左上角仪表盘（`_draw` 画），风格由 `style()` 按车的配置决定（analog / lcd / tech / mil / holo）。燃油、电力、废料、弹药只显示在仪表盘上，下面的文字行只剩食物 / 水 / 药 / 外星晶体。
- 测试参数：`dash=holo`（强制某种风格）。

## 空间核心
- 车内的东西（家具、主角、宠物、灯、热气）都挂在 `car.inner` 下面；装了空间核心时 `inner` 和挂车区域的 root 一起缩小（`space_s = 1/√倍数`），格子数按比例变多（`_set_space()` 会把家具按原位置重新摆）。

## 车厢区域
- 家具按「区域」放：0 = 主车厢，1 = 挂车车厢（`car.zones`）。主角、宠物都用主车厢坐标，挂车区域的位置用 `car.furn_pos(e)` / `use_spot(e)` 换算（加上 `off`）；地板高度用 `car.floor_y_at(x)`。

## 宠物
- `scripts/pet.gd`：`_pick()` 按优先级挑事做（迎接 → 吃 / 讨吃的 → 睡 → 讨吃的 / 依偎 → 晒太阳 → 猫爬架 → 玩具 → 打盹 → 自己玩 → 跟着主人 → 闲逛）；`_react()` 让它在主人做饭 / 坐下时放下不要紧的事凑过去。刚收养调 `run_in()`。
- 主人叫它（`hero.act` 是 pat / playpet）时宠物进入 `with`（`pet._with()`）：摸摸凑过来、追 `hero.ball`、逗猫棒前扑。主角其他新动作：`coffee`（接咖啡）→ `sip`（坐着喝）、`game`（电脑打游戏，屏幕材质临时换掉，`_clear_props()` 收尾）。
- 测试参数：`do=playpet|pat|coffee|game`（1 秒后让主角去做）、`pet=cat|dog`、`petlog`（每 2 秒打印「PET 宠物动作 主角动作」）、`hneed=hunger:20,fun:10`（主角需求）。

## 空间折叠 / 电动三轮车
- `car.fold_lv`（0~3）、`car.fold_items`；`FOLD_MUL` 乘到 `_set_space()`；`_fold_style()` 画银白地板。`car.use_fold()` 返回 "trike" 时 `main.evolve_trike()`：存档 → `resume_msg` → `reload_current_scene()` → `_ready` 直接读档进游戏。
- 车型 `trike` 在 `vehicles.gd` 的 VEH 里，但不在 ORDER（开局不能选）；它和 `ebike` 一样是骑的（meta `bike`），仪表盘是液晶码表。
- 测试参数：`fold=1`（给模块）、`foldnow`（1 秒后马上用一个）。例：`veh=ebike fold=1 foldnow roof zoom=9 at=6`。

## 机械臂 / 挂机
- 零件 `arm` 带 `armsearch` → `car.arm_search`。`main._arm_tick()`：自动驾驶或挂机时，建筑在刹车距离（v²/40）附近就锁车，停稳后搜 `info.time × 0.8`，完了调 `finish_search()`。危险建筑刷怪是 `main._danger(b)`。
- `main.afk` 挂机：`_afk_tick()`（保持自动驾驶、自动修车、W/S 退出）；`ask()` 挂机时自动选（有第 3 个元素 true 的选项优先，勒索选交钱，否则选最后一个）；副本结算后自动回公路。测试：`mount=side_l:arm:4 afk warp=4 at=240`。

## 车辆升级（tasks/车辆升级路线.md）
- `scripts/vpath.gd`：`PATHS`（bio / tech / train：名字、说明、每级加成 `bonus()`、解锁表 `unlocks` = [等级, 种类, 说明, 做好了没]）、`need(lv)`、`kill_xp()`、`dungeon_xp()`。`scripts/upgrade_ui.gd`：按 U 的界面。
- `car.vlv / vxp / vpath`，`car.add_vxp()`、`car.upgrade(path)`；加成在 `apply_mounts()` 末尾套上（`vp_gen` 在 `_power()` 里加）。新做好一项解锁就把 `unlocks` 那一行第 4 个元素写 true。
- 路线外观在 `car._path_visuals()`（每次 `apply_mounts` 重建，能变透明的部分用 `_path_fade()` 登记）；生物路线 `_bio_visuals()`、能力 `_bio_tick()` / `on_kill_path()`、潜地在 `take_damage()`。火车路线 `_train_visuals()`、`_train_tick()`、车厢 `carriages`（持久节点，不在 path_vis 里；`_ensure_carriages()` → `_relayout()` 重划家具区域，区域顺序：主车厢、挂车、车厢；有车厢就不能挂挂车；炮台挂点 car_roof1/2 在 `apply_mounts()` 开头按等级加）。科技路线 `_tech_visuals()`、`_tech_tick()`（相位护盾在 `take_damage()` 的护盾那段、无尽能源是 `free_energy`、空间折叠写在 `vpath.bonus()` 的 space 里）。路线专属改装件在 `D.PARTS` 标 `path` / `plv`（`D.random_part()` 不会抽到），路线家具标 `need_path`。
- 测试参数：`chp=50`（车耐久）、截图会打印最近 6 句 `SAY`。
- 测试参数：`vxp=200`、`vpick=bio`（1 秒后用经验升一级）、`vlv=5:tech`（直接设等级和路线）、`upui`（打开升级界面）；截图打印 `vlv= vxp=`。

## 用电
- `car._power()`：家具 `power` 每秒耗电；带 `use` 的（床、电视、医疗舱……）只有主角正在用（`hero.use_e` + 动作）时全功率，否则 10%；`lamp` 乘夜晚程度；电脑另算 `pcw`。天气浓度 > 0.3 时太阳能 ×0.4。`car.pow_net` = 每秒净发电，仪表盘显示 /分钟；截图打印 `pnet=`（每分钟）。测试 `do=tv`、`do=sleep`。

## 研究和电脑
- 家具 `laptop` / `carpc` 带 `pc`（研究速度倍数）和 `pcw`（算的时候每秒耗电）。`car.job_spot()`：有研究 → 最好的电脑（没有就工作台）；有制作 → 工作台。`car.work(dt, 家具)` 按地点推进。
- `car._auto_research()`：有电脑、有电、主角没坐在电脑前（`hero.at_pc`）→ 研究按 0.5 × 电脑倍数自己推进（`car.pc_auto`）。`hero.go_research()` 给研究页的按钮用。
- 测试：`furn=bed:0:0:0,kitchen:7:0:0,laptop:4:3:0,bench:8:3:0 res=scrap:200 research=elec`（看主角去电脑前）；再加 `manual gas`（主角开车，电脑自己算）。

## 驾驶座
- `car.must_drive()`：没开自动驾驶、不在副本、没停车搜索、车没坏 → 主角要坐驾驶座。`hero.seated` 时主角挂在 `car.body` 上（不在 `car.inner`），位置是 vehicles.gd 给的 `car.get_meta("seat")`；电单车有 meta `bike`。车停稳 1.2 秒后 `_unseat()` 回到 `car.cab_door_inner()`。
- 驾驶室（`vehicles._cab`）是空心的，顶和侧墙用 `_fade_part` 登记，看车内时变透明。
- 测试参数：`manual gas`（手动开车一直踩油门）、`gas=4`（4 秒后松油门，车慢慢滑停）；截图打印 `seated=`。

## 画面顺滑（防抖）
- 项目开了物理插值（`physics/common/physics_interpolation`）：会移动的东西（车、怪、主角、宠物、副本）都要在 `_physics_process` 里改位置；只改颜色 / 透明度的可以放 `_process`（暂停的界面里也要变的必须放 `_process`）。
- 镜头在 `_process` 里跟车，自己关掉插值，看的是 `get_global_transform_interpolated()`。传送车以后要 `car.reset_physics_interpolation()` + `cam.snap()`。
- 镜头晃动（`car.shake`）按伤害大小给，平滑地晃；别再给小伤害加大晃动（以前每口都晃、每帧乱跳 = 「车狂抖」）。
- 测试参数 `jitter`（或 `jitter=45` 限帧）：截图时打印车在屏幕上每帧的抖动（波动 < 0.5 像素算稳）。

## 测试
- `sh run_test.sh 名字 参数…` → 运行游戏，到时间后截图到 `shots/名字.png` 并退出，同时打印报错。
- 每次测试自动带 `fresh testsave`（新开局、用测试存档 `save_test.json`，不碰正式存档）。
- 参数：`at=秒`（截图时间，改装界面暂停时也有效）、`roof`（看车内）、`zoom=米`、`yaw=弧度`、`time=0~1`（0.85 = 夜里）、`manual`、`warp=倍速`、`search`（见到建筑就自动去搜）、`garage`（2 秒后打开改装界面）、`giveall`（每种零件给一个，品阶随机）、`mount=挂载点:零件:品阶,…`（如 `front:plow:5,side_l:mg`，品阶 1~6，不写 = 2 普通）、`res=food:0,ammo:5`、`weather=sand|rain|rad`（马上来这种天气）、`kind=brute`（只刷这一种怪）、`near=12`（怪在车前多少米刷出）、`km=5`（假装已经开了 5 公里，解锁后期怪）、`furnish`（2 秒后打开布置界面）、`ghost=tv`（布置界面里拿着一件家具）、`nofurn`（车里一件家具都没有）、`furn=bed:0:0:0,tv:3:4:2`（家具:格子i:格子j:朝向）、`building=camp`（路边只出这一种建筑）、`nohud`（藏起界面，截图看得清楚）、`bench` / `bench=craft`（2 秒后打开工作台 / 直接到制作页）、`learn=arms,precise`（直接学会这些研究）、`research=arms`（开始研究）、`craft=mg:3`（排一个制作）、`veh=garbage`（用哪辆车：courier / garbage / ebike / pickup / icecream；测试不写 = 快递车）、`pick`（显示创建人物 → 选车界面）、`trailer=rv2`（挂上挂车）、`tfurn=bed:0:0:0,…`（往挂车里摆家具）、`trlui`（打开改装界面的挂车页）、`hhp=30`（主角血量）、`hand=rifle` / `suit=powerarmor`（主角装备）、`gearui`（2 秒后打开「主角装备」页）、`pet=dog|cat`（开局就有宠物）、`stray=cat`（搜完民居 / 农场必定遇到流浪猫）、`autoanswer`（弹窗自动选第一个）、`region=4`（直接开到第几个地区：0 荒漠 1 废墟 2 森林 3 辐射 4 冰原 5 外星；可以写小数，如 0.95 = 快到废墟）。

## 路线图
- 补齐网页版功能的步骤在 `tasks/补齐网页版功能.md`，按顺序做，做完打勾 + 写一行进度日志。
- 查单个脚本语法：`… --headless --path . --check-only --script res://scripts/xxx.gd`。
- 驾驶辅助（2026-12-05）：`main._pedal()` 油门 / 刹车按钮用 `Input.action_press/release`（和按键完全一样）；`main.auto_stop` + `_auto_stop_tick()` 遇到没搜过的建筑按刹车距离 v²/40 提前锁车（`pending_search`），跳过危险建筑、副本、挂机和机械臂自动驾驶；存档键 `auto_stop`。
- 虫巢（车辆路线深化第 1 步，路线图 `tasks/车辆路线深化.md`）：`scripts/brood.gd`（`KINDS` 五种虫子，`ready` = 做好了没；`cap()`、`max_hp()`、`dmg()`、`evo_cost()`、`kill_bio()`）、`scripts/brood_ui.gd`（按 J）。车上 `car.brood`（品种 -> {n, lv}）、`car.hatch_q`，`_brood_tick()` 管孵化和让场上常驻虫子数量跟 brood 一致；`queue_hatch()` / `evolve()` 返回失败原因；`minion.gd` 的 `persistent` 区分常驻虫和虫群风暴的临时虫。资源 `bio`「生物质」。`minion.gd` 按 `kind` 分行为（worker 搜建筑 `start_job`、acid 车顶吐酸、flyer 盘旋 + 远征、tank 车前顶怪）。工虫由 `car._dispatch_workers()` 派，正在搜的建筑记在 `car.bug_busy`（主角 / 机械臂 / 自动停车都跳过）；工虫搜完调 `main.finish_search(b, "工虫")`（不解锁车、不遇流浪猫狗）。飞虫远征 `car.send_flyer()` / `car.expeds` / `_exped_tick()`。测试参数：`bugs=warrior:3:2`（可以写多次）、`hatch=warrior`、`sendfly=5`、`brood`（打开界面）、`furn=hatchpool:0:0:0`。
- 空间门舱室（车辆路线深化第 3 步）：`vpath.ROOMS`（id、名字、解锁等级、格子数、灯色、地板色）。`car.rooms` 由 `_ensure_rooms()`（在 `apply_mounts` 里）建，舱室节点挂在 `inner` 下的远处（`ROOM_X` 300、`ROOM_Y` 80，每个隔 `ROOM_GAP`），下面有一片星空虚空，墙用 `_fade_part(..., center)`（按舱室中心算朝向、不投影子）。区域都有 `key`（main / trl / car0.. / room_xxx），`furn_save` 存 `zk`，`furn_from` 按 key 找区域（挂车挂上卸下编号会变），摆不下先试 `_auto_room_place()` 再进仓库；所有重划区域走 `_rebuild_zones()` / `_relayout()`。走路：`car.portal_goal(node, 目标)`（hero / pet 的 walk 用）——目标在门另一边就先走到 `gate_pos(realm)` 再瞬移；`realm_of(x)` = -1 车里 / 舱室序号。看舱室：`main.set_view(k)` / `cycle_view()`（V），`cam.focus`；`car.view_room >= 0` 时 `is_roof_open()` 为真。布置界面顶上 `tabs`。舱室里 `can_place` 不让挡空间门。测试参数：`view=0`、`furn=bed:1:1:0:1`（第 5 个数 = 区域编号）；截图打印 `rooms= realm= zones= fz=`（家具@区域）。
- 舱室功能（第 4 步）：`car.has_room(id)`；生活舱 / 舰桥加 `comfort()`，能源舱加 `power_cap()` +200 和 `_power` 发电，温室舱在 `_produce`（`green_t` / `green_w`），实验舱在 `_research_progress` ×1.5，舰桥在 `_tech_tick` 保持 2 架 `scripts/drone.gd`（`car.drones`）。舱室 +x 那头多出 `ALC` 宽的凹室放 `_room_decor()` 摆设（不在家具格子里）。`vpath.ROOMS` 的 `d` = 功能说明（切换舱室时提示）。截图打印 `drones= pcap= comfort=`。
- 列车编组（第 5~7 步）：`car.consist = [{uid, type}]`（`consist.gd`），uid 不随顺序变，家具区域 `car_<uid>`、挂点 `gun<uid>a/b` 都用它；改了 consist 后调 `apply_mounts()`（里面 `_ensure_carriages()` 重造）。挂点类型 `heavy` 用 `D.fits(id, kind)` 判断能不能装。车间设备是 `FURN` 里 `shop: true` 的家具 + `Consist.MACHINES`。测试参数：`vlv=10:train consist=pass,gun,shop mount=gun2a:h_rocket:4 zfurn=car_3:ammofac:0:0:0 consistui`（`consistui=ops` 自动造 / 换 / 挪 / 拆一遍）。
- 武器开火：`car._pick_target(w)` 选目标、`car._fire(w, 目标, 倍数)` 开一炮；会飞的炮弹在 `shell.gd`，爆炸画面用 `Shell.boom_fx()`。

## 手机竖屏
- `main._layout()`（窗口变大小时调）：竖屏 `main.portrait = true`，画布宽 680。新面板 `add_child` 后调 `main.fit(panel, 竖屏要多宽, 占屏幕几成)`，横着排的盒子用 `BoxContainer` + `main.flip(盒子)`。测试：`sh run_port.sh 名字 参数…`。
- 语法检查：`sh tools/check.sh car main`（没问题就没输出）。

## 美术和内容大更新（2026-12-07，记录在 tasks/美术和内容大更新.md）
- 用户的长期要求：**不用停下来等「继续」**，自己接着移植网页版、改进画面，直到额度用完。
- 地形 `scenery.gd`：`ground()` / `cover()` / `paving()`；地表高度用 `height(x, z, amp)`。
- 建筑：本体在 `buildings.gd` / `road.gd`，细节由 `Decor.add(类型, 节点, 段号)` 按 `SPEC` 表加（body、roof、win、door、sign、junk、pad）。新建筑要在 SPEC 里加一行。建筑那段路北边护栏留口子、不立电线杆。
- 怪物模型 `monster_looks.gd`：`build()` 返回 false 就用 monster.gd 里的老画法。腿 / 胳膊 / 翅膀 / 节放进 `m.legs / arms / wings / segs`，动画在 `monster._animate()`。受击闪白用 `material_overlay`。
- 家具 `furniture2.gd` 并进 `F.FURN / F.ORDER`；`wall` 字段 = 贴墙层（"wall" 挂件 / "paper" 墙纸），不占地板。家具加成用 `car.furn_sum("字段")`。
- 事件 `events.gd`：`_spawn_event` 抽一种、`_mk_xxx` 画外观、`_open` 弹选项（第 3 个元素 true = 挂机时选它）。
- 声音 `sound.gd`：`main.snd.play("名字", 位置)`。`main.say()` 会按 `SAY_SND` 里的关键字自动配提示音。新声音在 `_make_all()` 里加（后台线程算，约 0.3 秒）。测试截图时默认静音。
- 设置 `main.cfg`（vol / amb / dmg / gfx / full）存 `user://settings.cfg`；改完调 `apply_cfg()`。
- 伤害数字：`main.pop_text()`。
- 测试参数：`event=wreck|distress|trader|drop|alien|radio`、`block=米`（前面多远出路障）、`stuck`（车瘫又没零件）、`px=60`（停在第一座建筑门口）、`mshow`（怪物陈列）、`showroom=0|1|2`（家具陈列）、`menu=set|log|help`、`log`（把游戏消息打印出来，长挂机测试很好用）、`perf`（帧率）、`save`（2 秒后存档）、`sound wavdump`（导出合成的声音到 shots/snd，加 `--audio-driver Dummy` 就不出声）。
- 长挂机测试：`veh=courier log perf warp=8 at=520 mount=side:arm:4,rear:arm:4 afk res=scrap:400 km=6`。别同时加 `furnish`（会打开界面暂停游戏）。

## 半联机对战（2026-12-07，记录在 tasks/半联机对战.md）
- 不做真人实时联网。`arena.gd`：`snap()` 车 → 数据，`encode / decode` 对战码，`clean()` 检查别人的数据（**新加的字段一定要在这里检查**），`est()` 估战力（改了 `car.apply_mounts()` 的耐久 / 减伤 / 武器算法要一起改）。
- 开打：`dun.start_duel(数据, 来源)`，借用试炼场场景；`dun.dueling()` = 正在对战。双方伤害都乘 `dun.duel_k`（按双方实力算，一场约 45 秒，60 秒后越来越大）。
- 对手 = `rival.gd`（挂在 monsters 下的「怪」）+ 一辆 `car.gd`（`ghost = true`）。武器打谁用 `car.foes()`，别直接写 `main.monsters`。ghost 车不能碰 `main.res`。
- 正式服务器在 `SERVER`；`_proxy()` 读 Windows 系统代理（workers.dev 国内直连不通）。测真服务器：`arena=net`（上传 → 找对手 → 删除）。
- 积分和名单存 `user://arena.json`（测试存档时不读不写）。
- 测试参数：`duel=0~7|me`、`dodge`（自动躲红圈）、`arena`、`arenatest`（对战码检查）、`arena=net arenaurl=http://127.0.0.1:8199`（先跑 `python tools/arena_server.py`）。量胜负别用 `warp`（快进时射速快的武器会变弱）。

## 车辆美术（2026-12-07 重做）
- `meshkit.gd`（MK）：`MK.make(父节点, 缓存名, func(m): m.box / prism / cyl / ball / tube / text …, 原点离地高度, 泥灰浓度)`，同名只算一次，**会影响造型的参数（车型、等级、左右）都要写进缓存名**。材质：p 旧漆（锈斑 + 褪色）、c 干净漆、m 金属、r 橡胶布木、g 玻璃、e1~e4 发光。`prism` 的 z0 要小于 z1（左右对称时用 minf / maxf）。`MK.bake()` 把 LP 拼的东西合并磨边，`parts2.gd` 的改装件都自动走它。
- `veh_art.gd`：墙和顶用 `car._fade_part` 登记；家当用 `_gear(car, 挂点, …)`，那个挂点装了改装件就自动收起来；`_tag(car, "cab" / "skin", …)` 的部分在火车头路线 / 包上外壳后收起来（`car._deco_visuals()`）。
- 尺寸规矩：车厢墙外的细节不超过 +0.05（路线外壳盖在 +0.1），车顶细节不超过 0.1（挂点在 +0.09）。
- `show_car.gd` 要有 `deco`、`_fade_part`（摆设车、事件车、副本里别人的车都用 `Vehicles.build`）。
- 测试参数 `closed`：拉近看外观时车顶不自动打开，如 `veh=courier at=3 time=0.4 zoom=7 yaw=0.5 pitch=-20 manual nohud closed perf`。
