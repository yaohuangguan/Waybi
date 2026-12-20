# Waybi & Friends Privacy Policy

Last updated: 20 December 2026. Applies to Waybi & Friends for iPhone, version 1.0 and later.

[中文版本在下方](#waybi-和朋友们隐私政策)

## The short version

- No account, no email, no phone number, no location, no contacts, no photos, no ads, no tracking.
- To raise a pet with a friend, the app stores a random device ID and what the two of you do with your pet on our server, and shares it only with the one person you invited.
- Leave the pair and the pet and its history are deleted for both of you. Delete your Pals data at any time in the app.

## Who we are

Waybi & Friends is made by Waybi, New Zealand. Contact: support@waybi.co.

## Playing on your own

The cosy room, little trips, journal and keepsakes (the Home, Journal and Bag tabs) are stored only on your iPhone. We never receive them.

The demo friend ("Try with a demo friend") runs only on your iPhone and sends nothing to us.

## Raising a pet with a pal (Waybi Pals)

When you start or join a pair, the app talks to our server at pals.waybi.co. The server runs on Cloudflare (Cloudflare Workers and D1).

| What | Why | How long |
| --- | --- | --- |
| A random device ID and a secret token, created by the app. We store only a one-way hash of the token. Not your Apple ID, not the advertising identifier. | To know which pair your phone belongs to | Until you delete your Pals data, or 400 days after you were last seen without a pair |
| The nickname and pet name you type (up to 16 characters each) | So your pal knows it's you | Until either of you leaves the pair |
| What you do with the pet: feed, play, check-in dates, focus session times, preset pokes such as "Good night" | To keep the shared pet and show your pal what you did | The latest 50 per pair; all deleted when the pair ends |
| Your language setting | To write notifications in your language | Until you delete your Pals data |
| Apple push tokens for the app, the widget and the focus Live Activity | To tell your pal's phone about your actions, and yours about theirs | Until Apple says the token is no longer valid, or you delete your Pals data |
| A shortened one-way hash of your IP address | To stop abuse (too many new devices from one network) | Up to 2 days |
| If you use "Report and leave": the reason and the reported device ID | To deal with misuse | 90 days |

Only your pal sees your nickname and your actions. There is no public profile, no search for other users and no way to contact anyone who has not shared a code with you. There is no free-text chat: pokes are a fixed list of friendly messages.

Invite codes work once and expire after 48 hours.

### Notifications

If you allow notifications, Apple's Push Notification service delivers your pal's pokes, check-ins and focus sessions to you, and updates your widgets and Live Activity. You can turn pal notifications off in the app (••• → "Notify me about my pal") or in iOS Settings.

### iCloud Keychain

The app keeps a copy of its device ID and token in your iCloud Keychain, so a new iPhone signed in to the same Apple ID keeps your pair. This copy is protected by Apple and only this app can read it; we cannot see it.

## What we don't do

We don't sell or share your data, show ads, use analytics or tracking SDKs, or use your data to train AI models. We don't ask for your name, email, phone number, location, contacts or photos.

## Your choices

- **Leave this pair**: deletes the pet and its history for both people.
- **Report and leave**: ends the pair. The other person is told only that the pair ended.
- **Delete my Pals data**: deletes your device, its pair and its history from our server, and removes the iCloud Keychain copy.
- You can also email support@waybi.co to ask what we hold or to have it deleted.

## Children

Waybi & Friends is not designed for children under 13 and is not in the App Store's Kids category. If you believe a child has used Pals, contact us and we will delete the data.

## Where data is processed

Cloudflare may process data in data centres outside your country. Data is encrypted in transit (HTTPS).

## Changes

If we change what we collect, we will update this page and the date above before the change reaches the app.

---

# Waybi 和朋友们隐私政策

更新日期：2026 年 12 月 20 日。适用于 iPhone 版 Waybi & Friends 1.0 及以后版本。

## 简要说明

- 没有账号，不收集邮箱、电话、位置、通讯录、照片，没有广告，不追踪。
- 和搭档一起养宠物时，App 会在我们的服务器上保存一个随机设备 ID，以及你们对宠物做了什么，并且只给你邀请的那一个人看。
- 结束共养后，宠物和记录对双方都会删除。你可以随时在 App 里删除自己的共养数据。

## 我们是谁

Waybi & Friends 由新西兰的 Waybi 开发。联系方式：support@waybi.co。

## 一个人玩

小屋、小旅行、旅行册和纪念品（“小屋”“旅行册”“背包”三个页面）只保存在你的 iPhone 上，我们收不到。

“先和演示搭档试试”的演示搭档也只在你的手机上运行，不会发送任何内容给我们。

## 和搭档共养（Waybi Pals）

开始或加入共养时，App 会连接我们的服务器 pals.waybi.co。服务器运行在 Cloudflare（Cloudflare Workers 和 D1）上。

| 内容 | 用途 | 保存多久 |
| --- | --- | --- |
| App 生成的随机设备 ID 和密钥令牌。令牌只保存其单向哈希值；不是你的 Apple ID，也不是广告标识符 | 知道你的手机属于哪一对搭档 | 直到你删除共养数据；没有搭档且 400 天未使用时自动删除 |
| 你填写的昵称和宠物名（各最多 16 个字） | 让搭档知道是你 | 直到任意一方结束共养 |
| 你对宠物的操作：喂食、玩耍、打卡日期、专注时间、预设的“戳一下”（如“晚安”） | 维护共同的宠物，并让搭档看到你做了什么 | 每对搭档只保留最近 50 条；共养结束时全部删除 |
| 你的语言设置 | 用你的语言发送通知 | 直到你删除共养数据 |
| App、小组件和专注实时活动的 Apple 推送令牌 | 把你的动态推送给搭档，也把搭档的动态推送给你 | 直到 Apple 告知令牌失效，或你删除共养数据 |
| IP 地址经截短的单向哈希值 | 防止滥用（同一网络注册过多设备） | 最多 2 天 |
| 使用“举报并结束共养”时：举报原因和被举报的设备 ID | 处理滥用 | 90 天 |

只有你的搭档能看到你的昵称和操作。没有公开资料，不能搜索其他用户，也无法联系没有和你分享共养码的人。没有自由文字聊天：“戳一下”只能从固定的友好内容里选。

共养码只能使用一次，48 小时后失效。

### 通知

如果你允许通知，Apple 推送服务会把搭档的“戳一下”、打卡和专注推送给你，并更新你的小组件和实时活动。你可以在 App 里（••• →“搭档的动态提醒我”）或 iOS 设置中关闭搭档通知。

### iCloud 钥匙串

App 会在你的 iCloud 钥匙串里保存一份设备 ID 和令牌，这样登录同一 Apple ID 的新 iPhone 可以继续原来的共养。这份数据受 Apple 保护，只有本 App 能读取，我们看不到。

## 我们不做的事

我们不出售或分享你的数据，不展示广告，不使用分析或追踪工具，也不用你的数据训练 AI 模型。我们不会索要你的姓名、邮箱、电话、位置、通讯录或照片。

## 你的选择

- **结束共养**：对双方删除宠物和记录。
- **举报并结束共养**：结束共养，对方只会看到“共养已结束”。
- **删除我的共养数据**：从我们的服务器删除你的设备、共养和记录，并移除 iCloud 钥匙串里的副本。
- 你也可以发邮件到 support@waybi.co，询问我们保存了哪些数据，或要求删除。

## 儿童

Waybi & Friends 不是为 13 岁以下儿童设计的，也不在 App Store 儿童类别中。如果你认为有儿童使用了共养功能，请联系我们，我们会删除相关数据。

## 数据处理地点

Cloudflare 可能在你所在国家以外的数据中心处理数据。数据传输全程加密（HTTPS）。

## 政策变更

如果我们改变收集的内容，会在 App 更新之前更新本页面和上方日期。
