import io
import os

ROOT = r'D:\Project\Game'


def rd(rel):
    p = os.path.join(ROOT, rel)
    s = io.open(p, encoding='utf-8', newline='').read()
    c = '\r\n' in s
    s = s.replace('\r\n', '\n')
    return p, s, c


def wr(p, s, c):
    if c:
        s = s.replace('\n', '\r\n')
    io.open(p, 'w', encoding='utf-8', newline='').write(s)


def sub(s, old, new):
    assert s.count(old) == 1, (s.count(old), old[:70])
    return s.replace(old, new, 1)


def main():
    p, s, c = rd('scripts/ui/inventory_screen.gd')

    # 1) 字段
    s = sub(s, 'var nearby_provider: Callable = Callable()',
            '''var nearby_provider: Callable = Callable()
## 【`D-270`】本局资源快照回调（`GameController.run_stats_snapshot()`），每帧问一次。
## ⚠ 背包打开时自动拾取仍在跑 ⇒ ⛔ 不要开界面时取一次就存住（会显示旧数）。
var stats_provider: Callable = Callable()''')

    # 2) 标签字段
    s = sub(s, 'var _msg_label: Label = null',
            '''var _msg_label: Label = null
## 【`D-270`】右上角两行：金币/材料 与 局内等级经验/局外等级
var _res_label: Label = null
var _lv_label: Label = null''')

    # 3) _build 里创建（放在标题带右侧，避开居中的「装备 / 背包」）
    s = sub(s, '	_build_tabs()',
            '''	# 【`D-270`】右上角资源 / 等级：标题带右侧（标题居中约占 x 260..380 ⇒ 从 384 起安全），
	# 两行纵向 y=8 / y=22，都在 y 8..38 的标题带内，不压下面的页签（y=40 起、x 16..176）。
	_res_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.HIT_GOLD)
	UiKit.place_rect(_res_label, Rect2(384.0, 8.0, 240.0, 14.0))
	_res_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_rect(_res_label, Rect2(384.0, 8.0, 240.0, 14.0))
	_lv_label = UiKit.label("", UiKit.SIZE_SMALL, Palette.PLAYER_MID)
	UiKit.place_rect(_lv_label, Rect2(384.0, 22.0, 240.0, 14.0))
	_lv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_rect(_lv_label, Rect2(384.0, 22.0, 240.0, 14.0))

	_build_tabs()''')

    # 4) _process 里轮询（找现有的 _process）
    anchor = 'func _process(delta: float) -> void:'
    s = sub(s, anchor, '''## 【`D-270`】每帧刷新右上角资源 / 等级（自动拾取可能在背包开着时继续加钱）
func _refresh_run_stats() -> void:
	if _res_label == null or _lv_label == null:
		return
	if not stats_provider.is_valid():
		return
	var st: Dictionary = stats_provider.call()
	_res_label.text = "金币 %d    材料 %d" % [int(st.get("gold", 0)), int(st.get("materials", 0))]
	_lv_label.text = "局内 Lv.%d  %d/%d    局外 Lv.%d" % [
		int(st.get("level", 1)), int(st.get("exp", 0)),
		int(st.get("exp_need", 1)), int(st.get("meta_level", 1))]

''' + anchor)

    wr(p, s, c)
    print('inventory patched crlf=%s' % c)


main()
