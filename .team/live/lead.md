status: done
task: 全量备份到 GitHub（用户「上传到github备份，我可能要失去所有本地数据」）
at: 2026-12-14 16:40
role: lead
note: 私有仓库 https://github.com/bdfzzyq-ops/RogueSide-Backup + Release v2026-12-14-1 四个资产已上传并逐个 sha256 比对一致：全量 zip 140.4 MB / 5201 项（含 build 的 118 MB exe、`.env.local` 真 key、`.team` 827 个日志）、出包 zip 49.3 MB、公开仓库 git bundle 18.7 MB（演习 clone 出 HEAD=197ea0a/3 commit/2753 文件）、Godot 存档 10.7 MB。口径：exe 超 100 MB 硬限进不了 git ⇒ 只能 Release；`.env.local` 不进任何 git 历史。恢复步骤写进私有仓库 README + `.team/HANDOFF.md` §五。
