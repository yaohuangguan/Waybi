# Waybi 定位：新西兰智能摄像头导航（NZ Smart Camera Navigation）

日期：2026-12-19 · 状态：名称、早鸟价、家人共享时间点已确认（2026-12-19）；尚未提交 App Store Connect

## 一句话定位

> **Waybi 是围绕新西兰官方安全摄像头打造的导航：开车时提前告诉你前方的测速、区间测速、闯红灯摄像头和奥克兰公交车道。导航免费，提醒一次买断。**
>
> EN: *Waybi is navigation built around New Zealand's official safety cameras — it tells you what's ahead before you reach a speed, average-speed or red-light camera, or an Auckland bus lane. Navigation is free; alerts are a one-time unlock.*

旧定位是“导航 + 旅行伙伴”（`Navigation, with a companion`）。这个说法分散了卖点，用户不知道为什么要从 Google Maps 换过来。新定位把唯一而且能付费的差异点放到最前面：**新西兰本地的官方摄像头与公交车道提醒**。Waybi & Friends 拆出去做独立游戏（另见 `docs/research/waybi-friends-engine-2026-12.md`），导航 App 里保留入口，但不再作为主卖点。

## 为什么是现在

| 事实 | 来源 |
| --- | --- |
| NZTA 已从警方手里接管全国安全摄像头网络，计划到 2027 年扩展到约 200 台（固定、流动、闯红灯、区间测速）。 | [NZTA](https://nzta.govt.nz/media-releases/nzta-completes-transfer-of-safety-camera-network)、[Autotrader NZ](https://autotrader.co.nz/news/nzta-now-controls-the-speed-camera-network) |
| 2026 年全国铺开区间测速：已确认 17 组站点，2026 年 3–6 月新交付 8 条区间测速路段（Matakana Rd、Upper Hutt SH2、Te Hauke–Pakipaki SH2、Rotorua SH5 等）。 | [NZTA 区间测速](https://nzta.govt.nz/media-releases/average-speed-safety-cameras-to-be-rolled-out-across-the-country)、[新站点列表](https://nzta.govt.nz/safety/driving-safely/safety-cameras/about-safety-cameras/fixed-safety-camera-locations/new-average-speed-safety-camera-sites)、[1News 2026-03-17](https://www.1news.co.nz/2026/03/17/where-nzs-next-average-speed-safety-cameras-are-being-installed/)、[ANSR Q2 2026 报告](https://www.ansr.transport.govt.nz/assets/Road-Safety-Objectives-Report-Q2-2026-002.pdf) |
| 奥克兰公交车道罚款统一 NZ$150；Newmarket 一个公交车道摄像头一年开出约 430 万元罚单。 | [AA](https://aa.co.nz/membership/aa-directions/driver/road-rules-understanding-bus-lanes)、[Autotrader NZ](https://autotrader.co.nz/news/auckland-bus-lane-camera-issued-4-3-million-worth-of-fines-last-year-aa-says-something-isnt-right) |
| 摄像头测速罚款按超速档位从 NZ$30 到 NZ$630。 | [NZTA 罚款表](https://nzta2.cwp.govt.nz/safety/driving-safely/safety-cameras/about-safety-camera-notices/safety-camera-notices-and-penalties)、[NZ Police FAQ](https://www.police.govt.nz/faq/what-are-fees-speeding) |
| 本次检索没有找到 Google Maps 在新西兰提供摄像头提醒的证据（未核实，发布前用 iPhone 实测确认）。Radarbot 等全球测速 App 的商店页面没有写明新西兰覆盖情况（未核实）。现有 “Kiwi Traffic / NZ Traffic Cameras” 类 App 是看路况摄像头画面，不是测速提醒。 | [Kiwi Traffic](https://apps.apple.com/us/app/kiwi-traffic/id1527904781)、[NZ Traffic Cameras](https://apps.apple.com/app/id1513371172)、[Radarbot](https://apps.apple.com/us/app/radarbot-speed-camera-detector-traffic-alerts/id1099797635) |

仓库里打包的 NZTA 快照有 129 个固定摄像头：定点测速 61、区间测速 32、闯红灯 36（`apps/server/data/cameras.json`）。线上 Worker 每 6 小时同步一次官方列表。

## 目标用户（按付费意愿排序）

1. **奥克兰通勤司机**：天天走同一条路，最怕公交车道和 T2/T3 车道的 NZ$150 罚单。卖点是公交车道提醒、Route Watch 和 Plus 的一次买断。
2. **华人新移民 / 新司机**：不熟悉本地规则，喜欢中文语音，在小红书、微信群、天维网上互相推荐。卖点是中文界面与语音、“电子眼”提醒和公交车道提醒。
3. **自驾游客 / 租车用户**：一两周的行程，路线陌生，区间测速是新东西。卖点是全国区间测速与定点测速、停车和步行接驳。注意 7 天免费试用基本覆盖一次短途旅行，这个人群主要带来下载量和评分，付费靠前两类人。
4. **长途 / 跨城司机**（汉密尔顿、陶朗加、惠灵顿）：2026 年新区间测速路段主要在国道上。

## 竞争对比（我们说什么）

| | Waybi | Google Maps / Apple Maps | Waze | 全球测速 App |
| --- | --- | --- | --- | --- |
| NZTA 官方固定摄像头（定点、区间、闯红灯） | ✓ 官方数据，每 6 小时同步 | 新西兰提醒未核实 | 社区上报，质量不一 | 新西兰覆盖未核实 |
| 奥克兰公交车道 / T2/T3 提醒 | ✓ AT 官方几何与时段 | ✗ | ✗ | ✗ |
| 中文导航语音 | ✓ | 部分 | 部分 | 少见 |
| 价格 | 导航免费，Plus NZ$19.99 一次买断 | 免费 | 免费 | 多为订阅 |

对外说法：**不是“又一个地图”，是“懂新西兰路规的导航”。** 不贬低 Google Maps（沿用官网“We admire Google Maps”的语气）。

## 售卖方案

### 价格结构（保持现有实现，不改代码）

- 免费：导航、地图上全部摄像头、行程简报里的摄像头数量、停车。免费版要足够好，好评和口碑都靠它。
- **Waybi Plus NZ$19.99，一次买断**（`co.waybi.ios.unlock`），7 天免费试用（`co.waybi.ios.unlock.trial7`）。
- 主打话术：**“一张公交车道罚单 NZ$150，Waybi Plus 一次 NZ$19.99，不是订阅。”** 这是事实对比，不承诺“保证不被罚”。首发两周改成“首发价 NZ$9.99”。

### 已确认（2026-12-19）

1. **上线早鸟价**：上架后前 14 天 NZ$9.99，之后恢复 NZ$19.99。在 App Store Connect 的内购价格计划里排期（非消耗型商品没有促销优惠可用）。同一天把商店推广文本换成 `promotionalTextLaunch`，并设置官网的 `VITE_PLUS_LAUNCH_PRICE_UNTIL`，官网到期后自动恢复原价。操作步骤见 `docs/billing.md`。
2. **家人共享：上架先不开，第 15 天（恢复 NZ$19.99 当天）再开**，只开在 `co.waybi.ios.unlock` 上，开后最多 5 位家庭成员一起用 Plus。理由：这个开关开了就关不掉，但可以随时晚开；非消耗型商品晚开也会覆盖之前买过的人，早鸟买家不吃亏。早鸟两周只算个人购买，第 15 天多一个宣传节点：“恢复原价，但现在一家人都能用”，卖点话术“一家两台车，一次买断”留到那天用。`co.waybi.ios.unlock.trial7` 永远不开：试用如果被共享，家人会继承买家的试用开始时间，自己就再也不能试用了。第 15 天的操作清单、商店文案（`promotionalTextFromDay15`、`familySharingLineFromDay15`）和官网的 `VITE_PLUS_FAMILY_SHARING_FROM` 见 `docs/billing.md`。

### 可以考虑的调整（需要负责人决定）

1. **游客与试用期**：7 天试用对游客等于免费。可以保留，用来换下载量和好评；也可以以后改成 3 天，或者单独上架一个“旅行通行证”。先上线，看数据再定。
2. **Route Watch**：现在只给服务端 Plus 账号。以后如果做成订阅，就作为单独的高级档，不和一次买断混在一起。

## App Store 上架资料

完整文案在 `docs/release/app-store-metadata.json`。

| 字段 | en-AU | zh-Hans |
| --- | --- | --- |
| 名称（≤30） | Waybi: NZ Camera Navigation | Waybi：新西兰电子眼导航 |
| 副标题（≤30） | Speed camera & bus lane alerts | 测速·红绿灯·公交车道提醒 |
| 关键词（≤100，不重复名称和副标题里已有的词） | gps,traffic,red light,average,safety,nzta,auckland,wellington,christchurch,driving,map,new zealand（en-GB 另一组：电子眼,测速,公交车道,中文导航,route,commute,voice,speedcam,tourist,rental,road trip） | 摄像头,测速,区间测速,限速,红绿灯,公交车道,奥克兰,惠灵顿,基督城,汉密尔顿,自驾,地图,中文导航,语音,通勤,NZTA,新西兰（新西兰商店不索引，仅展示） |
| 主类别 / 次类别 | Navigation / Travel | 导航 / 旅游 |

说明：

- 主屏幕上的 App 名仍然是 “Waybi”，商店名加描述性后缀，Waze、Radarbot 都是这么做的。
- 中文用“电子眼”，这是华人司机最常搜的说法；英文用 NZTA 官方说法 “safety camera”，也覆盖 “speed camera”。
- 不使用 “radar / detector” 等词：Waybi 不探测流动测速，这类词属于误导性关键词（审核指南 2.3.7）。
- **新西兰和澳洲商店只索引 English (Australia) 和 English (U.K.) 的文案**（[Apple 官方本地化表](https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations)）。所以 zh-Hans 的中文关键词在新西兰搜不到，只用于给中文系统的手机显示中文文案。
- **对策：多加一个 en-GB 本地化。** 可见文案和 en-AU 一样，关键词另写一组，关键词位翻倍。en-GB 关键词里试放了几个中文词（电子眼、测速、公交车道、中文导航）；中文词能否被搜到**未核实**，上线后在新西兰商店搜“电子眼”确认，不行就换成英文词。
- 华人用户主要靠小红书、微信群和口碑获取，不要指望商店中文搜索。

### 截图脚本（6.9" iPhone，中英各一套）

1. **“前方 300 米 区间测速”**：导航中，摄像头提醒卡在转向卡下方。英文标题：*Know every NZTA camera before you reach it.*
2. **“公交车道，提前知道”**：奥克兰公交车道提醒。英文：*Auckland bus lanes, called out in time.*
3. **“出发前就知道沿途有几个摄像头”**：行程简报。英文：*Journey Brief: ETA, traffic, cameras on route.*
4. **“全国官方摄像头地图”**：地图图层。英文：*Every published NZTA fixed camera, updated automatically.*
5. **“中文语音导航”**：中文界面。英文：*English or Chinese voice guidance.*
6. **“一次买断，不是订阅”**：Plus 页面。英文：*Plus: one-time unlock. 7 days free.*

截图必须来自正式分发版本（`pending` 里已有这一项），示例路线用公共地点，不使用私人地址。

## 上线渠道（30 天）

| 周 | 动作 |
| --- | --- |
| 第 1 周 | 官网首屏放下载按钮（本次已改），设置 `VITE_APP_STORE_URL`；`/safety-camera-navigation/` 增加 “2026 新区间测速路段” 内容，追 NZTA 新闻做 SEO |
| 第 2 周 | 小红书 / 微信群 / 天维网：中文短视频“奥克兰公交车道 $150 罚单怎么避免”“新西兰区间测速怎么算”；每条都放 waybi.co |
| 第 3 周 | Reddit r/auckland、r/newzealand，按版规以开发者身份发帖，诚实说明数据来源和局限；联系驾校和新移民服务机构 |
| 第 3 周初 | 早鸟价第 14 天结束：检查商店价格是否已恢复 NZ$19.99，推广文本换回常规版 |
| 第 4 周 | 看转化：试用开始率、试用转付费率、早鸟期与原价期的转化对比、评分；决定试用期是否调整 |

## 风险与边界

- **舆论风险**：1News（2026-10-30）报道了“地图 App 的测速提醒可能让司机习惯超速”的研究（[链接](https://1news.co.nz/2026/10/30/speed-camera-alerts-on-map-apps-may-train-drivers-to-speed/)）。所有文案都强调“知道规则、稳稳开”，不写“躲摄像头、避开罚单”。截图和视频里不出现超速画面。
- **数据边界**：只有 NZTA 公布的固定摄像头，没有流动测速和摄像头方向；公交车道提醒目前只覆盖奥克兰（惠灵顿、基督城只是地图提示的试点，见 `docs/christchurch-wellington-transit-corridors.md`）。商店和官网文案都已按这个边界写。
- **审核**：基于执法部门公开的数据做提醒，Apple 允许（不涉及非官方的检查点上报）。文案避免“保证”“合法规避”等字眼。
- **NZTA 数据条款**：Road Intelligence API 已标注 `commercialRedistribution: false`。App 内使用 NZTA 数据没问题，但不要把摄像头数据打包转卖。

## 待负责人确认

- [x] 同意新商店名称和副标题（2026-12-19）
- [x] 上线早鸟价 NZ$9.99 两周；家人共享第 15 天开启（2026-12-19）
- [ ] 7 天试用是否保留
- [ ] App Store 正式链接出来后，在 Cloudflare 构建环境设置 `VITE_APP_STORE_URL`
