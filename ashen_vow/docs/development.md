# 开发与交接

## 目录和运行

仓库根目录下的 `ashen_vow/` 是 Godot 工程，`ashen_tools/` 存放离线生成器。新机器先安装 Godot 4.5.1 和同版本导出模板，确保 godot 命令可用。以下命令在 PowerShell 从仓库根目录执行。

```powershell
New-Item -ItemType Directory -Force ashen_build,ashen_build/preview,ashen_build/logs
Set-Location ashen_vow
godot --headless --import
godot --headless --check-only --script res://game/game.gd
godot --headless --export-release "Windows Desktop" ../ashen_build/AshenVow.exe
```

## 修改入口

| 任务 | 主要文件 | 需要同步的内容 |
| --- | --- | --- |
| 输入与攻防 | game/game.gd、chain.gd、guard.gd、air_combat.gd | 判定在 contact.gd，动作时序在 cels.gd 和 pose.gd |
| 首领 | game/bosses/encounter.gd、clash.gd | 连招名与预告保持一致，场地由 arena.gd 处理 |
| 角色与物品 | game/gear.gd、backpack.gd、quick_items.gd | 保持旧装备索引，新增数据在 migrate 中补齐 |
| 誓约与成绩 | game/bosses/oaths.gd、trials.gd | 组合位对应追魂、暗潮、残灯，记录按职业和首领隔离 |
| 表现 | game/actors.gd、interface.gd、sound.gd | 角色、预警、HUD 分层，新增音效需注册 |

## 资源维护

运行已有工程无需 Node。重建场景时在仓库根目录使用 Node 22.15+ 执行 `node ashen_tools/arena_tiles.mjs` 与 `node ashen_tools/arena_cues.mjs`，之后重新导入。动作表与帧数据必须成对更新。历史制作手记中的原始工程、视频和实验目录仅保存在作者工作区。

## 存档与验证范围

装备使用 `user://relics_1.save`，显示设置使用 `combat_display.cfg`，挑战成绩使用 `hunt_oaths.cfg`。不同版本使用同一项目名，切换前备份存档。练习使用背包副本，正式挑战消耗实际药剂。

`tests/` 存放按系统拆分的 Godot 脚本及录制工具。战斗手感、难度、平台衔接及公开版街机敌人外观仍待人工试玩。开发文档中的远期方案不代表已完成内容。
