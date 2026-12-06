import io, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(ROOT, 'scripts/ui/lobby.gd')
s = io.open(p, encoding='utf-8', newline='').read()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')
old = '''		return "闪电：劈最近敌人 %d 伤害，冷却 %.1fs；击杀回 50%% 法力（升级后连冷却一起回）" % [
			LightningSkill.DAMAGE, PlayerController.LIGHTNING_CD]'''
new = '''		return "闪电：劈最近敌人 %d 伤害，冷却 %.1fs；击杀回 50%% 法力（升级后连冷却一起回）" % [
			LightningSkill.DAMAGE, PlayerController.LIGHTNING_CD]
	if data.active_skill == "focus":
		# 【`D-236`】数值只在 `PlayerController.focus_values()` 出一份（⛔ 这里不另写一份）
		var melee: Dictionary = PlayerController.focus_values_for(false, true)
		return "聚精会神：持续 %.0fs；远程武器 ⇒ 精准 +%.0f%% / 移速 −%.0f%% / 射速 +%.0f%% / 换弹 +%.0f%%（受击 −%.0fs，CD %.0fs 从结束算）；近战武器 ⇒ 暴击 +%.0f%% / 移速 +%.0f%% / 近战伤害 +%.0f%%（CD %.0fs）" % [
			PlayerController.FOCUS_DURATION,
			20.0, 5.0, 10.0, 10.0, PlayerController.FOCUS_HURT_CUT, PlayerController.FOCUS_CD_BASE,
			float(melee.get("crit", 0.0)) * 100.0, 5.0,
			(float(melee.get("melee_dmg", 1.0)) - 1.0) * 100.0, PlayerController.FOCUS_CD_BASE]'''
assert s.count(old) == 1
s = s.replace(old, new)
if crlf: s = s.replace('\n', '\r\n')
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('lobby focus text ok')
