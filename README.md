# 烬月之誓 · Ashen Vow

一款用 Godot 4.5.1 制作的单人像素横版动作 Demo。面对连续出招的首领，你可以迎击格挡、绕背削韧，也可以把敌人引进场景机关，在破势后集中打出积累的伤害。

**当前阶段**　誓约挑战版本，阶段性归档。包含四名角色、九类武器、四场双阶段首领战和无限街机。首章探索仍在设计阶段。

## 角色与首领

**可玩角色**

![灰烬骑士、逐风游侠、星辉法师、蚀月圣女的像素贴图](docs/readme/characters.png)

**首领**

![蚀月圣女、熔狱魔君、星轨司钟、噬渊骨螭的像素贴图](docs/readme/bosses.png)

## 从第一场战斗开始

![熔铁王座场景原画](ashen_vow/art/bosses/foundry.png)

1. 用 Godot 4.5.1 标准版导入 [project.godot](ashen_vow/project.godot)，完成资源导入后按 F5。逻辑画布为 640 × 360，默认窗口为 1280 × 720。
2. 用 A / D 选灰烬骑士，按 Y 进入首领试炼，按 2 选择熔狱魔君。Enter 进入临时背包练习，J 进入正式挑战。
3. 在裂城拳命中前按 L 格挡。跳上升降台按 E 开闸，引魔君进入水幕剥甲。破势后第一击会引爆裂痕。

| 按键 | 战斗操作 |
| --- | --- |
| A / D · 空格 · S | 移动、跳跃、蹲下，S + 空格下穿平台 |
| J / K | 轻击、重击，混合输入可派生变招 |
| L 或 Shift | 骑士格挡，其他角色闪避，可取消出招 |
| U / I / O / P | 武器技、辅助技、职业技、觉醒 |
| E · B · 1～9 | 场景交互、行装、药剂与装备技 |
| Esc · R · Tab | 暂停、重试、返回选角 |

选角页按 **Enter** 进入庇护所，按 **T** 进入街机，按 **空格** 选择誓约。追魂、暗潮、残灯可自由叠加，每名角色有 28 枚印记。装备夺招棱镜后，按 **8** 回敬夺来的招式。

## 文档

- [玩法、连招与装备](ashen_vow/docs/guide.md) · [开发与导出](ashen_vow/docs/development.md)
- [战斗设计](ashen_vow/docs/combat-direction.md) · [武器设计决策](ashen_vow/docs/adr/0001-weapon-combat.md) · [项目术语](ashen_vow/CONTEXT.md)
- [像素动作](ashen_tools/美术资源索引.md) · [首领与机关](ashen_tools/首领试炼资源.md) · [战斗反馈](ashen_tools/战斗反馈资源.md) · [音效](ashen_tools/战斗音效说明.md)

## 素材与版本

公开版使用项目内骑士和游侠动作表现街机敌人，箭矢由代码绘制。原始 SA 素材包、历史构建、私人存档与制作过程录像未收录。墓穴美术来自 [Szadi art](ashen_vow/art/Catacombs-license.txt)。火焰使用 Raphael Hatencia（RagnaPixel Studio）的 [Particle FX 1.3 Free](ashen_vow/art/Particle-license.txt)，按 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 使用，进行了裁帧、缩放与调色。仓库没有统一授予代码及素材的再分发许可。
