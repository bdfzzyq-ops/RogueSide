class_name ObstacleVisual
extends Node2D

## ============================================================================
## 单个障碍物（墙 / 掩体）的**可视**节点 —— task-38 / BUG-2-A
## ============================================================================
##
## 【为什么要拆成"每矩形一个节点"】用户实测：「**影子会被错误地投到本应遮挡住角色的障碍物上**」。
## 根因：`main.tscn` 里 `World`（含 `Floor`）在 `Entities` **之前**，而同 `z_index` 下
## **后画的在上** ⇒ 障碍物**永远不可能**盖住角色。
## 修法：把"顶面 + 南向立面"从 `ArenaFloor._draw()` 搬到这里，让每个矩形成为
## **`Entities` 的直接子节点** —— `Entities` 开了 `y_sort_enabled`，于是障碍物与角色
## **在同一个 y-sort 空间里按 y 排序**，谁在南谁画在上。
##
## 【排序键 = 矩形南沿 `r.end.y`】（写死，别随手改）
## `Node2D` 参与父级 y-sort 的键就是它自己的 `global_position.y` ⇒ 本节点的 `position.y`
## 必须**恰好等于矩形南沿**（构造时由 `game.gd::_add_obstacle_visual()` 设定）。
## 【为什么不用 `r.end.y + side_height()`】玩家的碰撞半径 17px ⇒ 角色中心最北只能到
## `r.end.y + 17`（贴墙站），而立面只有 8px 高 ⇒ 两种取法在**可达范围**内给出**同一个顺序**
## （都不会在墙边闪烁）；取南沿更直观（"南沿以南 ⇒ 我在它前面"）。
##
## ⚠ **硬约束（`D-21`/`D-22`）**：本节点**只画**，**不得**带任何 `CollisionShape2D`/`Area2D`，
## 也不得改 `ArenaFloor` 的 `_wall_rects` / `_pillar_rects`（判定/碰撞一位不动）。
## ⚠ 绘制实现**只有一处**：调 `floor_ref.draw_obstacle_layers()`（同一套纹理/口径），
## 避免"两套 2.5D 画法"漂移。

## 该障碍物的**逻辑矩形**（世界坐标；= 碰撞矩形，本节点不改它）
var rect: Rect2 = Rect2()
## 纹理/口径的来源（`ArenaFloor`）。为 `null` 时退化成纯色块，不会画成空白。
var floor_ref: ArenaFloor = null
## `true` = 掩体（箱子），`false` = 外围墙
var is_pillar: bool = false

func _draw() -> void:
	if floor_ref != null:
		floor_ref.draw_obstacle_layers(self, rect, is_pillar)
	else:
		draw_rect(Rect2(rect.position - global_position, rect.size), Color.BLACK, true)
