# 开工最小读取（省 token 版）

> 本文件是「每次开工读什么」的唯一规矩。旧内容没删，全部原文留在各文件的 `*.archive.md` / `*.full.bak`。
> 2026-10-17 瘦身，原文件完整备份在 `D:\Project\_team_backup_20261017-014215\`。

## 一、每轮开工只读这 3+1 个（合计 ≈ 100 KB，约 3.5 万 token）

| 读什么 | 位置 | 大小 |
| --- | --- | --- |
| 当前状态 | `Game/.team/STATE.md` —— 只看尾部「§最近快照」，别从头读 | 34.7 KB |
| 当前任务板 | `Game/.team/BOARD.md` —— 「阻塞与风险」+「子任务与写作用域」两段 | 7.8 KB |
| 自己那张角色卡 | `Game/.team/roles/<你的名字>.md` | 5~57 KB |
| 接口（只在改跨模块接口时读） | `Game/.team/INTERFACE.md` | 27.1 KB |

**角色卡只读「活着的那几段」**：头部导语 + 卡里标出的「对外需求」+ 自己最近 1~2 次交付。
卡里的历史交付在 `roles/<名字>.archive.md`（含 309 KB 的旧内容），用时先 grep。

## 二、⛔ 三条硬线

1. **不整文件读** `*.archive.md`、`*.full.bak`、`DECISIONS.archive.md`。先 `grep -n "<关键词>"`，再 `read offset/limit` 只取那一段。
2. **同一轮不重复读同一个文件**。组长读过的结论直接转述，不要每个队员再读一遍。
3. **不读 `_archive-index.md` 全文**（38 KB 行号表）：只 grep 你要的那一节，例如 `grep -n "task-80" _archive-index.md`。

## 三、归档对照表（原文都在，没丢）

| 文件 | 现役 | 归档（原文） | 归档里是什么 |
| --- | --- | --- | --- |
| `DECISIONS.md` | 103.1 KB | `DECISIONS.archive.md` 201 KB | D-01~D-122 裁决原文 |
| `BOARD.md` | 7.8 KB | `BOARD.archive.md` 54.3 KB | 第 1~5 轮历史派活原文 |
| `STATE.md` | 34.7 KB | `STATE.archive.md` 82.8 KB | §1~§25 旧快照 |
| `INBOX.md` | 30.5 KB | `INBOX.archive.md` 24.1 KB | 30 条已结案留言 |
| `roles/*.md` 9 张 | 210.8 KB | `roles/*.archive.md` 118 KB | 旧交付 / 旧判定 |
| 角色卡原始全文 | — | `roles/*.full.bak`（309 KB） | 瘦身前逐字原文 |

**总量**：上表 6 个常读文件 1,543.8 KB → 414.0 KB，省 73%。
**但每轮真正读的只有 3 个**：`STATE.md` 最新快照 + `BOARD.md` 两段 + 自己那张卡 ≈ **65~100 KB**。

## 四、查旧账的正确姿势（照抄）

```powershell
# 1) 找行号
Select-String -Path 'D:\Project\Game\.team\DECISIONS.archive.md' -Pattern 'D-88' -Encoding utf8
# 2) 只读那一段（read 工具）
#    file_path=D:\Project\Game\.team\DECISIONS.archive.md  offset=<行号>  limit=40
```

## 五、下次再瘦的刀口（需要时才做）

- `DECISIONS.md` 103 KB 仍最大：把 ≤D-100 的裁决压成一行摘要（现只留索引），再省 ~50 KB。
- `INTERFACE.md` 27 KB：按模块拆成小文件，谁改哪个模块读哪个。
- 归档索引 `_archive-index.md` 383 行：需要时再生成，别常驻读。
