class_name StoryData
extends RefCounted

## ============================================================================
## 【task-38 / `Design/25`】叙事文本数据（**只读数据表**）
## ============================================================================
##
## 【为什么单独立一个数据文件】`Design/25 §3` 明文：**文案与 UI / 版式 / 打字机参数解耦** ——
## 用户那句正式文案定稿后，**只改本文件**，⛔ 一行 UI 代码都不用动。
##
## ⚠ **本轮一律是占位句 + `TODO(文案)`**（`Design/25 §3` / `§8 ⬜`：正式文案仍待用户）。
## ⚠ **长度预算**：每角色 **≤ 60 个汉字**（聊天框最多 3 行 × 约 20 字）—— 超了会被截断。

## 占位标记：文案未定稿时必须出现在句子里（测试也钉住它 ⇒ 定稿后这条断言会提醒你一起改）。
const TODO_MARK: String = "TODO(文案)"

## 登场幕的正文。`character_id` = `CharacterData.id`（`ranger` / `samurai`）。
static func opening_line(character_id: String) -> String:
	match character_id:
		"ranger":
			return "（占位）弓已上弦，先看看周遭。%s" % TODO_MARK
		"samurai":
			return "（占位）刀已出鞘，走吧。%s" % TODO_MARK
		_:
			return "（占位）出发。%s" % TODO_MARK

## 这一句是不是**还没定稿**（含 `TODO(文案)`）。
## 【用途】测试用它把"本轮是占位句"这件事钉住；文案定稿后连这条断言一起改。
static func is_placeholder(line: String) -> bool:
	return line.contains(TODO_MARK)
