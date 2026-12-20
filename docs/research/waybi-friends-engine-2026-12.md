# Waybi Friends 独立 iPhone 版：引擎选型与迁移方案（2026-12）

> 调研日期：2026-12-19。代码依据：`packages/waybi_friends`、`apps/mobile`、`apps/server`、`apps/web` 当前分支。
> 外部信息以文末「来源」为准；未能核实的内容标注 **未核实**。
> 评分与工期是基于"1 名开发者 + AI coding agents"的判断性估算，不是基准测试结果。

---

## 1. 结论与推荐

**推荐：不换引擎，继续用 Flutter。** 把 `packages/waybi_friends` 拆出为独立 App `apps/friends`（建议 Bundle ID `co.waybi.friends`）。
房间场景先沿用现有 `CustomPainter` 角色骨骼。等到要做家具摆放、更多场景、粒子效果时，只把房间这一块换成 **Flame**（`GameWidget`）。
Home Screen / Lock Screen 小组件、Live Activity 用原生 **Swift（WidgetKit / ActivityKit）** extension 实现；通知、StoreKit 2、Game Center 走成熟的 Flutter 插件。

老板提出的 Godot 我认真评估过（第 4.3 节）。结论是：**Godot 是很好的 2D 引擎，但对这款游戏不是最优解。** 决定性理由有五条：

1. **迁移成本差 2–3 倍。** 现有约 6,045 行 Dart 里，纯逻辑约 1,900 行（存档、时钟采样的作息、旅行、纪念品），有 12 个测试文件覆盖。Flutter 路线可以几乎原样复用；Godot、Unity、SwiftUI 路线都要全部重写，测试也得重写。
   - Flutter 达到"可上架"约需 **3–4 周**，补齐原生能力（小组件、Live Activity、IAP、Game Center）共约 **7–8 周**。
   - Godot 仅追平现有功能加原生能力就要 **12–16 周**，还不算新增内容。
2. **这个品类的留存和收入靠 iOS 原生能力，而这正是 Godot 在 iOS 上最弱的地方。** 关键能力包括：桌面小组件、"它带着纪念品回来了"的本地通知、Live Activity 倒计时、StoreKit 2、Game Center / Apple Games app。Godot 的现状：
   - 官方 `godot-ios-plugins` 的 InAppStore 仍基于 StoreKit 1，且**无人维护**（2026-01 论坛 Calinou 回复）。
   - StoreKit 2 只能靠社区插件（GodotApplePlugins 要求 iOS 17+、godot-iap 等）。
   - Godot 每次导出都会重新生成 Xcode 工程，**Widget extension 需要靠导出后脚本反复注入**，官方没有解决方案。
3. **与导航 App 共享代码。** 导航 App（`apps/mobile`）的 Profile 入口、真实行程到达后发纪念品（`NavigationRewardRepository` → `GameController.rememberArrival`）、账号备份（`FriendsBackupService` → `/api/profile/friends`）全都直接依赖同一个 Dart 包。
   - 留在 Flutter：两个 App 共用一套逻辑，零分叉。
   - 换 Godot：要么维护两套实现，要么把导航 App 里的入口砍掉。
4. **现有工具链可以直接复用。** Flutter 3.47.5、`in_app_purchase`（StoreKit 2）、TestFlight CI（`.github/workflows/ios-testflight.yml`）、导航 App 里已有的 Swift Live Activity extension（`apps/mobile/ios/WaybiNavigation/`）都能复用。
   - AI agent 现在就能在 Linux 沙箱里跑 `flutter analyze/test` 做闭环验证。
5. **Godot 真正的优势**是编辑器里做 2D 骨骼动画（Skeleton2D / AnimationPlayer）和文本化场景文件。但对一个"一间房、三只角色、主要是日记/背包 UI"的放置类游戏，这个优势不足以抵消前四条。动画制作的短板可以用 Rive 或 Spine 的 Flutter 运行时（`flame_rive`、`flame_spine`）补上。

**排名（加权分，满分 100，见第 3 节）：**

| 排名 | 方案 | 加权分 |
|---|---|---|
| 1 | Flutter（+Flame，+Swift extensions） | 88 |
| 2 | SwiftUI + SpriteKit 原生 | 68 |
| 3 | Godot 4.7 | 65 |
| 4 | Unity 6.3 LTS | 59.5 |
| 5 | Cocos（COCOS 4 / Creator 3.8） | 59 |
| 5 | Defold | 59 |

**什么时候应该重新考虑 Godot**（重新评估的触发条件）：

- 游戏从"放置房间"变成需要大量美术编辑的 2D 内容型游戏，例如可探索地图、小游戏、物理效果、大量关卡。
- 有美术或动画师加入，需要可视化编辑器。
- 要同时上 Android 和 Steam，而且不再需要与导航 App 共享代码。

到那时，建议先做 3–5 天的 Godot 4.8 spike，在真机上实测包体、冷启动、30fps 下的耗电，以及 StoreKit 2 和 Widget 注入，再决定。

**为降低未来换引擎的成本，现在就做一件事：** 把目的地、纪念品、文案从 Dart `const` 表里抽成引擎无关的 JSON 内容文件（见 5.2）。

---

## 2. 现状盘点

### 2.1 Waybi Friends 包（`packages/waybi_friends`）

| 类别 | 文件 | 行数 | 说明 |
|---|---|---|---|
| 存档模型 | `lib/src/models.dart` | 226 | `ActiveJourney`、`JourneyMemory`（含 `titleZh/storyZh/countryCode/sourceTripId`）、`SavedGame`（JSON encode/decode、按 id 与 `sourceTripId` 去重的 `mergeArchive`） |
| 时钟驱动作息 | `lib/src/room_life.dart` | 357 | `RoomLife.sample(now)` 按墙上时钟采样三只角色的位置和动作：240 秒一个周期，用 `math.Random(startedAt+cycle…)` 做确定性随机；出发、归来、互动都只存时间戳，不存动画帧，所以重启 App 后同一段作息能继续 |
| 旅行引擎 | `lib/src/journey_engine.dart` | 325 | 7 个奥克兰周边目的地、4 件可打包物品、11 档旅行时长（20 分钟–12 小时）、中英双语故事生成、`arrival()` 把真实导航到达转成纪念品 |
| 纪念品数据 | `lib/src/souvenirs.dart` | 451 | 46 个 `SouvenirItem`（中英名、目的地或国家），41 种 `SouvenirKind` |
| 控制器 | `lib/src/game_controller.dart` | 310 | `shared_preferences` 读写：先写 `.backup` 再写主键；账号绑定、云端合并、账号删除擦除、`pending_restore` |
| 会话与生命周期 | `lib/src/game_session.dart` | 78 | 1 秒 tick，切到后台时暂停 |
| 文案 | `lib/src/friend_strings.dart` | 147 | `friendText(context, en, zh)`，按场景时刻生成双语字幕 |
| 房间渲染 | `lib/src/living_room_scene.dart` | 533 | `AnimationController` 驱动重绘；不可见、后台、Reduce Motion 时停止动画；`_LivingRoomPainter` 和 `GardenPainter` 画背景 |
| 角色骨骼 | `lib/src/character_rig.dart` | 528 | 矢量 `CustomPainter`：爪、尾、翼、头、眼皮各有 pivot（`joint()`），步态用 sin 曲线 |
| 代码绘制的美术 | `souvenir_art.dart`（579）、`regional_souvenir_art.dart`（388）、`travel_item_art.dart`（178） | ~1,145 | 纪念品 PNG 就是由这些 painter 渲染导出的 |
| UI 页面 | `app.dart`、`room_page.dart`、`journal_page.dart`、`bag_page.dart`、`postcard_dialog.dart`、`souvenir_collection.dart`、`friends_page.dart`、`packing_status.dart`、`theme.dart` | ~1,970 | 独立版 `WaybisWayHomeApp`（Home / Journal / Bag 三栏）和嵌入版 `FriendsPage` / `FriendsEntry` |
| 资源 | `assets/characters/*.png`（3 张 1254×1254，2.5 MB）、`assets/souvenirs/*.png`（41 张，708 KB） | — | 与引擎无关，可直接复用 |
| 测试 | `test/*.dart`（12 个文件） | — | 覆盖旧存档兼容、重开时作息续接、出发持久化、并发归来、后台恢复、小屏、账号擦除、纪念品渲染 |

**存档键**（`GameController`，iOS 上 `shared_preferences` 存于 `NSUserDefaults`，旧版 API 默认加 `flutter.` 前缀）：

- 独立原型：`waybis_way_home_v1`
- 导航 App 内嵌：`waybi_friends_v1`
- 账号作用域：`<base>.account.<userId>`，以及后缀 `.backup` / `.pending_restore` / `.cloud_snapshot`
- 其他：`<base>.cloud_owner`、`<base>.pre_account`、`waybi_friends.last_account`（后者在 `apps/mobile/lib/data/friends_backup_service.dart`）

### 2.2 与导航 App 的集成（`apps/mobile`）

- **入口：** `lib/widgets/profile_page.dart:850` 显示 `FriendsEntry`；`lib/widgets/discover_page.dart`、`journey_summary_sheet.dart` 引用了角色图片和奖励。
- **真实行程奖励：** `lib/data/navigation_reward_repository.dart` 在确认到达后调用 `GameController.embedded.rememberArrival(tripId, destinationName, countryCode)`，以 `sourceTripId` 去重。
- **账号备份：** `lib/data/friends_backup_service.dart` 先 `bindAccount`，再分页拉取 `/api/profile/friends`，然后 `mergeCloudArchive`，并带 revision 乐观锁回写。服务端在 `apps/server/src/friends_backup.ts`（D1 表 `friends_saves`、`friends_memories`），有以下校验：
  - `kinds = ['waybi','clover','sett']`
  - `scene ∈ {room, garden}`
  - `selectedItemIds ≤ 2`
  - `memories ≤ 5000`
  - `schemaVersion === 1`

  **注意：** 如果独立版要卖"第 3 个背包格"或新增角色，必须同步修改这里的校验。
- **启动恢复：** `lib/main.dart:95` 在启动时处理 `pendingRestoreKey`。
- **已有原生能力：**
  - `ios/WaybiNavigation/` 是 Swift / SwiftUI 的 Live Activity extension（`co.waybi.ios.navigation`，iOS 16.2+），说明团队已经跑通"Flutter 主 App + Swift extension"的工程模式。
  - `lib/data/unlock_store.dart` 用 `in_app_purchase` 走 StoreKit 2 非消耗品（见 `docs/billing.md`）。
  - 已依赖 `flutter_local_notifications ^19.4.2`。
  - 主 App 的 entitlements 目前只有 Sign in with Apple，**还没有 App Group**。
  - URL scheme 已有 `waybi://`。
- **CI：** `.github/workflows/ios-testflight.yml`，Flutter 3.47.5，GitHub macOS runner，ASC API key 自动签名。

### 2.3 网站（`apps/web`）

- `apps/web/public/waybi-friends/index.html` 是静态介绍页（中英 hreflang），顶部按钮指向主站 `/#download`（"Waybi for iPhone"），**页面上没有 Friends 独立下载位，也没有 Smart App Banner**。
- `apps/web/src/marketing.ts` 已经在 hero 下方放了双卡片 `app-shelf`（`#download`）：
  - Waybi 卡读取 `VITE_APP_STORE_URL`。
  - Waybi & Friends 卡读取 `VITE_FRIENDS_APP_STORE_URL`；未配置时显示"独立版 · 即将上线"。

  老板希望"下载位提到最前"，具体改法见 7.6（本报告不改任何文件）。

### 2.4 结论

现有资产里，**与引擎无关、可以 100% 复用的有**：PNG 美术、存档 JSON schema（服务端已固化为 schemaVersion 1）、双语文案、内容表、测试用例的场景设计。

**与 Flutter 强绑定的**是约 1,970 行 UI 和约 1,700 行 `CustomPainter` 美术与骨骼代码。换引擎时，这部分要么重写，要么先导出成 PNG 或 SVG。

---

## 3. 引擎对比表（加权评分）

评分为 1–5 分（5 最好），加权分 = 分数 ÷ 5 × 权重。

| 维度（权重） | Flutter (+Flame) | SwiftUI + SpriteKit | Godot 4.7 | Unity 6.3 LTS | Cocos 4 / Creator 3.8 | Defold 1.1x |
|---|---|---|---|---|---|---|
| 代码复用 / 迁移成本（20） | **5** 直接复用 | 2 逻辑可机械翻译，UI 和 painter 要重写 | 1.5 全部重写 | 1.5 全部重写 | 1.5 全部重写 | 1.5 全部重写 |
| iOS 原生能力：Widget / Live Activity / 通知 / IAP / Game Center / iCloud（20） | 4 插件加 Swift extension，团队已有经验 | **5** 第一方 | 2.5 社区插件，extension 需在导出后注入 | 3.5 IAP 5（StoreKit 2），extension 需后处理脚本 | 3 会生成 Xcode 工程，插件少 | 1.5 不生成 Xcode 工程，extension 很难做 |
| 2D 骨骼 / 动画 / 内容生产（15） | 3 代码动画，可选 Rive 或 Spine | 3 SKAction，Spine 有 iOS 运行时 | **5** Skeleton2D、AnimationPlayer、Tween、可视化编辑器 | **5** 2D Animation 包、Spine 官方运行时 | 4 内置 Spine 和 DragonBones | 4 Spine 扩展、Rive 扩展 |
| 性能 / 包体 / 电量（10） | 4 Impeller；需自行限帧 | **5** 包体最小，可设 `preferredFramesPerSecond` | 3 包体偏大（未核实）；`Engine.max_fps` 可限帧 | 2.5 空工程约 20 MB；有 iOS 冷启动变慢的报告 | 4（未核实） | **5** 包体极小（未核实） |
| AI agent 友好度 / 现有工具链（15） | **5** 纯代码，Linux 上可测，CI 现成 | 3 Swift 友好，但 UI 构建和测试必须用 macOS | 4 `.tscn/.gd` 是文本，可 headless 测试；CI 需新建 | 2.5 YAML 场景含 GUID 和 meta，编辑器重 | 3 TypeScript 友好，但场景是 JSON+UUID，IDE 在换代 | 3 Lua 和文本文件友好，但资料少 |
| 许可 / 费用 / 长期风险（10） | **5** BSD / MIT | 4 免费，但 SpriteKit 长期无新特性 | **5** MIT | 3 收入 < 20 万美元免费，有 Runtime Fee 前科 | 3 MIT，但 2025-11 被 SUD 收购，IDE 拆分为 PinK | **5** 免费（Apache 衍生许可） |
| 与导航 App 共享 / 跨平台（10） | **5** 同一个 Dart 包，可出 Android | 2 仅 iOS，与导航 App 无法共享代码 | 3 可出 Android，但与导航 App 不共享 | 3 同 Godot | 3 同 Godot | 3 同 Godot |
| **加权总分** | **88** | 68 | 65 | 59.5 | 59 | 59 |

**包体与启动参考**（全部需要在真机实测，以下只是量级）：

- **Flutter：** 官方文档给的旧版 demo 下载约 5.4 MB、安装约 13.7 MB（旧版本数据）。现有资源约 3.2 MB，需压缩 1254px 的角色图。
- **Unity：** 官方文档说关闭体积优化时，空工程在 App Store 约 20 MB；Unity 6 曾有 iOS 冷启动从约 5 秒退化到约 30 秒的社区报告，6000.0.38f1 修复。
- **Godot：** iOS 空工程体积**未核实**。社区称 Android 约 13–19 MB。若打包 CJK 字体会明显变大；用 `SystemFont` 调用 PingFang 可以避免，但**未核实**。
- **Defold、Cocos、SpriteKit：** 均**未核实**。

---

## 4. 每个引擎的详细评估

### 4.1 Flutter（现状延续）+ Flame（推荐）

**版本状态：**

- Flutter 稳定版已到 3.50（2026-11，据 Wikipedia），仓库用的是 3.47.5。
- Flame 1.38.x（2026-08，兼容 Flutter 3.47），约每月一个 minor 版本。
- iOS 渲染后端是 Impeller。

**2D 动画：**

- 现在是纯代码骨骼（`CharacterRig.joint()`）。好处是体积小、矢量、AI 容易改；坏处是美术不能直接编辑。
- 可升级方向：
  - `flame_rive` 1.11.x（MIT）配合 Rive 编辑器：动画和状态机打包在一个 `.riv` 文件里。Rive 编辑器免费档只允许 3 个文件，导出需付费档（Cadet 约 9 美元/席位/月，**未核实**）。
  - `flame_spine` 0.3.x 基于官方 `spine_flutter`：需要 Spine 许可，Essential 69 美元、Professional 369 美元（官方购买页，可能是促销价），收入超过 50 万美元需 Enterprise。
- 建议：先保留 `CustomPainter`。只有在需要美术自己做表情和动作时，才引入 Rive。

**StoreKit 2：** 导航 App 已在用 `in_app_purchase`（iOS 15+ 默认走 StoreKit 2），`unlock_store.dart` 里的 `AppStoreClient` 抽象可以直接复用。

**Widgets、Live Activities、通知：**

- 都需要原生 Swift extension，这一点任何跨平台引擎都一样。Flutter 官方文档有 "Adding iOS app extensions" 指南。
- 可用插件：
  - `home_widget` 0.9.x：支持 iOS 17 可交互小组件，已修复 Xcode 26 的问题，但有 breaking change。
  - `live_activities` 2.x：需要 App Group。
  - `flutter_local_notifications`：仓库已在用。
- 团队已在导航 App 里做过 Live Activity extension。
- 已知坑：Apple 论坛有 "Flutter Widget extension 嵌入时出现 build cycle" 的报告，原因是 extension 误链接了 Flutter 依赖。

**Game Center：** `games_services` 5.x，Flutter 官方 cookbook 有示例。旧版本不支持 SwiftPM，是否已修复**未核实**。

**iCloud：** 没有官方插件。可以用很薄的 MethodChannel 调 `NSUbiquitousKeyValueStore`（总容量 1 MB），或者继续用现有的 D1 账号备份。

**电量：**

- 现在的 `AnimationController.repeat()` 以屏幕刷新率重绘整个场景。对常驻动画的放置游戏，建议改成约 30fps 的节流 tick（例如每帧检查时间、跳帧）。
- 已有的"后台和不可见时停止动画"、Reduce Motion 处理要保留。
- 需要用 Instruments Energy Log 实测。

**AI agent 友好度：** 最好。纯 Dart，测试可在 Linux 运行，现有 analyze/test 流程无需改动。

**风险：**

- Flame 是社区项目，但持续更新。
- 在 Flutter 里做"游戏感"（粒子、相机、拖拽摆放）需要借助 Flame 的组件体系。

### 4.2 SwiftUI + SpriteKit（原生，第二名）

**状态：**

- SpriteKit 没有被弃用。2026-06 Apple 工程师在论坛回复 "At this time SpriteKit is not deprecated"，但多年没有新特性。
- SceneKit 已在 WWDC25 宣布进入 critical-bug-only 维护，是一个先例。
- 也可以完全不用 SpriteKit，改用 SwiftUI `Canvas` + `TimelineView`。

**优势：**

- 现有 `CustomPainter` 代码（Path、Bezier、`save/translate/rotate/restore`）可以几乎一一对应翻译成 SwiftUI `Canvas` / `GraphicsContext`，AI agent 做这种机械翻译效率很高。
- Widget、Live Activity、App Intents、StoreKit 2、GameKit、CloudKit 都是第一方 API。小组件可以和主 App 共用 Swift 模型代码，甚至共用绘制代码；WidgetKit 里能否使用 `Canvas` 渲染**未核实**。
- 包体最小，`preferredFramesPerSecond` 限帧简单，电量表现最好。

**劣势：**

- 全部重写（约 6,000 行 + 测试）。
- 与 Flutter 导航 App 无法共享逻辑：`rememberArrival` 和备份要维护两份，或者通过 App Group 消息队列解耦。
- 只能做 iOS。
- UI 测试和构建必须在 macOS 上做，AI agent 在 Linux 沙箱里只能跑纯 Swift 逻辑测试（`swift test`）。

**工期：** 10–14 周追平现有功能并补齐原生能力。

**适用场景：** 决定永远只做 iOS、并把小组件当作核心玩法（类似 widget pet 类应用）时，它会升为第一。

### 4.3 Godot 4.x（老板提议；第三名）

**版本状态：**

- 4.6 于 2026-01-26 发布。4.6.1 起 Metal 导出默认只支持 A12 及以上设备。4.6.3（2026-05-20）修复了 Xcode 26 一键部署。
- 4.7 于 2026-06 发布：iOS 支持 HDR 输出、手柄改用 SDL3、新增 `VirtualJoystick`、`Tween.tween_await()`。
- 4.8 处于 RC 阶段（RC1 于 2026-11-27），稳定版预计很快发布；4.8 dev 中 iOS 获得 AccessKit 无障碍支持。
- 许可是 MIT，无任何费用。

**2D 动画：** 这是 Godot 最强的部分。Skeleton2D、Bone2D、Polygon2D 权重绘制做 cutout 骨骼；AnimationPlayer、AnimationTree 做动画；`spine-godot` 官方运行时也可用（需 Spine 许可）。是否有 Rive 的 Godot 运行时**未核实**（Rive 官方集成列表中没有 Godot）。

**iOS 导出：**

- 必须在 macOS 上用 Xcode 构建，Godot 只负责导出 `.xcodeproj`。官方文档明确写着"每次改动都要重新导出"。
- 2026-04 官方 mobile update 提到：iOS 导出会自动开启降低"可装不可跑"风险的选项；新增 Instruments tracing profiler；Godot Foundation 计划改进和维护包括 StoreKit 2 在内的核心插件。但截至调研日期没有看到官方 StoreKit 2 插件发布（**未核实**）。

**StoreKit 2、Game Center、iCloud：**

- 官方 `godot-ios-plugins` 的 InAppStore 基于 StoreKit 1，2026-01 被确认"没有被弃用，但没有维护者"。
- 社区可选：
  - **GodotApplePlugins**（Miguel de Icaza / Xibbon）：覆盖 GameCenter、StoreKit2、Sign in with Apple、iCloud KVS，**要求 iOS 17+**。
  - **godot-iap**（基于 OpenIAP，StoreKit 2）。
  - **hrk4649 StoreKit 插件**：已出 Godot 4.7 版本。
- 都是社区维护，要自己评估维护风险。

**通知：** 社区插件 "iOS Notification Scheduler Plugin" v5.2（适配 Godot 4.6，2026-02），最小间隔 60 秒。

**Widgets / Live Activities：** 没有官方方案，因为导出会覆盖 Xcode 工程。可选做法：

- **导出后脚本**（Ruby `xcodeproj` 或 XcodeGen）重新加入 Widget target、App Group entitlement、共享资源，再写一个 Swift iOS 插件或 GDExtension，把快照写进 App Group 的 `UserDefaults`。
- **LibGodot**（4.6 起合入初版）配合 **SwiftGodotKit**，把 Godot 作为视图嵌进原生 SwiftUI App。但目前依赖 `swiftgodotkit-4.6` fork 分支，更完整的功能还在往上游合入，**不建议用于生产**。

**本地化：** 支持 CSV / PO 翻译。中文字体可以用 `SystemFont` 回退到 PingFang，避免打包 CJK 字体；在 iOS 上的实际效果**未核实**。

**电量：** 可以设 `Engine.max_fps = 30`。`low_processor_usage_mode` 在移动端表现不一致（社区报告有闪烁），需要实测。

**AI agent 友好度：** 好。`.tscn/.tres/.gd` 都是文本文件，有多个社区 Godot MCP server（godot-mcp、Godot MCP Toolkit 等），可在 Linux 上 headless 跑 GDScript 测试（GUT、gdUnit4）。但 CI 要新建一条"导出模板 + macOS Xcode 构建"流水线。

**可参考的 Godot iOS 作品：**

- **Usagi Shima**（独立开发者，放置收集兔子，F2P + 内购）：Godot 官方 showcase 有收录，Wikipedia 也写明用 Godot 开发。但 App Store 更新说明写着"2025 年将用新引擎重新上架以保持在商店可用"，新引擎是什么**未核实**。这至少说明长期维护 iOS 版本有引擎层面的成本。
- **Kamaeru: A Frog Refuge**：PC 版用 Godot，2025-12 推出 iOS / Android，免费 + 内购、无广告。移动版是否仍用 Godot **未核实**（Godot 2026-04 的 mobile update 提到为 Kamaeru 修复过移动端渲染问题，可以侧面印证）。

**迁移的技术细节：**

- Dart 的 `math.Random(seed)` 与 Godot 的 `RandomNumberGenerator` 生成序列不同，所以按 `startedAt` 播种的作息在迁移后会"换一套路线"。如果想让跨引擎的测试 fixture 一致，需要在两边实现同一个可移植 PRNG（例如 mulberry32 或 xorshift）。
- 存档 JSON 字段名必须保持不变，才能继续通过 `apps/server/src/friends_backup.ts` 的校验。

**工期：** 12–16 周（不含新内容）。

**结论：** 动画和编辑器体验是加分项，但与现有资产和 iOS 原生需求的契合度不如 Flutter。适合"未来的大版本"，不适合现在。

### 4.4 Unity 6（6.3 LTS）

**许可：**

- Runtime Fee 已于 2024-09-12 取消。
- Personal 版在年收入加融资低于 20 万美元时免费；Unity 6 起 Personal 版可以关闭 "Made with Unity" 启动画面。
- Pro 价格从 2026-01-12 起上涨 5%，约 2,310 美元/席位/年。

**iOS 能力：**

- 最成熟。IAP 5 默认 StoreKit 2（5.3 起低版本系统回退 StoreKit 1）。
- Apple 官方提供 Unity 插件（GameKit 等）。
- 可以用 `PBXProjectExtensions.AddAppExtension` 在构建后处理中加入 Widget / Live Activity target；Airship 文档也提到，每次重新生成工程后都要重新执行这一步。

**2D：** 2D Animation 包和 Spine 官方运行时都很成熟。

**劣势：**

- 对一个房间级别的放置游戏来说过重。
- 空工程约 20 MB。
- 社区报告过 iOS 冷启动问题。
- 场景是 YAML + GUID + `.meta` 文件，AI agent 改场景容易出错，必须依赖编辑器。
- 闭源，且有过 Runtime Fee 风波，存在信任风险。

**工期：** 14–18 周。

### 4.5 Cocos（COCOS 4 / Cocos Creator 3.8）

**状态：**

- 2025-11 被 SUD 以约 7,200 万美元全资收购。
- 2026-01-04 以 MIT 许可开源 COCOS 4（Creator 3.x 的延续）。
- 编辑器正在拆分为独立 IDE "PinK"。

**优劣：**

- TypeScript 对 AI 友好。内置 Spine / DragonBones。中文社区强，对中文市场友好。
- iOS 导出会生成原生 Xcode 工程，可以加 extension，但没有现成的 Widget 方案。
- 风险：组织和工具链正处于换代期，英文资料相对少。

**工期：** 12–16 周。

### 4.6 Defold

**状态：**

- 免费，许可派生自 Apache 2.0。
- 2026 年主要版本是 1.13；有第三方镜像列出 1.14.x（2026-11/12），**未核实**。
- 包体极小，Lua 脚本，有 Spine 扩展。

**致命短板：** Defold 构建时直接产出 `.app`，**不生成 Xcode 工程**。社区早就讨论过 iOS 小组件"几乎做不到"。对依赖小组件和 Live Activity 的放置宠物游戏不合适。

**工期：** 12–16 周，且部分原生能力可能做不到。

### 4.7 其他

- **React Native / Expo：** 没有游戏渲染优势，扩展方案和 Flutter 类似，不考虑。
- **Unreal：** 过重。

---

## 5. 迁移方案（推荐路线：Flutter 拆分独立 App）

### 5.1 阶段与里程碑

| 阶段 | 周期（1 人 + AI agents） | 交付 | 里程碑 |
|---|---|---|---|
| P0 立项与基线 | 第 0–1 周 | 新建 `apps/friends`（Flutter App，依赖 `packages/waybi_friends`）；在 App Store Connect 创建 `co.waybi.friends` 并占名；复制 CI 为 `ios-friends-testflight.yml`；在真机用 Instruments 测房间场景 60fps 和 30fps 的耗电、冷启动、包体 | 内部 TestFlight 可安装 |
| P1 可上架 MVP | 第 1–4 周 | 去掉原型控件（`showPrototypeControls`、`bringWaybiHomeForPrototype`）；新手引导；**本地通知**（出发时在 `returnAt` 排程，旅途中随机一张"明信片"通知；首次旅行后才请求通知权限）；**内容扩充**（目的地 7 → 20+，覆盖奥克兰、北岛、南岛和中文用户常去的城市；纪念品 46 → 80+；行李 4 → 8）；隐私清单和 App Privacy；双语商店素材 | 提交审核，NZ/AU 小范围上线 |
| P2 原生能力 | 第 5–8 周 | **WidgetKit**（小、中、锁屏）；**Live Activity**（≤ 8 小时的旅行）；**StoreKit 2 装饰性内购**；**Game Center 成就**；从导航 App **迁移存档**（App Group）；`waybifriends://` 深链 | v1.1；网站和导航 App 开始导流 |
| P3 深度与 live-ops | 第 9–14 周 | 房间改用 Flame（家具摆放、花园和房间切换动效、粒子）；季节活动（Matariki、农历新年、圣诞夏日、秋季）配合 App Store In-App Events；三只角色的互动事件；可选 iCloud KVS 或账号同步 | v1.2+；按留存数据迭代 |

**移植或改造的优先级：** 内容 JSON 化 → 平台能力接口层（`FriendsPlatform`：通知、小组件快照、Live Activity、IAP、Game Center、App Group 导入，配 fake 供测试用，做法同 `AppStoreClient`）→ 通知 → 存档迁移 → 小组件 → 内购 → Flame 房间。

### 5.2 让内容与引擎无关（无论选哪个引擎都建议做）

- 把 `destinations`、`travelItems`、`souvenirItems`、各类 `*Lines`、`destinationChineseName` 等从 Dart `const` 迁到 `assets/content/*.json`（或 CSV），中英文案放进同一张表。好处：
  - 新增季节内容不用改代码。
  - 将来换到 Godot 或 Swift 时，内容可以原样搬过去。
- 把角色 rig 导出成"姿态精灵表"PNG：用 Flutter golden test 脚本调用 `CharacterRig` 渲染关键姿态，供 iOS 小组件和通知附件使用，也为将来换引擎留后路。

### 5.3 存档数据迁移

**独立 App 的主存档键：** 沿用包内独立版默认的 `waybis_way_home_v1`（`GameSession` 和 `GameController` 的默认值），格式不变。

- 如果早期原型曾以某个 Bundle ID 分发，而独立版沿用同一个 ID，存档会原地升级（`NSUserDefaults` 中的 `flutter.waybis_way_home_v1`）。
- 仓库里找不到原型 App 的 Bundle ID，原型是否对外分发过**未核实**。如果原型用的是别的 ID，数据就无法自动带过来；考虑到用户量，可以接受。

**从导航 App（`co.waybi.ios`）迁移。** 两个 App 属于同一个 Apple Team（`ios-testflight.yml` 中的 `APPLE_TEAM_ID`），可以共享 App Group：

1. **App Group 导入（主路径，访客和登录用户都适用）**
   1. 新增 App Group `group.co.waybi.shared`，同时加到两个 App 的 entitlements 里。
   2. 导航 App 的下一个版本在启动时和 Friends 状态变化时，通过一个小 MethodChannel 把以下内容写入 `UserDefaults(suiteName: "group.co.waybi.shared")`：
      - `friends_export_v1`：`{exportedAt, guest: SavedGame.encode() of waybi_friends_v1, accounts: {userId: ...}}`
   3. 独立 App 首次启动时读取这份导出，用 `SavedGame.mergeArchive()` 合并（已按 `id` 和 `sourceTripId` 去重，并且不会覆盖进行中的旅行），然后写入 `friends_import.done_at`。
   4. 迁移只做"合并"，不删除导航 App 里的数据，支持反复导入。
2. **账号路径（补充）：** 如果独立 App 引入 Waybi 账号登录（Sign in with Apple 或邮件 OTP，可复用 `/api/profile/friends`），就可以拉取 D1 备份，并沿用 `FriendsBackupService` 的 revision 合并逻辑。缺点是独立 App 的隐私标签会因此扩大，建议放到 P3 再做。
3. **真实行程纪念品的持续同步：** 导航 App 在 `NavigationRewardRepository.complete()` 时，除了写本地存档，还向 App Group 队列 `friends.pending_arrivals` 追加 `{tripId, destinationName, countryCode, arrivedAt}`。独立 App 在前台时消费这个队列，调用 `rememberArrival()`（按 `sourceTripId` 幂等）。
4. **服务端校验：** 如果独立版卖"第 3 个背包格"（`bagCapacity`）、新增角色或场景，要同步修改 `apps/server/src/friends_backup.ts` 中的 `items(selectedItemIds, 2)`、`kinds` 和 `scene` 白名单，并考虑把 schemaVersion 升到 2。

### 5.4 导航 App 内的入口：保留还是改成深链？

建议**分两步**：

- **v1（独立版刚上线）：保留现有嵌入房间。** 共享 Dart 包，零额外维护；导航 App 用户的数据也不会被打断。在 `FriendsEntry` 中加入判断：
  - `canOpenURL("waybifriends://")` 为真（需在 `LSApplicationQueriesSchemes` 声明）：显示"在 Waybi Friends 中打开"，并跳转 `waybifriends://room`。
  - 未安装：仍可打开嵌入房间，同时显示横幅"获取完整版"，用 StoreKit 的 `SKOverlay` 或 `SKStoreProductViewController` 在 App 内弹出 App Store 页面，不跳出 App。
- **v2（独立版稳定后）：嵌入版降级为只读预览。** 展示谁在家、谁在旅途、最新纪念品，再配 CTA，避免两个 App 体验重复带来的审核风险（4.3）和维护负担。真实行程纪念品继续通过 App Group 队列送达独立 App。
- 如果最终选了非 Flutter 引擎，就只能直接走 v2，因为导航 App 内的嵌入版会变成需要单独维护的第二套代码。

---

## 6. iOS 原生扩展（Flutter 路线的具体做法）

| 能力 | 方案 | 要点 |
|---|---|---|
| **Home / Lock Screen 小组件** | 新建 Swift Widget Extension `co.waybi.friends.widgets`；App Group `group.co.waybi.friends` | Dart 端用 `home_widget`（`saveWidgetData` + `updateWidget`）或自建 MethodChannel，把紧凑快照写入共享容器：`{lang, home:[kind,pose], away:{traveller, destinationId, returnAt}, latestSouvenir:{id,en,zh}}`。时间线放两个条目：现在、`returnAt`（切换为"带着 X 回来了！"）。倒计时用 `Text(returnAt, style: .relative)` 或 `.timer`，**不需要频繁刷新**。图片使用 5.2 导出的姿态 PNG 和纪念品 PNG。iOS 17 可交互按钮（App Intent）例如"摸摸 Clover"：先写入共享容器，App 下次启动时应用；也可以用 `home_widget` 的后台 Dart 回调。锁屏用 accessoryCircular 做倒计时圆环。最低系统建议 iOS 17 |
| **Live Activity / 灵动岛** | 同一个 Widget Extension 内加 `ActivityConfiguration`（参考 `apps/mobile/ios/WaybiNavigation/`） | Live Activity 最多活跃 8 小时，结束后在锁屏最多再停留 4 小时。旅行时长 20 分钟–12 小时，所以**只对 ≤ 8 小时的旅行自动开启**；更长的旅行在距离返回 ≤ 8 小时且用户打开 App 时再开启。结束时间已知，用 `Text(timerInterval:)`，**无需推送服务器**。插件可选 `live_activities` 2.x 或自建 channel |
| **本地通知** | `flutter_local_notifications`（导航 App 已有 19.x） | 出发时在 `returnAt` 排程归来通知；旅途中随机一条"明信片"通知；用户手动召回或重置时取消或改期。中英文按 App 语言。图片附件（纪念品 PNG）能否通过该插件实现**未核实**，否则改用原生 `UNNotificationAttachment`。频率上限每天 ≤ 2 条；在首次旅行出发时再请求权限 |
| **StoreKit 2 内购** | `in_app_purchase`，复用 `unlock_store.dart` 的 `AppStoreClient` 接口模式 | 只做非消耗品，启用 Family Sharing；启动时静默 restore（`Transaction.currentEntitlements`）；离线缓存授权。商品 ID 见 7.3 |
| **Game Center** | `games_services` 5.x | 成就：首次旅行、集齐奥克兰纪念品、10 / 50 / 100 次旅行、三只角色都出过门、真实行程纪念品（与导航 App 联动）。可选一个"本周旅行次数"排行榜，用来启用 iOS 26 Apple Games app 的 Challenges 和推荐曝光 |
| **iCloud** | 可选：`NSUbiquitousKeyValueStore`，自写约 50 行 Swift channel | KVS 总容量 1 MB。日记可能有上千条故事，存不下，所以只存房间状态、进行中的旅行和纪念品 id 集合；完整日记依赖账号备份（D1）或以后上 CloudKit |
| **深链 / 通用链接** | `waybifriends://`；`https://waybi.co/waybi-friends/open/*` | 用于导航 App 跳转、网站和小组件点击 |

**Godot 路线的对应做法**（供参考）：

- StoreKit 2、Game Center、iCloud KVS：用 GodotApplePlugins（iOS 17+）。
- 通知：用 Notification Scheduler 社区插件。
- 小组件和 Live Activity：用导出后脚本注入 Widget target 和 entitlements，再写一个 Swift iOS 插件把快照写进 App Group。CI 每次导出后都要重新执行注入，并对生成的 `pbxproj` 做校验。

**Unity 路线：** IAP 5、Apple 官方 GameKit 插件，加上在构建后处理里调用 `AddAppExtension`。

---

## 7. 独立上架方案

### 7.1 标识

| 项 | 建议 |
|---|---|
| Bundle ID | `co.waybi.friends`（Widget / Live Activity extension：`co.waybi.friends.widgets`） |
| App Group | `group.co.waybi.friends`（App 与小组件）、`group.co.waybi.shared`（与导航 App 共享） |
| URL scheme | `waybifriends` |
| 最低系统 | iOS 17（为可交互小组件；若改走 Godot + GodotApplePlugins，也要求 iOS 17） |
| 分类 | Games → 主分类 **Simulation**，次分类 **Casual** |
| 年龄分级 | 预计 **4+**。2026-01-31 起必须回答新版年龄分级问卷：无暴力、无用户生成内容、无聊天、无赌博、无广告；内购不影响分级 |
| 隐私 | 访客模式可以做到 "Data Not Collected"；若接入账号同步或统计，需要据实申报 |

### 7.2 商店文案（英文与简体中文）

字数限制：名称和副标题 30 字符；关键词 100 字节（是否按字节计**未核实**，以 App Store Connect 实际校验为准）。

**English**

- **Name（27）：** `Waybi & Friends: Cozy Trips`
- **Subtitle（30）：** `Pets that travel & bring gifts`（备选：`Little trips, souvenirs & naps`）
- **Keywords（92）：** `cozy,idle,pet,cat,corgi,kiwi,bird,travel,souvenir,postcard,journal,collect,widget,relax,cute`
- **Promotional text：** "Pack a little bag, wave goodbye, and wait for a postcard. Clover, Sett and Waybi bring home keepsakes from around New Zealand and beyond."
- **描述要点：**
  - 三只伙伴按真实时间过着自己的小日子。
  - 旅行 20 分钟到 12 小时，App 关闭时也在进行。
  - 带回明信片和手绘纪念品，收进日记和背包。
  - 桌面小组件随时看到谁在家。
  - 搭配 Waybi 导航时，真实旅程也会留下纪念品。
  - 无广告、无抽卡。

**简体中文**

- **名称（16 字）：** `Waybi 和朋友们：治愈小旅行`
- **副标题（14 字）：** `猫咪、柯基和小鸟的旅行纪念册`
- **关键词（92 字节）：** `治愈,放置,养成,宠物,猫咪,柯基,小鸟,旅行,明信片,纪念品,收集,小组件`
- **推广文本：** "给小伙伴收拾一个小背包，挥手说再见，然后等一张明信片。Clover、Sett 和 Waybi 会把新西兰和世界各地的小纪念品带回家。"
- **描述要点：** 按真实时间生活的三只伙伴、佛系放置、手账式旅行日记、桌面小组件、与 Waybi 导航联动、无广告无抽卡。

**截图顺序：**

1. 房间全景，三只伙伴都在。
2. 打包出发。
3. 归来的明信片。
4. 纪念品图鉴。
5. 桌面和锁屏小组件。
6. 灵动岛倒计时。
7. 与 Waybi 导航的联动。

截图要中英各一套。

### 7.3 变现

推荐：**免费下载 + 装饰性非消耗品内购 + 一次性"支持者包"，无广告，不卖体力，不做抽卡。**

| 商品 ID（示例） | 类型 | 建议价（NZD） | 内容 |
|---|---|---|---|
| `co.waybi.friends.supporter` | 非消耗品 | 7.99–9.99 | 支持者包：第 3 个背包格（需改服务端校验）、全部小组件样式、花园主题、支持者明信片系列 |
| `co.waybi.friends.pack.<season>` | 非消耗品 | 2.99–4.99 | 季节装饰包：家具、服饰、背包皮肤，以及该季节的目的地和纪念品系列 |
| `co.waybi.friends.room.<theme>` | 非消耗品 | 2.99 | 房间主题 |

**理由：**

- 同类作品多为 F2P + 内购：Usagi Shima 卖高级货币；Kamaeru 免费 + 内购且无广告。
- 本工作室的导航 App 已经采用"一次买断、不订阅"的定位，品牌一致。
- 非消耗品不需要服务器验单，可以复用现有 StoreKit 2 代码。
- 抽卡在中国大陆、部分欧洲市场和 Apple 3.1.1（须披露概率）下有合规成本。

**收入预期要保守：** Sensor Tower 2025 年的美国季度数据显示，中小型猫咪和虚拟宠物游戏的季度内购收入多在几万到十万美元级别。头部的 Finch，第三方估算月收入约 100 万美元，**未核实**，而且它靠的是订阅加自我关怀定位。

**其他：** 记得加入 App Store Small Business Program，年收益 100 万美元以内佣金 15%。

**中国大陆商店：** 带内购或付费的游戏需要版号（ISBN），审批可能需要数月到一年以上。2020 年时"免费且无内购"的游戏可以豁免，现行规则**未核实**。
- 建议：首发**不上中国大陆区**，主攻新西兰、澳大利亚以及海外华人和英语区。
- 繁体中文（港澳台）可作为第二批本地化。

### 7.4 发布节奏

1. **TestFlight 公测：** 通过导航 App 和网站发放公开测试链接，跑 2–3 周，主要看 D1 / D7 留存和通知开启率。
2. **App Store 预订（Pre-order）：** 配合网站上的"即将上线"。
3. **软启动：** 先上 NZ + AU，确认留存后全球上线。
4. **App Store 运营工具：**
   - In-App Events：Matariki、农历新年、圣诞夏日等季节活动，可在 App Store 和 iOS 26 Apple Games app 中被发现。
   - Custom Product Pages：给导航 App 导流用一套专门的页面。
   - Product Page Optimization：A/B 测试图标和首屏截图。
5. **Game Center：** 尽早接入。启用后可进入 Apple Games app 的 "Top Played" 和好友推荐。

### 7.5 与导航 App 的交叉推广

- 导航到达后，现有的"纪念品"反馈改为："Waybi 为这段旅程收下了一件纪念品 → 在 Waybi Friends 中查看"。已安装时深链打开，未安装时用 `SKOverlay` 弹出商店页。
- 导航 App 的 Profile → Waybi & Friends 入口按 5.4 分阶段改造。
- 反向导流：Friends App 的设置和日记里放"真实旅程纪念品来自 Waybi 导航"的说明卡和下载链接。
- 定位上要保持区隔：导航 App 主打"新西兰智能电子眼导航"（见 `apps/web/src/marketing.ts` 标题），Friends 是治愈放置游戏，两者互不稀释关键词。

### 7.6 waybi.co 下载位"提到最前"

- **首页（已完成，提交 `6884fbf`）：** 两张下载卡（`app-shelf`，Waybi 与 Waybi & Friends）已放进 hero。
  - 手机上紧跟在标题后面，桌面上在 hero 首屏下方。
  - Friends 卡读取 `VITE_FRIENDS_APP_STORE_URL`；未设置时显示"独立版即将上线"，并提示现在可在导航 App 内体验。
  - 待办：正式链接出来后，按 Apple 营销指南把文字按钮换成官方 "Download on the App Store" 徽章。
- **`/waybi-friends/` 和 `/zh/waybi-friends/`**：
  - header 主按钮从 "Waybi for iPhone" 改为 Friends 的 App Store 徽章。
  - 在 hero 第一屏放下载按钮。
  - 加 Smart App Banner：`<meta name="apple-itunes-app" content="app-id=<Friends 的 App ID>">`。
  - FAQ 里补一句"独立版与导航 App 内的小屋如何同步"。
- 上架前继续显示"即将上线 / Pre-order"状态，沿用 `docs/website-download.md` 里"不放占位链接"的原则。

---

## 8. 风险

| 风险 | 影响 | 缓解 |
|---|---|---|
| **内容太薄**，可能触发审核 4.2 最低功能要求，留存也会低（目前 7 个目的地、4 件行李、46 件纪念品） | 拒审，或 D7 留存偏低 | 在 P1 把内容扩充 2–3 倍；内容 JSON 化后按季节更新 |
| **与导航 App 内嵌房间重复**，可能触发审核 4.3 | 拒审 | 独立版功能明显更丰富（小组件、Live Activity、内购、成就）；导航 App 内的入口逐步降级为预览加深链（5.4） |
| **核心循环与知名作品相似**（打包 → 旅行 → 明信片和纪念品，与 2017 年的 Tabikaeru / 旅かえる 相近） | 口碑上被说"像某某"；IP 观感风险 | 不借用其角色、名称和画风；突出差异点：真实导航行程会产出纪念品、三伙伴的家庭关系、新西兰本地目的地、中英双语、桌面小组件。上架前做一次名称和美术的法律自查 |
| **常驻动画耗电和发热** | 差评、卸载 | 约 30fps 节流；不可见和后台时停止（已有）；尊重 Reduce Motion（已有）；用 Instruments 验收 |
| **跨 App 数据迁移出错**（丢失或重复纪念品） | 用户流失 | 只做合并、不删除；按 `id` / `sourceTripId` 幂等（已有）；迁移前写 `.backup`（已有）；补端到端测试 |
| **通知过多导致权限被拒** | 关键回流渠道失效 | 首次旅行时才请求权限；每天 ≤ 2 条；设置里可分类关闭 |
| **插件维护风险**（`home_widget` 有 breaking change；Flutter extension 的 build cycle 问题；`games_services` 的 SwiftPM 支持） | 构建失败 | 关键能力（小组件快照写入、Live Activity 启停）用自建薄 MethodChannel，插件只作为可替换实现 |
| **中国大陆版号** | 无法在中国区上架内购版 | 首发不上中国大陆区 |
| **单人带宽**（导航 App 也在上架冲刺期） | 两头都延期 | 共享 Dart 包，避免双份维护；P1 只做"可上架最小集" |
| **收入天花板** | 投入产出比低 | 以低维护成本的季节内容包为主，不重运营；把 Friends 同时当作导航 App 的品牌和留存资产 |
| **未来想换引擎** | 越晚越贵 | 内容 JSON 化；姿态 PNG 化；保持 `SavedGame` 的 JSON schema 稳定；若换引擎，按 4.3 的触发条件重新评估 |

---

## 9. 来源

访问日期均为 2026-12-19；括号内为页面或事件日期（已知时）。

**Godot**

- Godot 4.6 发布（2026-01-26）：https://phoronix.com/news/godot-4.6-released
- Godot 4.6.1 维护版（Metal 默认 A12+）：https://godotengine.org/article/maintenance-release-godot-4-6-1/
- Godot 4.6.3 维护版（2026-05-20，Xcode 26 一键部署修复）：https://godotengine.org/article/maintenance-release-godot-4-6-3/ ；https://gamedev.net/news/3473-maintenance-release-godot-463/
- Godot 4.7 发布页：https://godotengine.org/releases/4.7/ ；报道（2026-06-23）：https://digitalproduction.com/2026/06/23/godot-4-7-turns-up-hdr/
- Godot 4.8 RC：https://godotengine.org/article/release-candidate-godot-4-8-rc-3 ；RC1（2026-11-27）：https://www.fosslinux.com/164806/godot-4-8-rc1.htm ；4.8 dev 7（iOS AccessKit）：https://godotengine.org/article/dev-snapshot-godot-4-8-dev-7/
- Godot Mobile Update（2026-04-11）：https://godotengine.org/article/godot-mobile-update-apr-2026/
- 官方 iOS 插件维护状态（2026-01-05/06）：https://forum.godotengine.org/t/its-official-godot-ios-plugin-obsolete/130507
- GodotApplePlugins：https://github.com/migueldeicaza/GodotApplePlugins ；https://store.godotengine.org/asset/xogot/godot-apple-plugins/
- godot-iap（StoreKit 2）：https://hyochan.github.io/godot-iap
- iOS Notification Scheduler Plugin（2026-02-10）：https://godotengine.org/asset-library/asset/3186
- Exporting for iOS（4.7）：https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html
- 2D skeletons：https://docs.godotengine.org/en/stable/tutorials/animation/2d_skeletons.html
- SystemFont：https://docs.godotengine.org/en/4.3/classes/class_systemfont.html
- LibGodot / SwiftGodotKit：https://talks.godotengine.org/godotcon-ams-2026/talk/DQXZZC/ ；https://swiftpackageregistry.com/migueldeicaza/SwiftGodotKit
- 嵌入 iOS 视图的提案：https://github.com/godotengine/godot-proposals/issues/1473
- Godot MCP（示例）：https://github.com/hybridindie/godot-mcp ；https://godotengine.org/asset-library/asset/5375
- 移动端耗电建议（社区）：https://bugnet.io/blog/how-to-fix-godot-mobile-game-draining-battery-while-idle
- Android 包体参考（社区）：https://forum.godotengine.org/t/godot-4-android-build-size-difference/58593

**Unity**

- 价格调整（2026-01-12 起）：https://unity.com/products/pricing-updates
- 取消 Runtime Fee（2024-09-12）：https://unity.com/blog/unity-is-canceling-the-runtime-fee
- Unity 6.3 LTS（2025-12-04）：https://unity.com/blog/unity-6-3-lts-is-now-available
- 启动画面（Unity 6 Personal 可关闭）：https://support.unity.com/hc/en-us/articles/212165803
- iOS 包体：https://docs.unity3d.com/Manual/iphone-playerSizeOptimization.html
- iOS 冷启动社区报告：https://discussions.unity.com/t/slow-app-startup-time-on-ios-with-unity-6/1539404
- IAP 5（StoreKit 2）：https://docs.unity.com/en-us/iAP/upgrade-to-iap-v5 ；https://docs.unity3d.com/Packages/com.unity.purchasing@5.3/changelog/CHANGELOG.html
- `AddAppExtension`：https://docs.unity3d.com/ScriptReference/iOS.Xcode.Extensions.PBXProjectExtensions.AddAppExtension.html
- Airship Unity Live Activities：https://www.airship.com/docs/developer/sdk-integration/unity/live-activities/

**Flutter / Flame / 动画运行时**

- Flutter 版本（3.50，2026-11）：https://en.wikipedia.org/wiki/Flutter_(software)
- Flame 1.38.1：https://gamedev.net/news/5334-flame-engine-v1381-released/ ；https://pub.dev/packages/flame
- Flutter 包体：https://docs.flutter.dev/perf/app-size
- Flutter iOS app extensions：https://docs.flutter.dev/platform-integration/ios/app-extensions
- `home_widget` changelog：https://pub.dev/packages/home_widget/changelog
- `live_activities`：https://pub.dev/packages/live_activities
- `games_services`：https://pub.dev/packages/games_services/changelog ；https://docs.flutter.dev/cookbook/games/achievements-leaderboard
- `flame_spine`：https://pub.dev/packages/flame_spine ；`flame_rive`：https://pub.dev/packages/flame_rive
- Rive Flutter（`rive_native`）：https://rive.app/docs/runtimes/flutter/rive-native ；Rive 价格：https://rive.app/pricing
- Spine 价格：https://esotericsoftware.com/spine-purchase ；Spine 运行时许可：https://raw.github.com/EsotericSoftware/spine-runtimes/master/LICENSE
- `shared_preferences`（`flutter.` 前缀）：https://pub.dev/documentation/shared_preferences/latest/
- Flutter Widget extension 的 build cycle 问题：https://developer.apple.com/forums/thread/822708

**Apple 平台**

- SpriteKit 未弃用（2026-06）：https://developer.apple.com/forums/thread/830810
- SceneKit 进入维护模式（WWDC25）：https://developer.apple.com/videos/play/wwdc2025/288/
- Live Activities 时长：https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities ；https://developer.apple.com/forums/thread/797676
- Apple Games app（iOS 26）：https://developer.apple.com/games-app/ ；https://www.apple.com/newsroom/2025/06/introducing-the-apple-games-app-a-personalized-home-for-games/
- 年龄分级更新（截止 2026-01-31）：https://developer.apple.com/news/upcoming-requirements/?id=07242025a ；https://developer.apple.com/support/upcoming-requirements/requirement-20260131a
- Small Business Program：https://developer.apple.com/app-store/small-business-program/

**Defold / Cocos**

- Defold H1 2026：https://defold.com/2026/06/30/Defold-H1-2026/ ；iOS 小组件讨论：https://forum.defold.com/t/how-would-you-add-an-ios-14-widget-to-a-defold-game/66405
- SUD 收购 Cocos（2025-11）：https://www.pocketgamer.biz/sud-acquires-cocos-in-a-72m-deal-to-deepen-platform-integration
- COCOS 4 开源（2026-01-04）：https://www.cocos.com/en/cocos4 ；https://itsfoss.com/news/cocos-4-game-engine/

**同类作品与市场**

- Tabikaeru / 旅かえる（2017）：https://www.nippon.com/en/articles/-/19939 ；https://wikipedia.com/wiki/Travel_Frog
- Usagi Shima：https://en.wikipedia.org/wiki/Usagi_Shima ；https://godotengine.org/showcase/usagi-shima ；https://apps.apple.com/us/app/usagi-shima-cute-bunny-game/id1632728038
- Kamaeru：https://apps.apple.com/app/id1607484287 ；https://gamingonphone.com/news/kamaeru-a-frog-refuge-brings-wholesome-fun-this-festive-season-with-adorable-frog-collecting-sim-experience-now-globally-available ；https://gamingonlinux.com/2024/06/slow-down-a-bit-and-go-collecting-in-kamaeru-a-frog-refuge/
- Cats & Soup：https://apps.apple.com/us/app/id1581431235
- Finch（第三方估算）：https://adapty.io/paywall-library/finch/
- Widgetable（2023-07-21）：https://appfigures.com/resources/insights/20230721?f=2
- Pengu：https://apps.apple.com/us/app/id6462927800
- Sensor Tower 虚拟宠物 / 猫咪榜（2025 Q4）：https://sensortower.com/blog/2025-q4-unified-top-5-virtual-pet-revenue-us-62f83d1bf5dff39390bc09c4 ；https://sensortower.com/blog/2025-q4-unified-top-5-cat-games-revenue-us-608810b928293296047965a0
- Sensor Tower State of Gaming 2026 摘要：https://gamedevreports.substack.com/p/sensor-tower-state-of-gaming-2026
- Godot 移动端商业模式观点（二手来源，仅供参考）：https://ziva.sh/blogs/godot-mobile
- 中国版号：https://www.mfat.govt.nz/cn/trade/mfat-market-reports/entering-chinas-mobile-gaming-market-a-guide-to-licensing-and-regulatory-approval ；https://www.pocketgamer.biz/complete-timeline-of-app-store-isbn-developments

**未核实项汇总：**

- Godot、Defold、Cocos、SpriteKit 的 iOS 空工程包体。
- Godot 用 `SystemFont` 在 iOS 上回退中文字体的效果。
- Godot 官方 StoreKit 2 插件是否已发布。
- Rive 的 Godot 运行时、Rive 付费档价格。
- Usagi Shima 2025 年迁移后用的引擎；Kamaeru 移动版用的引擎。
- Finch 的收入。
- Defold 1.14 的发布日期。
- `games_services` 对 SwiftPM 的支持。
- `flutter_local_notifications` 的图片附件能力。
- WidgetKit 中能否用 `Canvas`。
- App Store 关键词按字节计的规则。
- 中国大陆"免费无内购游戏"版号豁免的现行规则。
- 原型 App 的 Bundle ID 及是否曾对外分发。
