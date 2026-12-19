# 小团队可做、可上架、有机会爆款赚钱的 App 机会调研（2026-12）

- 调研日期：2026-12-19
- 适用对象：Waybi 工作室（一位开发者 + AI 编程助手；Flutter/Dart、Cloudflare Workers + D1 + KV、StoreKit 2、中英双语）
- 方法：公开网页检索，来源包括 RevenueCat、Adapty、Superwall、Appfigures、Sensor Tower、TechCrunch、Apple 官方文档、新西兰和澳洲官方统计。
- 数据口径：第三方收入和下载数据（Adapty paywall library、screensdesign、AppGoblin、Apptopia）都是模型估算，文中标「估计」。凡是没能找到一手来源的数字，也标「估计」或「未核实」。
- 相关文档：同目录的 `waybi-friends-engine-2026-12.md`（Waybi Friends 独立 iPhone 版引擎选型，结论是继续用 Flutter，小组件和 Live Activity 用原生 Swift 写）。

---

## 一句话结论

**前三名（按加权分排序）：**

1. **Waybi Pals：和好友或情侣一起养吉祥物，加桌面/锁屏小组件和一起专注打卡。** 社交小组件是验证过的病毒结构：Locket 累计安装超过 9,100 万，有 10 万以上付费订阅，并且已经盈利；Widgetable 在安卓上有 5,250 万安装。"必须拉一个朋友才能一起养"本身就是邀请循环。把它定位成效率或自我照顾工具，而不是纯游戏，变现会好很多：Health & Fitness 类 D14 每安装收入中位数是 $0.48，游戏类只有 $0.08。三只吉祥物可以全部复用。**建议直接把它做成 Waybi Friends 独立 iPhone 版的首发核心玩法**，不要另起一个 app。
2. **Waybi 报平安：小组件上一键签到"今天也平安"，漏签就自动通知亲友。** 2026 年 1 月，一个 3 人团队花了不到 ¥1,500 做的「死了么/Demumu」冲上了中国 App Store 付费榜第一，说明这个情绪钩子确实能爆。这个 app 1–2 周就能做完，用 Cloudflare Cron 几乎没有服务器成本；用户添加的每个紧急联系人都会收到通知，天然就是下一批用户。缺点是变现弱，只适合一次性小额付费，更适合当引流和品牌曝光位。
3. **Clover 识字：给海外华裔 3–8 岁孩子做中文启蒙。** 这是几个方向里付费意愿最高的：教育类年费中位数 $44.99，KooBits 年费 US$210。家长在小红书和微信里晒娃打卡，会自然传播。老板双语，让猫咪 Clover 当老师也很合适。主要成本在内容制作，以及儿童类 app 的审核限制。

**顺手可做的稳妥项目：** 新西兰/澳洲驾照笔试中英双语题库（Waybi Road Code）。它很难成为爆款，但 2–3 周就能做完，还能给 Waybi 导航导流。

**要诚实说明的一点：** 下面所有想法都不保证能爆。RevenueCat 的数据显示，新上架的订阅 app 在头两年里只有 17.3% 能做到月收入 $1K，只有 4.6% 能到 $10K。国内也有独立开发者复盘：上过 App Store 首页推荐，月收入仍然不到 ¥3,000 [62]。下面的排序是在概率上做选择，不是在打包票。

---

## 评分口径

每项 1–5 分：

- **爆款潜力：** 自带传播机制的强弱，以及近 12 个月有没有同类爆款的证据。
- **变现：** 品类付费意愿、客单价、续费。
- **开发成本：** 5 = 最便宜、最快（1–2 周）；1 = 最贵、最慢。
- **竞争：** 5 = 竞争最少；1 = 红海。
- **与现有资产契合：** 能复用多少 Flutter、Cloudflare、吉祥物、双语能力和 Waybi 品牌。

**加权分 = 1.5 × 爆款 + 1.5 × 变现 + 开发成本 + 竞争 + 契合**，满分 30。老板的目标是"容易爆款并且赚钱"，所以前两项加了权重。

---

## 关键市场事实（2025–2026）

### 1. 变现基准

| 指标 | 数值 | 来源 |
| --- | --- | --- |
| 硬付费墙 vs 免费增值：D35 试用转付费中位数 | 10.7% vs 2.1%（硬付费墙 2025 年是 12.1%） | RevenueCat SOSA 2026 [1][2] |
| 硬付费墙 vs 免费增值：D60 每安装收入 | $3.09 vs $0.38，相差约 8 倍 | [1][2] |
| 各品类 D14 / D60 每安装收入中位数 | 全部 $0.23 / $0.34；Health & Fitness $0.48 / $0.66；Education $0.30（D14）；游戏 $0.08 / $0.14 | [1] |
| 亚太区（日、韩、澳、新）D14 每安装收入 / 下载转付费 | $0.28 / 2.4% | [1] |
| 中位价格 | 周 $5–5.90；月 $8；年 $34.80 | [1] |
| 分品类价格 | 教育年费 $44.99；健康健身月 $9.99、年 $39.94；游戏周 $5.81、月 $4.99、年 $24.99；旅行年费 $20（最低） | [1] |
| 第一年留存 | 年订阅 28%；月订阅 8%；周订阅约 1% | [1] |
| 试用期 | 短于 4 天的试用占 46.5%；3 天试用的取消中，55.4% 发生在第 0 天 | [2] |
| 买断 | 23.2% 的 app 同时卖订阅和终身买断；Photo & Video 类达到 33% | [1] |
| 头两年做到月收入 $1K / $10K 的 app 比例 | 全部 17.3% / 4.6%；Photo & Video 21.4% / 7.3%；游戏 20.0% / 8.9% | [1] |
| AI app | 首年每付费用户收入 $30.16，非 AI 为 $21.37；但流失更快（月订阅 12 个月留存 6.1% vs 9.5%） | [1][2] |
| 周订阅占订阅收入的比例 | 2025 年 55.5%（2023 年 43.3%）；"周订阅 + 试用"的 12 个月 LTV 为 $49.27 | Adapty 2026 [3] |
| 付费墙位置 | 带试用的 onboarding 付费墙，安装转付费 1.78%，app 内付费墙 0.89%（Adapty 另一页给的是 1.35%，两处口径不一） | [3] |
| 多页 onboarding 付费墙 | 转化率 12.41% vs 单页 9.07%（Superwall，2026 年 2–5 月，4,000 万次曝光，厂商自报） | [4] |
| 大盘 | 2025 年非游戏 app 内购 $85.5B（+21%），首次超过游戏的 $81.8B（+1%） | Sensor Tower [5] |

**对 Waybi 的含义：**

1. 社交或养成类 app 必须保留免费核心，否则邀请循环转不起来。所以合理的结构是"免费核心 + onboarding 软付费墙（带试用）+ 年费或终身买断"，而不是纯硬付费墙。
2. 用户偏年轻的产品不建议上周订阅：第一年留存只有约 1%，还容易招来"割韭菜"的口碑。
3. 一次性买断（Waybi 现在的 NZ$19.99 模式）在工具类和旅行类里依然成立，但要做好单价偏低、没有续费的心理准备。

### 2. 爆款机制（有证据的）

- **"朋友的动态出现在你的桌面上"：** Locket 把好友照片放进小组件，取代推送通知，用户被拉回 app 后会自己也发一张。它的 Rollcall 功能每周日用 Live Activity 出现在锁屏上，上线第一周带来 100 万次以上分享，每周有超过 25% 的活跃用户参与。Locket 只有 15 人，累计安装超过 9,100 万，付费订阅超过 10 万，已经盈利（TechCrunch，2025-11）[13]。
- **"必须拉人才能玩"的共养宠物：** Widgetable（好友/情侣共养宠物小组件）2023 年 6 月净收入约 $7K/天（Appfigures）[14]；安卓安装 5,250 万，月收入各家估算从 $50K 到 $250K 不等（估计）[15]。Pengu 有"共养码"邀请好友，月收入约 $51K（估计，未注明日期）[17]。但 Sensor Tower 的数据显示，Pengu 在英国 2025 年第一季度的活跃用户从 7.8 万跌到 5,800，说明热度衰减很快 [18]。
- **吉祥物 + 效率工具：** Focus Friend（Hank Green 出品的专注计时 + 小豆子宠物）上线第一周约 140 万下载，净收入约 $37 万，但每下载只有 $0.27；两周后就从总榜跌到第 48 名（Appfigures，2025-09）[7]。到 2026 年 9 月仍有约 $10 万/月（估计），价格是 Pro 月费 $3.99、年费 $19.99、终身 $39.99，外加 $2.99–5.99 的装扮包 [8]。它拿到了 2025 年 App Store 年度"文化影响力"奖；同年 iPhone 年度 App 是视觉化计划工具 Tiimo [9]。Finch（自我照顾小鸟）约 $1M/月（估计，未注明日期），Finch Plus 年费 $39.99–69.99 [20]；它把小组件当作每天把用户拉回来的入口 [21]。Pixel Pals（灵动岛宠物）在 2023 年第三季度平均约 $62.5 万/月（Apptopia 估计），订阅用户约 5 万 [19]。
- **情绪钩子 + 极简工具：** 「死了么」（海外名 Demumu）定期签到，漏签就给紧急联系人发邮件。3 人团队，成本不到 ¥1,500，一次性 ¥8，2026 年 1 月登上中国付费榜第一 [23][24][25]。分析人士认为门槛低、难以持续，所以这个例子证明的是传播力，不是长期收入。
- **创作者合作 + UGC：** Appfigures 的结论是，2025 年"无名小 app 一夜登顶"主要靠 TikTok 和 Instagram 上的创作者合作和用户内容，而不是买量 [6]。2025 年新提交的 app 达到 55.7 万个（+24%），是 2016 年以来最多的一年，竞争在加剧 [6]。
- **不同渠道配不同的落地页：** 美国畅销榜前 100 的 app 和游戏里，有 83 个使用了 Custom Product Pages（Appfigures，2025-07）[56]。
- **反面教训：**
  - Bongo Cat 在 Steam 同时在线约 20 万，但开发者月净收入只有 $2,000–4,050 [22]。可爱和高活跃不等于赚钱，变现必须一开始就设计好。
  - AI 修图和生图的热潮被平台本身吃掉了：Nano Banana 让 Gemini 登顶（2025-09）[28]；Appfigures 发现图像模型发布带来的下载是普通模型更新的 6.5 倍（2026-05）[29]。小团队去追 AI 生图热点，胜算很低。
  - 2026 年 iPhone 年度 App（Not Boring）Camera 是个小团队作品，但第三方估算月收入不到 $5K [10][11][12]。拿奖不等于赚钱。

### 3. 审核与合规（2025-11 起更严）

以下引自 App Review Guidelines 现行版本 [49]，以及 2025-11-13 的更新说明 [50]：

- **4.3(b)：** 已经点名不再接受"没有实质差异"的约会、手电筒、音效、壁纸、**简单计时器**、算命类 app。做专注计时器必须有实质差异，比如社交共养。
- **4.3(a)：** 不要为同一功能做多个 Bundle ID，例如每个城市一个 app。地区差异用 app 内购买解决。
- **4.1：** 2025-11 收紧了对抄袭 app 的处理。不能照搬热门 app 的名字、界面或图标。
- **1.2：** 有用户内容的 app 必须提供过滤、举报、拉黑，并公开联系方式。
- **1.3：** 儿童类 app 不能用第三方分析和广告，购买和外链必须放在家长验证之后。
- **5.1.2(i)：** 个人数据发送给第三方 AI 前，必须明示并取得用户的明确同意（2025-11 新增）。
- **2.3.7：** 元数据里不能堆砌商标词，也不能写其他 app 的名字。

### 4. NZ/AU 与华人市场的特殊约束（很重要）

- **新西兰和澳洲商店不索引中文关键词。** Apple 官方表格写明，这两个商店只支持 English (Australia) 和 English (U.K.) [46]。所以中文 ASO 在新澳基本没用，华人用户只能靠小红书、微信和口碑获取。反过来：**美国商店**会索引简体和繁体中文，**新加坡商店**会索引简体中文 [46]，面向全球华人的 app 可以在美国做中文 ASO。新澳可以"英澳 + 英英"双本地化，把关键词位翻倍 [46][47]。
- **中国大陆商店需要 ICP 备案。** 自 2023 年起，大陆 App Store 上架要求 ICP 备案，通常需要中国境内主体或本地发行方 [48]。所以用中国区 Apple ID 的大陆游客、留学生、在国内的父母，基本下载不到我们的 app。面向他们的功能，要么接受这个限制，要么用 waybi.co 网页做补位。
- **人口：**
  - 新西兰 2023 年人口普查：华裔 279,039 人，占 5.6%，其中 71.1% 出生在海外 [33]。
  - 澳洲 2021 年人口普查：在家说普通话的有 685,274 人，是除英语外最常用的语言 [34]。
  - 小红书在澳洲约 70 万月活（2024 年末，UTS ACRI；之后没有新数据，估计）[35]。
- **游客：** 截至 2025 年 3 月的一年里，中国访新游客约 25 万，68% 是度假，平均停留 9 天 [36]。2025 年 11 月到 2026 年 3 月，经澳洲签证试点入境的中国游客有 5.9 万，增长至少 144% [37]。中国驻基督城总领馆多次提醒自驾安全 [38]。
- **官方考试有中文版：**
  - 新西兰 Learner 理论考试可以选简体或繁体中文 [39]。
  - 新州（NSW）DKT 网上考试提供简体和繁体中文 [43]。
  - 但新西兰 Road Code 官方内容只允许非商业使用 [40]，收费题库必须自己写题。

---

## 排名清单（10 个想法）

### #1 Waybi Pals：好友/情侣共养吉祥物 + 小组件 + 一起专注

**一句话定位：** 你和一个朋友（或伴侣）一起养 Sett、Clover 或 Waybi。双方的专注、打卡和互动都会实时出现在对方的桌面和锁屏上。

**目标用户与市场：**
- 全球英语用户，以 13–30 岁为主：学生、异地恋、闺蜜。
- 港台和新马华人（繁体/简体），以及新澳华人留学生和年轻上班族。
- 大陆商店受 ICP 限制，不作为目标。

**为什么能爆（具体机制）：**
1. 宠物必须两个人一起养，邀请是刚需，不是附加功能。每个新用户至少会带来一次邀请。
2. 小组件显示"对方刚喂了柯基"或"对方在专注 25 分钟"，像 Locket 一样把用户拉回 app。
3. 每周一次 Live Activity 小仪式，比如"周日宠物日记"。注意不要照抄 Locket 的 Rollcall。
4. 一键导出可分享的"共养证书"和"本周日记"竖图或短视频，直接发 TikTok 或小红书。
5. 季节钩子：情人节（2027-02-14）、春节（2027-02-06，羊年，可以出"小羊装扮"[57]）、考试季。

**怎么赚钱：**
- 免费：一只宠物、一个搭档、基础装扮。
- Pals Plus：年费 NZ$34.99（美区 $19.99），带 7 天试用；月费 NZ$5.99；终身 NZ$69.99（美区 $39.99）。
- 装扮或零食包 NZ$2.99–7.99。
- 价格参考：Focus Friend 是 $3.99/$19.99/$39.99 [8]，Widgetable 是 $4.99/$19.99 [16]，Pixel Pals 终身 $49.99 [19]。
- **不上周订阅。**

**证据：** Locket [13]、Widgetable [14][15]、Pengu [17][18]、Focus Friend [7][8]、Finch [20]、Pixel Pals [19]，见上一节。注意两点：
- 这些 app 的收入大多是第三方估计；Locket 的订阅数和盈利是公司自己说的。
- 衰减风险真实存在：Focus Friend 两周掉出前 40 [7]，Pengu 在英国活跃用户一个季度跌了 90% 以上 [18]。

**2–6 周 MVP 范围（建议 4–5 周）：**
1. 配对：邀请链接或 6 位共养码。后端用 Cloudflare Worker + D1 存配对和宠物状态，KV 缓存。
2. 宠物状态：饱食、心情、成长；操作只有喂、摸、戳三种。不开放自由文字聊天，以减轻 1.2 的审核负担，但仍然提供举报和拉黑。
3. 一起专注：番茄钟完成会给宠物喂食，计时用 Live Activity 显示。可以复用 Waybi 导航里现成的 Swift Live Activity extension 经验。
4. 主屏和锁屏小组件（SwiftUI，用 App Group 共享状态；Flutter 侧用 `home_widget`，它支持把 Flutter 画面渲染成小组件图片 [55]）。"戳一下"用 Worker 调 APNs 推送。
5. 分享卡片：本地渲染成竖图，一键分享。
6. 付费墙：配对成功后弹出软付费墙，带试用；第二只宠物或第二个搭档时触发硬付费墙。
7. 账号：Sign in with Apple，加匿名设备 ID 兜底。

**与现有资产的契合：**
- 三只吉祥物、`packages/waybi_friends` 的美术和逻辑、Flutter、StoreKit 2、Cloudflare、TestFlight CI、Live Activity 经验，**几乎全部复用**。
- 与 `waybi-friends-engine-2026-12.md` 的结论一致（Flutter + 原生 Swift 小组件）。**建议直接作为 Friends 独立版（`co.waybi.friends`）的首发核心玩法**：放置房间是单人留存，Pals 是社交增长，两者合在一个 app 里，避免 4.3(a) 和分散精力。

**审核风险：**
- 4.3(b) 简单计时器：靠社交共养来体现差异。
- 4.1 抄袭：不要模仿 Widgetable、Pengu、Finch 的界面和角色。我们用自己的角色。
- 1.2 用户内容：如果允许上传照片，必须过滤、举报、拉黑。
- 未成年用户：年龄分级至少 9+，隐私政策写清楚。不进 Kids 类目。
- 元数据里不能用 "Tamagotchi" 等商标词（2.3.7）。

**粗略收入情景（估计）：**
- 保守：3 个月 2 万下载 × 2% 付费 × US$20 ≈ US$8K。
- 走红：30 万下载 × 2.4%（亚太中位数）× US$20 ≈ US$14 万。
- 以上是苹果抽成前的数字；小型开发者计划抽成 15%。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 4 | 4 | 3 | 2 | 5 | **22.0** |

---

### #2 Waybi 报平安（Waybi OK）：一键签到，漏签自动通知亲友

**一句话定位：** 每天在小组件上点一下小鸟 Waybi，就算"今天也平安"。如果超过设定时间（比如 48 小时）没有签到，系统会自动通知你指定的联系人。

**目标用户与市场：**
- 独居的年轻人，尤其是独居女生。
- 留学生和他们的家人。
- 独居长者和他们的子女。
- 新西兰户外徒步、跑步的人（"超过 X 小时没报平安就通知"）。
- 新澳、全球华人，以及英文市场。

**为什么能爆：**
1. 情绪钩子已经被验证：Demumu 在 2026 年 1 月登上中国付费榜第一 [23][24][25]。
2. 每个用户都会添加 1–3 个联系人，联系人会收到邮件或推送邀请，**获客循环天然内置**。
3. 小红书上"独居安全""留学生报平安"是常见话题（这是经验判断，没有量化数据）。
4. "已连续平安 100 天"卡片可以分享。
5. 签到用 iOS 17 可交互小组件完成，不用打开 app。

**怎么赚钱：**
- 免费：1 个联系人、邮件通知。
- Plus 一次性 NZ$7.99（美区 $4.99）：多联系人、自定义间隔、行程模式。
- 短信通知会产生运营成本，可以做成 NZ$2.99/月的小订阅。
- 参考：Demumu 一次性 ¥8，计划涨到 ¥14–15 [24]；Snug Safety 免费核心 + 付费调度服务 [26]。

**证据：**
- Demumu：3 人团队，成本不到 ¥1,500，一次性 ¥8。投资方给 10% 股份的出价接近 ¥1,000 万（界面新闻）[24]。
- 分析人士指出门槛低、难以差异化、以往同类产品留存差 [24]。
- Snug 创始人称美国有超过 2,000 万独居老人（公司说法）[26]。
- **收入证据弱。**

**MVP（1–2 周）：**
1. 签到：可交互小组件 + app 内大按钮。
2. 联系人管理：需要联系人同意（发确认邮件）。
3. Cloudflare Workers Cron 每 15 分钟扫一次 D1，找出漏签用户，发邮件并推送 APNs。
4. 行程模式：设定返回时间。
5. 双语。
6. 失败兜底：先给本人推送提醒，再通知联系人，减少误报。

**契合：** 小鸟 Waybi 天然代表"报平安"；Cloudflare Cron 和 D1、双语、小组件和 Live Activity 的经验都能复用；可以和 Waybi 导航交叉推广（"开长途时自动报平安"）。

**审核风险：**
- 不能暗示自己替代 111 或 000。必须写清"本服务不是紧急服务"。
- 5.1.1：收集联系人的邮箱或手机号需要说明用途。
- 4.1：不能使用"死了么"或 Demumu 的名字、图标和风格。
- 大陆用户受 ICP 限制，国内父母那一端可以用 waybi.co 网页确认。
- 误报和漏报的责任边界要写进条款。

**粗略收入情景（估计）：** 1 万下载 × 8% 买 Plus × US$4.99 ≈ US$4K。它的价值主要在引流和品牌。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 4 | 2 | 5 | 2 | 4 | **20.0** |

---

### #3 Clover 识字：海外华裔儿童中文启蒙（3–8 岁）

**一句话定位：** 猫咪 Clover 每天带孩子认 5 个字。每个字配一个小场景动画，有原声朗读和笔顺。家长可以看到进度，也能把"打卡卡片"晒出去。

**目标用户与市场：**
- 新西兰、澳洲、美国、加拿大、英国、新加坡的华人家庭。
- 新西兰华裔 27.9 万 [33]；澳洲在家说普通话的 68.5 万 [34]。
- 美国商店索引简体和繁体中文 [46]，可以在美国做中文 ASO。

**为什么能爆：**
1. 家长社群（小红书、微信群、中文学校群）天然会晒娃打卡。可以做"21 天识字挑战"证书。
2. 春节（2027-02-06）推"新年识字包"，中秋推"中秋识字包"。
3. 推荐码：老师或家长分享，双方都得 1 个月。
4. 祖辈可以买来送给孙辈。

**怎么赚钱：**
- 订阅：年费 NZ$69.99（美区 $39.99–49.99），7 天试用；月费 NZ$12.99。
- 可以加家庭终身 NZ$149。
- 参考：教育类年费中位数 $44.99 [1]；KooBits 年费 US$210；Studycat 月费 $14.99 或终身 $59.99；GoPlay Chinese 年费 $59.99 [45]。

**证据：**
- 付费价位是从商店页面直接查到的，可信。
- 需求规模（华裔家庭里有多少家长愿意为 app 付费）**没有可靠数据**，估计。
- 新州政府学校里，中文背景学生 2014–2024 年增加了 18%（NSW 教育部）。这是相关的间接信号，未逐页核实。

**MVP（5–6 周，范围必须克制）：**
1. 300 个高频字，按部编版一年级或 HSK1–2 选。每个字配一张统一风格的插图，可以用 AI 辅助，但要人工审核。
2. 笔顺数据可以考虑开源数据集，比如 Make Me a Hanzi，**上线前要确认它的许可证**。
3. 发音：系统中文 TTS（AVSpeechSynthesizer，zh-CN）兜底，核心字由老板亲自录音。
4. 每天 5 分钟的间隔重复学习。
5. 家长区放在家长验证之后。
6. 小组件："今日一字"。
7. 用 Cloudflare D1 同步进度，可选。

**契合：** Clover 当老师；Flutter 做动画和交互很合适；双语能力是核心壁垒；服务器成本几乎为零。

**审核风险：**
- 进 Kids 类目就要遵守 1.3：不用第三方分析和广告，家长验证。
- 不进 Kids 类目也要遵守儿童隐私法规（COPPA、新西兰 Privacy Act）。
- 内容准确性会影响口碑。
- 订阅制儿童 app 的退款率可能偏高（这是估计）。

**粗略收入情景（估计）：** 1 万下载 × 4% 付费 × US$45 ≈ US$1.8 万/年。教育类续费率较高，长尾收入可观。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 3 | 4 | 2 | 3 | 4 | **19.5** |

---

### #4 Waybi Road Code：新西兰/澳洲驾照笔试中英双语题库

**一句话定位：** Learner 理论考试和新州 DKT 的模拟题，中英对照；错题本；交通标志闪卡；考过之后可以领 Waybi Plus 优惠。

**目标用户与市场：**
- 新西兰和澳洲的新移民、华人学生、青少年（及其家长）。
- 新西兰考试可以选简体或繁体中文 [39]；新州 DKT 网上考试也有中文 [43]。

**为什么能爆：** 爆款潜力弱。主要靠小红书上的"新西兰驾照笔试"类攻略帖，以及"我考过了"卡片；强在需求明确、转化高。

**怎么赚钱：**
- 免费 2 套模拟题。
- 一次性解锁 NZ$12.99；或者"30 天冲刺包"NZ$7.99，用非续期订阅实现。
- 考过的用户导流到 Waybi Plus（NZ$19.99）。

**证据：**
- 新西兰 2013 年 Learner 理论考试约 8.25 万次，通过率 67%（NZTA 历史数据，经搜索摘要获得，未逐页核实；最新数据可查 NZTA 开放数据 [41]）。
- 已有竞品支持中文，比如 Road Code Test Prep NZ，支持 14 种语言 [42]。
- 官方 Road Code 内容只允许非商业使用，必须自己写题 [40]。

**MVP（2–3 周）：**
1. 自写 400–500 道双语题。新西兰考试是 35 题、答对 32 题通过 [39]。
2. 模拟考、错题本、间隔重复。
3. 交通标志自己重新绘制。
4. 第二阶段加新州 DKT。注意不要按州拆成多个 app（4.3(a)），用 app 内购买解锁。

**契合：** 直接承接 Waybi 驾驶品牌，可以交叉导流；题库引擎可以复用到 #10。

**审核风险：**
- 不能自称官方，也不能承诺"保过"（2.3、2.3.1）。
- 写明与 NZTA 无关。

**粗略收入情景（估计）：** 新西兰每年约 8 万人次考试 × 3% 付费 × NZ$12.99 ≈ NZ$3 万/年，加上 NSW 市场和 Waybi 导流。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 2 | 3 | 4 | 3 | 5 | **19.5** |

---

### #5 Sett 遛狗地图（Dog OK?）：这片海滩现在能遛狗吗？

**一句话定位：** 打开地图就知道附近哪些海滩和公园**此刻**允许遛狗、是否需要牵绳、几点以后可以去，还附带遛狗轨迹和小组件。

**目标用户与市场：**
- 新西兰养狗家庭：31% 的家庭养狗，约 83 万只狗 [31]。先做奥克兰，再扩展到惠灵顿、基督城、陶朗加。
- 之后再做澳洲各市议会的无绳遛狗区。

**为什么能爆：**
1. 奥克兰规则很绕：每年 12 月 1 日到次年 3 月 1 日，很多海滩上午 10 点到下午 5 点禁止遛狗，而且各个地方委员会的规定不一样 [32]。**现在正好是夏季规则生效期**，时机最好。
2. 本地 Facebook 狗主群和 Reddit r/auckland 会自发传播。
3. 本地新闻愿意报道这类实用工具（这是经验判断）。
4. "Sett 的海滩播报"卡片可以分享。

**怎么赚钱：**
- 免费：地图查询。
- Plus：一次性 NZ$14.99，或年费 NZ$24.99。包括"规则 30 分钟后变化"提醒、离线、遛狗记录、多只狗、小组件。
- 参考：狗狗训练 app Woofz 2024 年总收入 $2,000 万（公司说法）[30]，说明狗主人愿意付费。但纯遛狗轨迹类 app 的长尾收入很低 [30]。

**证据：** 养狗率 [31] 和规则复杂度 [32] 有官方来源；付费意愿只有间接证据。**收入上限偏低**（估计）。

**MVP（3–4 周）：**
1. 只做奥克兰。数据来自市议会的 "Find where and when you can walk your dog" 和地方委员会规则 [32]。**数据授权和机器可读性要先核实**，可能需要人工整理。
2. 地图：复用 Waybi 地图栈。
3. "此刻能不能去"计算：时间 + 季节 + 区域。
4. 小组件；遛狗轨迹。

**契合：** Sett 是柯基，正好是主角；Waybi 的地图、地理和 Cloudflare 数据管道都能复用，契合度最高。

**审核风险：**
- 数据错误的责任：必须标注"以官方为准"，并链接官方页面。
- 位置隐私（5.1.1）。
- 不要按城市拆 app（4.3(a)）。

**粗略收入情景（估计）：** 奥克兰 5,000 个付费用户 × NZ$14.99 是乐观上限，更可能是几百到一两千人。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 3 | 2 | 3 | 4 | 5 | **19.5** |

---

### #6 中文自驾游客模式（建议做成 Waybi 的功能，不单独做 app）

**一句话定位：** 给华语游客的新西兰自驾助手：中文讲解靠左行驶、单车道桥、让行规则、限速和测速提醒，加行程安全提示。

**目标用户与市场：** 华语游客：约 25 万中国游客/年 [36]，加港台和新马游客；以及来新探亲、借用子女账号的家长。

**为什么能爆：**
- 自驾安全是领馆反复提醒的痛点 [38]，在小红书上"新西兰自驾攻略"是长期热门内容（经验判断）。
- **但最大的障碍是分发：** 大陆游客多用中国区 Apple ID，而中国区上架需要 ICP 备案 [48]。所以这部分人基本拿不到 app。

**怎么赚钱：** "30 天自驾通行证"NZ$9.99–14.99，用非续期订阅，挂在 Waybi 里。

**MVP（2–3 周，作为 Waybi 功能）：**
1. 中文游客模式：规则卡片、首次靠左行驶提示、疲劳驾驶提醒。
2. 一个中文 Custom Product Page，专门承接小红书流量。
3. waybi.co 中文攻略页做补位。

**契合：** 和 Waybi 定位完全一致，可以直接复用 Waybi。

**审核风险：** 单独做一个同功能的 app 有 4.3(a) 风险，所以必须并入 Waybi；不要做官方背书类表述。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 2 | 2 | 4 | 4 | 5 | **19.0** |

---

### #7 Sett 看门狗：屏幕时间管理 + 宠物（建议做成 #1 的 v2 功能）

**一句话定位：** 刷短视频超时，柯基就会难过；用 Screen Time API 锁住应用，完成专注后再解锁。

**目标用户与市场：** 学生和年轻上班族，全球。

**为什么能爆：** "戒手机"是 2025–2026 年的热门赛道，适合拍挑战类短视频。

**怎么赚钱：**
- 订阅：年费 NZ$39.99、月费 NZ$7.99。
- 参考：Brainrot 约 $5.5–10 万/月（估计）[53]；KeepFocus 自报 30 天收入 $8 万 [53]。

**证据和障碍：**
- 竞品很多，属于红海。
- **必须申请 Family Controls 分发权限**，开发者论坛上大量反馈等待几天到几个月不等 [52]。

**MVP（4–6 周，不含等待权限的时间）：** FamilyControls + DeviceActivity + ManagedSettings 扩展（Swift）+ 宠物反馈。

**契合：** 吉祥物可以复用，但大量代码要用原生 Swift 写。

**审核风险：** 权限审批不确定；家长控制相关的隐私问题。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 3 | 4 | 2 | 1 | 4 | **17.5** |

---

### #8 看懂信：新移民和长辈的英文信件/账单中文解读

**一句话定位：** 拍一张 IRD、WINZ、市议会、租房、学校的英文来信，得到中文解释：这是什么、要做什么、截止日期是哪天，还能生成英文回复草稿。

**目标用户与市场：**
- 新澳华人新移民、来团聚的父母（新西兰华裔中 71% 出生在海外 [33]）。
- 以后可以扩展到其他语种。

**为什么能爆：** 小红书"新移民避坑"类内容很常见（经验判断）；传播力中等。

**怎么赚钱：** 每月 5 封免费；订阅 NZ$7.99/月或 NZ$49.99/年；或者按次购买。

**证据：** 德国、美国、英国已经有一批同类 app（BriefAI、Totoy、xPlainly、HelpMe UK 等）[54]，说明需求被验证过，也说明海外已经很拥挤；但新澳加中文这个组合，**没看到强势竞品**（估计）。

**MVP（3–4 周）：**
1. Vision 本地 OCR。
2. 优先用 Apple Foundation Models 在本机推理。它推理免费、可以离线，支持 Apple Intelligence 的语言，包括简体中文；需要 Apple Intelligence 兼容机型 [51]。
3. 机型不支持时，回退到云端 LLM，**事先单独征得同意**（5.1.2(i)）。

**契合：** 双语能力 + Cloudflare；和吉祥物的关系较弱。

**审核风险：**
- 5.1.2(i)：发送给第三方 AI 必须征得同意。
- 敏感文件的隐私问题。
- 不能构成法律或财务建议，需要免责声明。
- AI 解读错误的风险。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 2 | 3 | 3 | 3 | 3 | **16.5** |

---

### #9 吉祥物胶片相机：本地滤镜 + Sett/Clover/Waybi 相框

**一句话定位：** 一个纯本地运行、不用 AI 的复古胶片相机，可以加吉祥物贴纸相框，拍完直接发小红书或 Instagram。

**目标用户与市场：** 全球 Z 世代、小红书"胶片感"人群。

**为什么能爆：** 产出物本身就是分享内容。在 RevenueCat 数据里，Photo & Video 是头两年做到 $1K/$10K 月收入比例最高的品类之一（21.4% / 7.3%），33% 的 app 同时卖终身买断 [1]。

**怎么赚钱：** 年费 NZ$29.99 + 终身 NZ$59.99 + 滤镜包。

**证据：**
- 2026 年 iPhone 年度 App 就是一款小团队做的相机 app（Not Boring Camera）[10][11]，但它的收入估计不到 $5K/月 [12]。
- 品类是红海（Dazz、Huji、1998 Cam 等），而且 4.3(b) 对"没有实质差异"的 app 管得越来越严。

**MVP（4–6 周）：** 需要 Swift/Metal 原生相机管线；Flutter 做实时滤镜不理想。

**契合：** 吉祥物可以复用，但技术栈不在优势区。

**审核风险：** 4.3(b) 同质化；如果加 AI 生图，就要处理 1.2 用户内容和 5.1.2(i)。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 4 | 3 | 2 | 1 | 2 | **15.5** |

---

### #10 澳洲入籍考试中英双语练习（#4 的姊妹 app）

**一句话定位：** 澳洲入籍考试（20 题，其中 5 题价值观题）的模拟题，中英对照讲解。

**目标用户与市场：** 澳洲入籍申请人。2024–25 财年入籍约 16.5 万人（二手报道，未核实）[44]。

**为什么能爆：** 爆款潜力弱。

**怎么赚钱：** 一次性 A$9.99。

**证据：** 官方备考手册免费，有 40 多种语言 [44]；商店里已有大量练习 app，竞争激烈。

**MVP（1–2 周）：** 复用 #4 的题库引擎，自写题目。

**契合：** 题库引擎和双语可以复用。

**审核风险：** 不能冒充官方（2.3）。

| 爆款潜力 | 变现 | 开发成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- |
| 1 | 2 | 5 | 2 | 3 | **14.5** |

---

## 横向对比表

| 排名 | 想法 | 主要市场 | 模式与价格 | MVP 周期 | 爆款 | 变现 | 成本 | 竞争 | 契合 | 加权分 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Waybi Pals 共养小组件 + 一起专注 | 全球 EN + 港台/新马/新澳华人 | 免费 + 年费 NZ$34.99 / 终身 NZ$69.99 + 装扮包 | 4–5 周 | 4 | 4 | 3 | 2 | 5 | **22.0** |
| 2 | Waybi 报平安 | 全球 + 华人 | 免费 + 一次性 NZ$7.99（+ 短信小订阅） | 1–2 周 | 4 | 2 | 5 | 2 | 4 | **20.0** |
| 3 | Clover 识字 | 全球华人家庭（美区可做中文 ASO） | 年费 NZ$69.99 / 月费 NZ$12.99 | 5–6 周 | 3 | 4 | 2 | 3 | 4 | **19.5** |
| 4 | Waybi Road Code 双语笔试 | NZ + NSW | 一次性 NZ$12.99 / 30 天 NZ$7.99 | 2–3 周 | 2 | 3 | 4 | 3 | 5 | **19.5** |
| 5 | Sett 遛狗地图 | 奥克兰 → 新西兰 → 澳洲 | 一次性 NZ$14.99 / 年费 NZ$24.99 | 3–4 周 | 3 | 2 | 3 | 4 | 5 | **19.5** |
| 6 | 中文自驾游客模式（Waybi 功能） | 华语游客 | 30 天通行证 NZ$9.99–14.99 | 2–3 周 | 2 | 2 | 4 | 4 | 5 | **19.0** |
| 7 | Sett 看门狗（屏幕时间） | 全球 | 年费 NZ$39.99 | 4–6 周（+ 等待权限） | 3 | 4 | 2 | 1 | 4 | **17.5** |
| 8 | 看懂信 | 新澳华人新移民 | 年费 NZ$49.99 / 按次 | 3–4 周 | 2 | 3 | 3 | 3 | 3 | **16.5** |
| 9 | 吉祥物胶片相机 | 全球 | 年费 + 终身 | 4–6 周 | 4 | 3 | 2 | 1 | 2 | **15.5** |
| 10 | 澳洲入籍考试双语 | 澳洲 | 一次性 A$9.99 | 1–2 周 | 1 | 2 | 5 | 2 | 3 | **14.5** |

#3、#4、#5 同为 19.5 分，按变现得分排序。

---

## 不建议做的方向（附理由）

| 方向 | 不建议的理由 |
| --- | --- |
| AI 拍照算卡路里 | Cal AI 已被 MyFitnessPal 收购（2026-03 公布；1,500 万以上下载，年收入 $3,000 万以上）[27]，赛道是红海；健康声明有风险；云端 AI 有成本。 |
| AI 生图、修图、风格滤镜 | 热潮被 Gemini、ChatGPT 等平台直接吃掉 [28][29]；热潮过后留住收入的是有持续投入的大厂产品，比如 Bending Spoons 的 Remini，2026-01 估计约 $750 万/月 [58]；1.2 用户内容和 5.1.2(i) 合规负担重；服务器成本高。 |
| AI 陪伴聊天 | 推理成本高；AI app 流失更快 [2]；涉及未成年人和成人内容的审核风险高。 |
| 证件照 app | 第三方估计大多不到 $1 万/月 [60]；同质化严重，4.3(b) 风险高。 |
| 通用习惯打卡、简单计时器 | 4.3(b) 已点名"简单计时器"[49]；没有差异就过不了审。 |
| 单独的情侣 app | Agapé 等估计不到 $1 万/月 [59]；"情侣"作为功能并入 #1 更合适。 |

---

## 推荐的下一步：先做 Waybi Pals

### 为什么是它

1. 十个想法里，只有它同时具备三点：**病毒结构是产品本身**（不拉人就玩不了）、**有一批月收入 $5 万到 $100 万的同类可以对标**（多为估计），以及**吉祥物资产 100% 复用**。
2. 与 Waybi Friends 独立版的引擎结论（Flutter + Swift 小组件）完全兼容，可以合成一个 app：Friends 的放置房间负责单人留存，Pals 负责社交增长。
3. 时间窗口好：情人节（2027-02-14）和春节（2027-02-06，羊年）都是共养宠物和送礼的天然节点，1 月下旬上线正好赶上。

**一并决定：** 如果老板希望 Friends 保持纯单人放置游戏，那 Pals 就作为独立 app 上架，用同一套代码和角色，但要在核心玩法上和 Friends 明显区分，避免 4.3(a)。**推荐的仍然是合成一个 app。**

**并行小项目：** #2 报平安只要 1–2 周，可以在 Pals 等待审核期间做，也可以做成 Pals 里"给搭档报平安"的功能来验证需求。

### 30 天上线计划（D1 = 2027-01-04；圣诞和新年期间苹果审核可能放缓，以 Apple 公告为准）

| 时间 | 开发 | 增长与内容 |
| --- | --- | --- |
| 准备期（12/20–1/3） | 定下"合成一个 app"还是"独立 app"；在 App Store Connect 建记录、注册名字；规划付费产品 | 在 waybi.co 下载位旁边放 Pals 等候名单（与网站改版协调）；开 TikTok 和小红书账号；用吉祥物拍 10 条预热素材 |
| 第 1 周（D1–D7） | 配对（共养码和深链）；D1 数据模型和 Worker API；宠物状态机；喂、摸、戳 | 每天发 1 条 TikTok + 1 篇小红书（开发日记、角色设定、"你想和谁一起养"投票） |
| 第 2 周（D8–D14） | 主屏和锁屏小组件（SwiftUI + App Group）；APNs"戳一下"；一起专注 + Live Activity；分享卡片 | 招 10–20 个微型创作者（学习、情侣、可爱向，粉丝 1K–5 万），发 TestFlight 邀请；开始"异地恋共养"系列剧情 |
| 第 3 周（D15–D21） | 付费墙（StoreKit 2 订阅 + 终身 + 装扮）；举报和拉黑；隐私政策；中英双语；TestFlight 外测 50–100 人 | 收集测试用户的真实桌面截图和录屏，作为 UGC 素材；准备 3 个 Custom Product Page（TikTok 学生、小红书情侣、通用） |
| 第 4 周（D22–D30） | 修复 bug；提交审核（留 3–5 天缓冲）；上线 | 上线当天集中发布；创作者同步发；第一周每天 2–3 条 TikTok + 1–2 篇小红书；情人节和春节装扮在上线后 1–2 周推出 |

### ASO 关键词

**英文（新澳用"英澳 + 英英"两套本地化做交叉覆盖 [46][47]；美区用英美）：**
- 标题（30 字符）：`Waybi Pals: Pet Widget Friends`
- 副标题：`Raise a cute pet with your BFF`
- 关键词（100 字符，逗号分隔）：`virtual,couple,bestie,long distance,focus,study,streak,corgi,cat,cozy,lock screen,shared,habit`
- 英英本地化换另一批词：`bff,boyfriend,girlfriend,cute,kawaii,companion,pomodoro,together,care,tracker`
- **不要用 Tamagotchi、Widgetable、Locket 等商标或竞品名**（2.3.7）。

**中文（只对美区（简/繁）、新加坡（简）、台湾和香港（繁）有效；新澳不索引中文 [46]）：**
- 标题：`Waybi Pals：和好友共养小宠物`
- 副标题：`情侣闺蜜小组件・一起专注打卡`
- 关键词：`电子宠物,共养,情侣,闺蜜,异地恋,小组件,桌面宠物,专注,学习,自律,打卡,柯基,猫咪,锁屏`
- 繁体用 OpenCC 转换后人工校对。

### TikTok 和小红书内容计划

**四个内容支柱：**
1. 小组件实拍：桌面改造，"看对方刚刚喂了柯基"。
2. 情侣、闺蜜、异地恋剧情：录屏加 POV 文案，比如"POV: your long-distance bf forgot to feed our corgi"。
3. 和 Sett 一起学习：Live Activity 延时摄影。
4. 吉祥物小剧场：Waybi 是话痨小鸟，Clover 是高冷猫，Sett 是憨憨柯基。

**发布节奏：**
- TikTok：上线前每天 1 条，上线后每天 2–3 条。数据好的那条复制拍 3 个版本；有一定播放量的视频，用小预算投 Spark Ads 放大。这是独立开发者常用的打法，有效性是个案经验 [61]。
- 小红书：每天 1 篇图文或短视频。标题示例："和异地男友一起养了只柯基🐶""留学生自律神器｜闺蜜共养小组件"。小红书限制外链，**让用户直接搜 app 名**。

**季节节点：**
- 春节（2/6）：小羊装扮。
- 情人节（2/14）：双人限定装扮。
- 学期开学：一起专注挑战。
- 每周日：宠物周报，可分享。

**指标：** 每条内容都要看三个数：完播率、收藏数（小红书）、App Store 页面访问数（用 CPP 区分渠道）。

### 定价实验

- **产品（新西兰区 / 美区）：**
  - 年费 NZ$34.99 / $19.99，7 天试用。
  - 月费 NZ$5.99 / $3.99。
  - 终身 NZ$69.99 / $39.99。
  - 装扮包 NZ$2.99–7.99。
  - **不上周订阅。**
- **实验 A（付费墙位置，上线后第 1–2 周）：** "配对成功后立刻弹带试用的软付费墙"对比"第一次一起专注完成后再弹"。看安装→试用、试用→付费、D7 留存。参考：onboarding 付费墙带试用，安装转付费约为 app 内付费墙的两倍 [3]；多页 onboarding 付费墙更好 [4]。
- **实验 B（主推方案，第 3–4 周）：** 默认选中年费 vs 默认选中终身。
- **实验 C（商店页，App Store 产品页优化 PPO）：** 图标用柯基单人、猫狗双人还是三只全家福；第一张截图用小组件还是情侣剧情。
- **推广码：** 给创作者用 Offer Codes 送终身或一年会员（以 App Store Connect 当前支持的类型为准）。

### 成败判定指标（建议值，不是行业数据）

上线 30 天后看：

- D1 留存 ≥ 35%，D7 ≥ 15%。
- 新用户 24 小时内完成配对 ≥ 40%。
- 病毒系数 k ≥ 0.3（平均每个用户带来的新安装数）。
- 安装→付费 ≥ 1.5%。亚太中位数为 2.4% [1]，但社交 app 的免费核心更大，所以门槛放低。

如果配对率低于 20%，或者 D7 低于 8%，先改核心玩法，不要加大内容投入。

---

## 证据薄弱处与待核实事项

- Widgetable、Pengu、Finch、Focus Friend（2026-09）、Brainrot、WikiCamps、Snug 等的月收入，都是第三方模型估算，各家相差可以达到数倍。只用来判断数量级。
- 「死了么/Demumu」没有公布下载量和收入；"冲上付费榜第一"有多家媒体交叉印证，但持续性存疑。
- 新西兰 Learner 考试人次是 2013 年的历史数据，最新数据需要查 NZTA 开放数据。
- 澳洲 2024–25 财年入籍约 16.5 万是二手报道，需要以 Home Affairs 官方数据为准。
- 小红书在澳洲约 70 万月活是 2024 年末的数字；新西兰没有数据。
- Apple Foundation Models 是否覆盖简体中文，是按 Apple Intelligence 的语言支持推断的，框架本身没有单独的语言列表；开发者论坛也有国行机型不可用的反馈 [51]。
- 奥克兰遛狗规则数据能否机器读取、是否可以商用，需要联系 Auckland Council 确认。
- Make Me a Hanzi 等笔顺数据的许可证，需要在使用前确认。

---

## 来源

（访问日期均为 2026-12-19，括号内是发布或数据日期）

1. RevenueCat — State of Subscription Apps 2026（2026-03）：https://www.revenuecat.com/state-of-subscription-apps/
2. RevenueCat — Subscription app trends & benchmarks 2026（2026-03-19）：https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026
3. Adapty — State of In-App Subscriptions 2026 key findings（2026）：https://adapty.io/blog/mobile-app-monetization-2026/ ；报告页：https://adapty.io/state-of-in-app-subscriptions-report/
4. Superwall — Multi-page onboarding paywalls convert 37% better（2026，数据 2026-02 至 05）：https://www.superwall.com/blog/new-postmulti-page-onboarding-paywalls-convert-37-better-than-single-page-heres-why
5. TechCrunch — Consumers spent more on mobile apps than games in 2025（Sensor Tower State of Mobile 2026，2026-01-21）：https://techcrunch.com/2026/01/21/consumers-spent-more-on-mobile-apps-than-games-in-2025-driven-by-ai-app-adoption
6. Appfigures — The App Store Just Logged Its Biggest Release Year in Nearly a Decade（2025-12-05）：https://appfigures.com/resources/insights/20251205/2-the-app-store-just-logged-its-biggest-release-year-in-nearly-a-decade
7. Appfigures — The App That Dethroned ChatGPT Isn't What You'd Expect（Focus Friend，2025-09-05）：https://appfigures.com/resources/insights/20250905?f=1
8. Adapty Paywall Library — Focus Friend（截图 2026-09-28，估计）：https://adapty.io/paywall-library/focus-friend/
9. Apple Newsroom — 2025 App Store Awards（2025-12-04）：https://www.apple.com/newsroom/2025/12/apple-unveils-the-winners-of-the-2025-app-store-awards/
10. MobileSyrup — 2026 App Store Awards winners（2026-12-03）：https://mobilesyrup.com/2026/12/03/2026-app-store-awards-winners/
11. GeekWire — Tiny Seattle studio's camera app wins iPhone App of the Year（2026-12）：https://www.geekwire.com/2026/not-boring-at-all-tiny-seattle-studios-camera-app-wins-apples-iphone-app-of-the-year/
12. screensdesign — (Not Boring) Camera（估计）：https://screensdesign.com/apps/not-boring-camera/
13. TechCrunch — Locket's social app is picking up steam with Gen Alpha（2025-11-03）：https://techcrunch.com/2025/11/03/lockets-social-app-is-picking-up-steam-with-gen-alpha
14. Appfigures — Widgetable insight（2023-07-21）：https://appfigures.com/resources/insights/20230721?f=2
15. AppGoblin — Widgetable（Android，估计）：https://appgoblin.info/apps/com.widgetable.theme.android
16. App Store — Widgetable: Besties & Couples：https://apps.apple.com/us/app/widgetable-besties-couples/id1641107226
17. screensdesign — Pengu / Friends（估计，未注明日期）：https://screensdesign.com/discover/apps/pengu-raise-virtual-ai-pets/
18. Sensor Tower — 2025 Q1 Top 5 Virtual Pet（英国）：https://sensortower.com/blog/2025-q1-unified-top-5-virtual%20pet-units-gb-62f83d1bf5dff39390bc09c4
19. TechCrunch — Pixel Pals has hit 50K subscribers（2023-10-18）：https://techcrunch.com/2023/10/18/reddit-may-have-killed-apollo-but-the-developers-new-pixel-pals-app-has-hit-50k-subscribers
20. Adapty Paywall Library — Finch（估计）：https://adapty.io/paywall-library/finch/
21. Deconstructor of Fun — How Finch uses gamified widgets：https://www.deconstructoroffun.com/blog/x0hd2ssr80y5n7gv0w967pg7hwd7tl
22. PC Gamer — Bongo Cat is actually losing us money（2025-06）：https://www.pcgamer.com/gaming-industry/game-development/top-10-steam-game-bongo-cat-is-actually-losing-us-money-says-dev-which-is-fine-because-its-been-great-for-business-before-we-knocked-on-50-doors-now-they-are-coming-to-us
23. Semafor — "Are You Dead?" tops China's paid app list（2026-01-12）：https://www.semafor.com/article/01/12/2026/are-you-dead-tops-chinas-paid-app-list
24. 界面新闻（英文）— China's viral "Are You Dead?" app taps urban loneliness（2026-01）：https://en.jiemian.com/article/13883722.html
25. BGR — "Are You Dead?" is the #1 paid iPhone app in China（2026-01）：https://bgr.com/2074610/are-you-dead-top-paid-iphone-app-china
26. Snug Safety — App Store：https://apps.apple.com/us/app/snug-safety/id1122758716 ；Starter Story 创始人访谈（数字未核实）：https://www.starterstory.com/preet-anand
27. TechCrunch — MyFitnessPal has acquired Cal AI（2026-03-02）：https://techcrunch.com/2026/03/02/myfitnesspal-has-acquired-cal-ai-the-viral-calorie-app-built-by-teens
28. TechCrunch — Gemini tops the App Store thanks to Nano Banana（2025-09-16）：https://techcrunch.com/2025/09/16/gemini-tops-the-app-store-thanks-to-new-ai-image-model-nano-banana/
29. TechCrunch — Image AI models now drive app growth（2026-05-04）：https://techcrunch.com/2026/05/04/image-ai-models-now-drive-app-growth-beating-chatbot-upgrades/
30. Pulse 2.0 — Woofz founder interview（公司自报）：https://pulse2.com/woofz-profile-natalia-shahmetova-interview/ ；screensdesign 遛狗轨迹类 app：https://screensdesign.com/categories/dog-walking-tracker-apps/
31. Scoop — Companion Animals NZ 2024 Pet Data Report（2025-03）：https://www.scoop.co.nz/stories/AK2503/S00032.htm
32. Auckland Council — Policy on Dogs 2025：https://www.aucklandcouncil.govt.nz/content/dam/ac/docs/plans-projects-policies-reports-bylaws/misc/policy-on-dogs-2025.pdf ；公共场所遛狗规则：https://www.aucklandcouncil.govt.nz/dogs-animals/guide-for-dog-owners/Pages/rules-dogs-public-places.aspx
33. Stats NZ — 2023 Census, People of Asian ethnicities：https://www.stats.govt.nz/assets/2023-Census/2023-Census-ethnicity-infographics/People-of-Asian-ethnicities-living-in-Aotearoa-New-Zealand.pdf ；RNZ 中文：https://www.rnz.co.nz/news/chinese/535223/large-proportion-of-chinese-new-zealanders-born-overseas
34. ABS — 2021 Census media release：https://www.abs.gov.au/media-centre/media-releases/2021-census-nearly-half-australians-have-parent-born-overseas ；SBS：https://www.sbs.com.au/language/chinese/en/article/mandarin-remains-as-most-spoken-language-other-than-english-in-australia-2021-census-data-shows/e3i1092hf
35. UTS ACRI — Why Australian politicians are flocking to Little Red Book（2024-12-12）：https://www.uts.edu.au/acri/research-and-opinion/commentary/why-australian-politicians-are-flocking-little-red-book-engage-chinese-voters
36. Tourism New Zealand — China Market Snapshot 2025：https://www.tourismnewzealand.com/assets/insights/market-overview/21402-TNZ-Insights-MarketSnapshots-2025-China-v3.pdf
37. TTG Asia — New Zealand visa trial lifts China arrivals（2026-05-22）：https://www.ttgasia.com/2026/05/22/new-zealand-visa-trial-lifts-china-arrivals/
38. 中国外交部领事服务网 — 驻克赖斯特彻奇总领馆交通安全提醒（2023-03-14）：https://www.mfa.gov.cn/wjbzwfwpt/kzx/tzgg/202303/t20230314_11040585.html
39. Drive (NZTA/ACC) — About the learner licence test（考试语言、题数）：https://drive.govt.nz/learner-licence/about-the-learners-licence-test
40. Drive — Copyright（非商业使用条款）：https://drive.govt.nz/about-us/copyright
41. data.govt.nz — Driver licence pass rates dataset：https://catalogue.data.govt.nz/dataset/driver-licence-pass-rates-dataset
42. App Store — Road Code Test Prep NZ（竞品，14 种语言）：https://apps.apple.com/ca/app/road-code-test-prep-nz/id6776490777
43. NSW Government — Driver Knowledge Test（DKT 语言）：https://www.nsw.gov.au/driving-boating-and-transport/driving-nsw/driver-and-rider-licences/driver-licences/driver-licence-tests/driver-knowledge-test
44. Home Affairs — Citizenship statistics：https://homeaffairs.gov.au/research-and-statistics/statistics/citizenship-statistics ；二手报道（16.5 万）：https://www.legit.ng/world/1745432-australia-grants-citizenship-165193-foreigners-190-countries/
45. 儿童中文竞品价格：KooBits https://www.koobits.com/chinese ；Studycat https://apps.apple.com/us/app/-/id547571511 ；GoPlay Chinese https://apps.apple.com/app/id1501146388 ；HelloChinese https://apps.apple.com/us/app/-/id1001507516
46. Apple — App Store Connect Help: App Store localizations：https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations
47. AppTweak — Cross-localization on the App Store：https://www.apptweak.com/en/aso-blog/how-to-benefit-from-cross-localization-on-the-app-store
48. MacRumors — Apple adopts tighter China App Store rules（ICP，2023-10-03）：https://www.macrumors.com/2023/10/03/apple-adopts-tighter-china-app-store-rules/
49. Apple — App Review Guidelines（现行版）：https://developer.apple.com/app-store/review/guidelines/
50. Apple Developer News — Updated App Review Guidelines now available（2025-11-13）：https://developer.apple.com/news/?id=ey6d8onl ；TechCrunch：https://techcrunch.com/2025/11/13/apples-new-app-review-guidelines-clamp-down-on-apps-sharing-personal-data-with-third-party-ai
51. Apple Newsroom — Foundation Models framework（2025-09）：https://www.apple.com/au/newsroom/2025/09/apples-foundation-models-framework-unlocks-new-intelligent-app-experiences/ ；Cult of Mac：https://www.cultofmac.com/news/apple-foundation-models-framework ；开发者论坛（国行机型问题）：https://developer.apple.com/forums/thread/855201
52. Apple Developer Forums — Family Controls (Distribution) entitlement review timeline：https://developer.apple.com/forums/thread/809190
53. Adapty Paywall Library — Brainrot（估计）：https://adapty.io/paywall-library/brainrot/ ；TrustMRR — KeepFocus（自报）：https://trustmrr.com/startup/keepfocus
54. 信件解读竞品：BriefAI https://apps.apple.com/us/app/-/id6757674090 ；xPlainly https://play.google.com/store/apps/details?id=app.xplainly ；Totoy https://apps.apple.com/py/app/totoy-ai-document-explainer/id6451316814
55. pub.dev — home_widget：https://pub.dev/packages/home_widget
56. Appfigures — This Week in Apps: Converting Much?（CPP 使用率，2025-07-18）：https://appfigures.com/resources/this-week-in-apps/20250718
57. Royal Museums Greenwich — Lunar New Year dates（2027-02-06 羊年）：https://www.rmg.co.uk/stories/time/lunar-new-year-dates-animals-zodiac
58. Appfigures — This Week in Apps（2026-02-13，Remini、Bending Spoons）：https://appfigures.com/resources/this-week-in-apps/20260213
59. AppGoblin — Agapé（估计）：https://appgoblin.info/apps/1507907556
60. AppGoblin — Passport Photo-ID Photo Cutout（估计）：https://appgoblin.info/apps/1437484611
61. Indie Hackers — The $10K MRR B2C playbook（个案经验）：https://www.indiehackers.com/post/the-10k-mrr-b2c-playbook-nobody-wants-you-to-know-6ce7092111
62. 人人都是产品经理 — 独立开发两年复盘：上了首页推荐，月入仍不足 3000（反面案例）：https://www.woshipm.com/pd/6198096.html
