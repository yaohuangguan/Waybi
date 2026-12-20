# Clover 识字 stroke data

Published at https://waybi.co/clover/stroke-data, with these two files next to this page:

- `strokes.json`: copy of `assets/content/strokes.json` from the current app release
- `ARPHICPL.TXT`: copy of `assets/content/ARPHICPL.TXT`, unaltered

Clover 识字 animates and checks stroke order using stroke outlines and medians from [Make Me a Hanzi](https://github.com/skishore/makemeahanzi) (`graphics.txt`), which are derived from the fonts AR PL KaitiM GB and AR PL UKai by Arphic Technology.

**What we changed.** We kept only the 300 characters in the app's curriculum and re-encoded the entries as one JSON object. The stroke outlines and medians are unchanged. First modified 2026-12-19. The `notice` field inside `strokes.json` says the same.

**Licence.** The modified data is distributed under the Arphic Public License; see `ARPHICPL.TXT`. You may copy, modify and redistribute it under that licence. There is NO WARRANTY for this data.

Questions: support@waybi.co

---

# Clover 识字 笔顺数据

Clover 识字 的笔顺动画和描写检查使用 [Make Me a Hanzi](https://github.com/skishore/makemeahanzi)（`graphics.txt`）的笔画轮廓和中线数据，这些数据源自文鼎科技（Arphic Technology）的 AR PL KaitiM GB 和 AR PL UKai 字体。

**我们的修改：** 只保留了应用课程里的 300 个字，并把条目重新编码成一个 JSON 对象；笔画轮廓和中线没有改动。首次修改日期 2026-12-19。`strokes.json` 里的 `notice` 字段有同样的说明。

**许可：** 修改后的数据按 Arphic Public License 发布，见 `ARPHICPL.TXT`。你可以按该许可复制、修改和再发布。本数据不提供任何担保。

联系我们：support@waybi.co
