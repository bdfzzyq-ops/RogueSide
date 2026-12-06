# RogueSide

俯瞰（top-down）2D **动作 Roguelike** 原型，Godot 4.7。
八方向移动、鼠标瞄准射击、房间图推进、局内外双层成长 —— 移动与攻击手感参照《元气骑士》。

- **3 名角色**：游侠 / 武士 / 法师（各有特质、位移、初始武器、皮肤）
- **25 把武器**：远程、近战、法杖、弓，附族系专属件（哥布林 / 木乃伊）
- **六档品质**：普通 / 精良 / 高端 / 史诗 / 传说 / 神话，铁匠只能升到高端
- **两大关 + Boss**，房间图 = 关卡（`Design` 里的 DAG 落地成代码）
- **自动验收测试**：29 组 / **3085 项断言 / 0 失败**，一条命令全绿

> 工程内的 `Design/` 是设计权威文件，`scripts/` 与 `scenes/` 是代码事实。
> 两者冲突时以代码为准（历史裁决见 `规范冲突记录.md`）。

---

## 技术栈与环境

| 项 | 值 |
| --- | --- |
| 引擎 | Godot **4.7**（Forward+） |
| 主场景 | `res://scenes/main_menu.tscn`（大厅 → 开局） |
| 基础分辨率 | `640×360` 视口，窗口 `1280×720` |
| 缩放 | `stretch/mode="viewport"` + `scale_mode="integer"`（禁止分数倍缩放） |
| 纹理过滤 | 最近邻（`default_texture_filter=0`），像素画不糊 |
| 自动加载 | `App` → `scripts/app.gd`（存档 / 设置 / 测试环境切换的唯一入口） |
| 存档 | `user://`；跑测试时 `App.use_test_environment()` 把它重定向到临时文件 |
| 依赖 | 无第三方插件。字体 Fusion Pixel 12px（OFL-1.1，见 `assets/fonts/`） |

## 快速开始

```powershell
git clone https://github.com/bdfzzyq-ops/RogueSide.git
cd RogueSide

godot --path .        # 直接跑游戏
godot --path . -e     # 用编辑器打开（调参用）
```

- 首次被编辑器打开后会生成 `.godot/`（导入缓存，已进 `.gitignore`）。
- ⚠ **新增 `class_name` 之后必须先让 Godot 扫一次工程**（打开编辑器或跑一次 `--import`），
  否则 `--headless` 会报 `Could not find type` —— 缓存里没有那个类。

## 操作

可重绑定的 16 个动作（设置界面里可改，支持"恢复默认"）：

| 动作 | 默认键 | 说明 |
| --- | --- | --- |
| 移动 | `W` `A` `S` `D` / 方向键 | 八方向，移动方向与瞄准方向互相独立 |
| 攻击 `fire` | 鼠标左键 | 射击 / 近战挥砍 |
| 次要开火 `secondary_fire` | 鼠标右键 | 法球环 / 蓄力类武器的第二形态 |
| 位移 `dash` | `Space` / `Shift` | 带无敌帧 |
| 换弹 `reload` | `R` | 弹匣类武器 |
| 切换武器 `swap_weapon` | `Q` / 滚轮 | 双武器槽 |
| 交互 / 拾取 `interact` | `F` | 门、箱子、商人、铁匠、祭坛 |
| 装备 / 背包 `inventory` | `B` | 拖拽整理、悬停看属性 |
| 丢弃 `drop` | `Q` | **仅在装备栏界面内**生效 |
| 使用手持物 `use_item` | `Z` | 消耗品 |
| 暂停 `pause` | `Esc` | 菜单第 4 项 = 重新开始本局 |
| 开发者模式 `dev_mode` | `F12` | 造敌 / 全量装备 / 跳关 |

> `restart` 保留在动作表里但默认无键位（重开走暂停菜单），这样它仍可绑手柄、且不会和 `reload` 抢 `R`。

## 系统一览

| 层 | 内容 | 代码入口 |
| --- | --- | --- |
| 大厅 | 立绘面板、收藏室、锻造台、商人、抽奖机、祈愿、皮肤选择、设置 | `scripts/ui/lobby.gd`、`scenes/lobby.tscn` |
| 局内 | 经验 → 升级三选一、装备强化、武器技能、DoT、完美通关 | `scripts/data/run_upgrades.gd` |
| 关卡 | 房间图（单向 DAG）、小地图、Boss 房、传送门转场 | `scripts/data/room_graph.gd`、`level1.gd` / `level2.gd` |
| 房间类型 | 战斗 / 精英 / 宝箱 / 休息（锻造）/ 事件（恶魔祭坛）/ 小游戏（老虎机）/ 商店 / Boss | `scripts/data/room_type.gd` |
| 成长（局外） | 角色 1~4 级固定加成、局外货币、抽奖、收藏统计 | `scripts/data/meta_progress.gd` |
| 装备 | 套装（含族属伤害管线）、合成、祈愿软保底、装配率 | `scripts/data/armor_set.gd`、`loot_library.gd` |
| 战斗件 | 血条 / 受击框 / 判定框 / 子弹 / 生成器，敌我隔离靠物理层 | `scripts/combat/` |
| 表现 | 14 张武器专属弹体贴图、23 套武器攻击音效、BGM、环境粒子、屏外指示器 | `scripts/audio/`、`assets/` |

## 目录结构

```
scripts/
├─ actors/       玩家 / 敌人基类 / 各族敌人 / Boss
├─ combat/       血量、受击框、判定框、子弹、子弹生成器
├─ components/   自动瞄准、武器槽、位移技能（检查器可调）
├─ data/         纯数据：武器库、角色、敌人、装备、关卡、房图、经济、存档
├─ level/        关卡主控、地面网格、镜头
├─ audio/        BGM / 音效调度
└─ ui/           大厅、HUD、背包、锻造、商店、抽奖、皮肤、结算…
scenes/          所有 .tscn（main_menu / lobby / main / 各屏 / 敌人 / 子弹）
tests/
├─ auto_test.tscn         无头验收测试入口
├─ groups/g01…g29_*.gd    29 组断言
└─ test_base.gd           公共断言基础设施
assets/          sprites / tiles / audio / fonts / fx（见 assets/README.md 的接口契约）
Design/          设计权威文件（需求、数值方向、问题清单）
.team/           开发协作层：任务板、决策记录、事实快照、交接卡
```

## 跑自动测试

```powershell
# 全量（29 组 / 3085 项）
godot --headless --path . res://tests/auto_test.tscn

# 只跑一组（组 id = tests/groups/*.gd 的 GROUP_ID）
godot --headless --path . res://tests/auto_test.tscn -- --group=g09_shop_boss_waves
```

退出码 `0` = 全绿，`1` = 有失败。最后一次权威全量基线：**检查 3085 项，失败 0 项**。

几个踩过的坑，改代码前值得知道：

1. **测试是顺序共享状态的**（同一棵场景树、同一局游戏）⇒ 单独跑某一组时，前面组的副作用不会发生，
   依赖前置状态的组可能单独跑不过。定位回归要跑全量。
2. **改完 `.gd` 先过 `--check-only --script res://...`** 再跑全量。一个 parse error 会让场景加载失败、
   `quit()` 不执行 ⇒ 进程挂住、零输出。（`Identifier not found: App` 是 `--script` 通道不注册 autoload 的已知假报）
3. **同一时刻只跑一个 Godot 实例**：两个实例会抢同一份 `user://_test_*.tres`。
4. **输出不要经管道过滤**（`| Select-String` 之类会缓冲）⇒ 卡住时看不到任何进度。重定向到文件再读。

## 像素美术契约（代码按此消费素材，程序侧不做缩放）

| 项 | 约定 |
| --- | --- |
| 画布 / 视口 | 640×360，`zoom = (1, 1)` ⇒ 1 世界单位 = 1 画布像素 |
| 地砖 | 32×32；房间 864×544（27×17 格） |
| 角色本体 | **36px 预算**（判定圆 r=14 = 28px，物理体 r=11 = 22px） |
| 杂兵 | 33 / 27px；近战范围 68；掩体 64 / 96 |
| 字体 | Fusion Pixel 12px，字号只有 12 / 24 两档；文字位置取整 |
| 取色 | 收敛到 `scripts/data/palette.gd` 单点，描边 `#0B0E17`（禁纯黑） |

素材尺寸、命名、动画帧名与"接在哪个节点"的完整契约见 [`assets/README.md`](assets/README.md) ——
改素材前先读它，否则会破坏像素完美。

## 文档索引

| 想了解 | 看 |
| --- | --- |
| 怎么从零搭这套模块 | [制作指南.md](制作指南.md) |
| 需求 / 玩法规则 / 数值方向 | [Design/](Design/00-索引.md) |
| 美术尺寸与调色板 | [美术规范.md](美术规范.md) |
| 规范与实现的冲突怎么裁决的 | [规范冲突记录.md](规范冲突记录.md) |
| 武器 / 装备数值速查 | [武器与装备速查.md](武器与装备速查.md) |
| 进度与路线 | [制作路线图与进度.md](制作路线图与进度.md) |
| Steam 上架注意项 | [Steam上架注意清单.md](Steam上架注意清单.md) |
| 跨会话协作、决策台账 D-001… | [.team/](.team/STATE.md)（开发过程记录，读游戏不需要） |

## 已知限制

- `build/`（Windows 试玩包，exe 118 MB + zip）**未入库**：需要出包时用工程自带的 `export_presets.cfg` 本地导出。
- 本仓库未附许可证文件；如需对外授权，请自行添加 `LICENSE`。
- `.team/` 与 `Design/` 是开发过程的原始记录（含历史漂移与已结案争论），按"留档不删"保留。
