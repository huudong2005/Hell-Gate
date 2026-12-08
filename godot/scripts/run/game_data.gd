extends Node

## Standardized GD1 static game data for Hell Gate (Biome 1: Ngục Tối).
## Registered as Autoload singleton `GameData`; all lookup methods are static
## so both scenes and headless unit tests can access identical specs.

const PLAYER_MAX_HP: int = 100
const PLAYER_DODGE_IFRAMES: float = 0.22
const PLAYER_HURT_IFRAMES: float = 0.65
const PLAYER_HURT_KNOCKBACK_SPEED: float = 110.0
const PLAYER_HURT_KNOCKBACK_DURATION: float = 0.12
const PLAYER_HURTBOX_SIZE: Vector2 = Vector2(14.0, 34.0)

const TORCH_MAX_FUEL: float = 100.0
const TORCH_DRAIN_PER_SEC: float = 2.5
const TORCH_STRONG_MIN: float = 50.0
const TORCH_LOW_WARNING: float = 30.0

const BRAZIER_INTERACT_RADIUS: float = 40.0
const BRAZIER_AURA_RADIUS: float = 48.0
const BRAZIER_AURA_REFILL_PER_SEC: float = 25.0
const BRAZIER_FIRST_LIGHT_HEAL: int = 20

const WEAPON_COUNT: int = 4

const WEAPONS: Array[Dictionary] = [
	{
		"index": 0,
		"id": "warden_blade",
		"input_action": "weapon_1",
		"key_hint": "1",
		"name_vi": "Kiếm Gác Ngục",
		"name_en": "Warden’s Rusted Blade",
		"role": "Kiếm combo 3 nhát",
		"description_vi": "Thanh trường kiếm rỉ sét của kẻ gác ngục bị nguyền. Chém liên hoàn ba nhịp gọn ghẽ, dứt khoát ở nhát cuối.",
		"type": "melee",
		"combo_count": 3,
		"combo_window": 0.30,
		"damages": [14, 16, 26],
		"hitbox_size": Vector2(44.0, 32.0),
		"fx_ref": "res://fx/sword-slash.json",
		"steps": [
			{
				"damage": 14,
				"windup": 0.10,
				"active": 0.08,
				"recovery": 0.14,
				"hit_stop": 0.05,
				"shake_amp": 1.0,
				"shake_duration": 0.08,
				"push": 1.2,
				"lunge_speed": 45.0,
				"hitbox_size": Vector2(44.0, 32.0),
			},
			{
				"damage": 16,
				"windup": 0.10,
				"active": 0.08,
				"recovery": 0.16,
				"hit_stop": 0.06,
				"shake_amp": 1.0,
				"shake_duration": 0.10,
				"push": 1.4,
				"lunge_speed": 45.0,
				"hitbox_size": Vector2(44.0, 32.0),
			},
			{
				"damage": 26,
				"windup": 0.22,
				"active": 0.10,
				"recovery": 0.24,
				"hit_stop": 0.14,
				"shake_amp": 2.0,
				"shake_duration": 0.18,
				"push": 2.8,
				"lunge_speed": 65.0,
				"hitbox_size": Vector2(54.0, 36.0),
			},
		],
	},
	{
		"index": 1,
		"id": "blackbone_crossbow",
		"input_action": "weapon_2",
		"key_hint": "2",
		"name_vi": "Nỏ Xương Đen",
		"name_en": "Blackbone Crossbow",
		"role": "Vũ khí tầm xa",
		"description_vi": "Cây nỏ nhẹ đẽo từ xương và sắt nguội, phóng mũi tên xuyên màn tối để hạ mục tiêu từ xa.",
		"type": "ranged",
		"combo_count": 1,
		"damages": [22],
		"cooldown": 0.55,
		"projectile_speed": 380.0,
		"projectile_range": 360.0,
		"projectile_hitbox": Vector2(12.0, 6.0),
		"air_stall_duration": 0.08,
		"hitbox_size": Vector2(12.0, 6.0),
		"steps": [
			{
				"damage": 22,
				"windup": 0.16,
				"active": 0.04,
				"recovery": 0.20,
				"hit_stop": 0.04,
				"hit_stop_target_only": true,
				"shake_amp": 1.0,
				"shake_duration": 0.08,
				"push": 0.0,
				"hitbox_size": Vector2(12.0, 6.0),
			},
		],
	},
	{
		"index": 2,
		"id": "twin_shadowfangs",
		"input_action": "weapon_3",
		"key_hint": "3",
		"name_vi": "Song Đao Bóng Tối",
		"name_en": "Twin Shadowfangs",
		"role": "Dao găm đôi (nhanh, chí mạng)",
		"description_vi": "Cặp đoản đao mảnh nhẹ, ra đòn chớp nhoáng và dễ tung nhát chí mạng vào điểm yếu kẻ địch.",
		"type": "melee",
		"combo_count": 4,
		"combo_window": 0.25,
		"damages": [8, 8, 10, 18],
		"crit_multiplier": 1.75,
		"post_dodge_crit_window": 0.60,
		"hitbox_size": Vector2(30.0, 24.0),
		"steps": [
			{
				"damage": 8,
				"windup": 0.05,
				"active": 0.05,
				"recovery": 0.07,
				"hit_stop": 0.02,
				"shake_amp": 0.5,
				"shake_duration": 0.05,
				"push": 0.4,
				"hitbox_size": Vector2(30.0, 24.0),
			},
			{
				"damage": 8,
				"windup": 0.05,
				"active": 0.05,
				"recovery": 0.07,
				"hit_stop": 0.02,
				"shake_amp": 0.5,
				"shake_duration": 0.05,
				"push": 0.4,
				"hitbox_size": Vector2(30.0, 24.0),
			},
			{
				"damage": 10,
				"windup": 0.05,
				"active": 0.05,
				"recovery": 0.07,
				"hit_stop": 0.02,
				"shake_amp": 0.5,
				"shake_duration": 0.05,
				"push": 0.4,
				"hitbox_size": Vector2(30.0, 24.0),
			},
			{
				"damage": 18,
				"windup": 0.12,
				"active": 0.08,
				"recovery": 0.18,
				"hit_stop": 0.14,
				"shake_amp": 2.0,
				"shake_duration": 0.16,
				"push": 2.0,
				"auto_crit_on_combo_hit": true,
				"hitbox_size": Vector2(38.0, 28.0),
			},
		],
	},
	{
		"index": 3,
		"id": "executioner_cleaver",
		"input_action": "weapon_4",
		"key_hint": "4",
		"name_vi": "Rìu Phán Xử",
		"name_en": "Executioner’s Cleaver",
		"role": "Rìu chiến (nặng, hất văng)",
		"description_vi": "Lưỡi rìu đao phủ nặng trịch; vung chậm nhưng giáng xuống đủ lực hất văng kẻ địch lùi xa.",
		"type": "melee",
		"combo_count": 2,
		"combo_window": 0.35,
		"damages": [28, 44],
		"interrupts_windup": true,
		"poise_damage_multiplier": 2.0,
		"hitbox_size": Vector2(56.0, 40.0),
		"steps": [
			{
				"damage": 28,
				"windup": 0.26,
				"active": 0.10,
				"recovery": 0.22,
				"hit_stop": 0.14,
				"shake_amp": 2.5,
				"shake_duration": 0.20,
				"push": 3.0,
				"knockback_px": 32.0,
				"hitbox_size": Vector2(56.0, 40.0),
			},
			{
				"damage": 44,
				"windup": 0.36,
				"active": 0.12,
				"recovery": 0.34,
				"hit_stop": 0.14,
				"shake_amp": 3.0,
				"shake_duration": 0.28,
				"push": 3.6,
				"knockback_px": 44.0,
				"pop_up_vy": -70.0,
				"hitbox_size": Vector2(60.0, 44.0),
			},
		],
	},
]

const ENEMY_ORDER: Array[String] = [
	"shackled_husk",
	"nightblood_bat",
	"ashen_cultist",
	"faceless_warden",
]

const ENEMIES: Dictionary = {
	"shackled_husk": {
		"id": "shackled_husk",
		"name_vi": "Tù Nhân Xiềng Sắt",
		"name_en": "Shackled Husk",
		"role": "walker",
		"role_vi": "Quái đi bộ",
		"is_elite": false,
		"description_vi": "Xác tù mục rữa lê xiềng xích trong màn tối, lao vào cào xé bất cứ ai còn hơi ấm.",
		"max_hp": 45,
		"patrol_speed": 38.0,
		"chase_speed": 68.0,
		"chase_speed_dark": 82.0,
		"damage": 15,
		"damage_dark": 19,
		"detect_range": 150.0,
		"detect_range_dark": 195.0,
		"attack_range": 28.0,
		"windup": 0.42,
		"windup_lit": 0.50,
		"active": 0.15,
		"recovery": 0.45,
		"stagger": 0.22,
		"lunge_px": 16.0,
		"hitbox_size": Vector2(28.0, 28.0),
		"light_vuln_damage_mult": 1.25,
	},
	"nightblood_bat": {
		"id": "nightblood_bat",
		"name_vi": "Dơi Huyết Đêm",
		"name_en": "Nightblood Bat",
		"role": "flyer",
		"role_vi": "Quái bay",
		"is_elite": false,
		"description_vi": "Sinh vật mù lòa treo mình nơi vòm đá, lần theo tiếng bước chân mà bổ nhào từ bóng tối.",
		"max_hp": 28,
		"fly_speed": 75.0,
		"dive_speed": 210.0,
		"dive_speed_dark": 250.0,
		"damage": 12,
		"damage_dark": 15,
		"detect_range": 180.0,
		"detect_range_dark": 235.0,
		"attack_range": 120.0,
		"telegraph": 0.38,
		"telegraph_lit": 0.48,
		"dive_duration": 0.40,
		"recover": 0.60,
		"light_vuln_damage_mult": 1.25,
		"light_dive_speed_mult": 0.85,
	},
	"ashen_cultist": {
		"id": "ashen_cultist",
		"name_vi": "Phù Thủy Tro Tàn",
		"name_en": "Ashen Cultist",
		"role": "ranged",
		"role_vi": "Quái bắn xa",
		"is_elite": false,
		"description_vi": "Kẻ dị giáo ẩn mình sau áo choàng rách, phóng tàn hỏa nguyền rủa từ rìa bóng đêm.",
		"max_hp": 38,
		"move_speed": 42.0,
		"projectile_speed": 155.0,
		"projectile_range": 280.0,
		"projectile_hitbox": Vector2(10.0, 10.0),
		"damage": 18,
		"damage_dark": 22,
		"detect_range": 240.0,
		"detect_range_dark": 300.0,
		"attack_range": 220.0,
		"retreat_trigger_range": 56.0,
		"retreat_distance": 48.0,
		"retreat_duration": 0.25,
		"retreat_cooldown": 2.5,
		"cast_windup": 0.65,
		"cast_windup_lit": 0.78,
		"shoot_active": 0.10,
		"shoot_cooldown": 1.10,
		"light_vuln_damage_mult": 1.25,
		"light_projectile_speed_mult": 0.85,
	},
	"faceless_warden": {
		"id": "faceless_warden",
		"name_vi": "Cai Ngục Vô Diện",
		"name_en": "Faceless Warden",
		"role": "elite",
		"role_vi": "Elite",
		"is_elite": true,
		"description_vi": "Bóng ma kẻ gác ngục cũ vác đại phủ đẫm máu, trở nên cuồng bạo khi ngọn đuốc của ngươi lụi tàn.",
		"max_hp": 260,
		"move_speed": 52.0,
		"frenzy_speed": 76.0,
		"frenzy_hp_threshold": 0.40,
		"frenzy_windup_mult": 0.80,
		"frenzy_attack_cooldown": 0.40,
		"arena_x_min": 1904.0,
		"damage": 24,
		"damage_dark": 30,
		"detect_range": 464.0,
		"attack_range": 52.0,
		"cleave_damage": 24,
		"cleave_damage_dark": 30,
		"cleave_range": 58.0,
		"cleave_hitbox": Vector2(52.0, 36.0),
		"cleave_windup": 0.55,
		"cleave_windup_frenzy": 0.44,
		"cleave_active": 0.15,
		"cleave_recovery": 0.55,
		"charge_damage": 20,
		"charge_damage_dark": 25,
		"charge_min_range": 90.0,
		"charge_max_range": 160.0,
		"charge_cooldown": 3.5,
		"charge_windup": 0.50,
		"charge_windup_frenzy": 0.40,
		"charge_speed": 220.0,
		"charge_active": 0.45,
		"charge_recovery": 0.50,
		"charge_wall_stun": 0.70,
		"shockwave_damage": 18,
		"shockwave_speed": 160.0,
		"shockwave_range": 180.0,
		"shockwave_hitbox": Vector2(14.0, 14.0),
		"poise_threshold": 2,
		"poise_stun_duration": 0.30,
		"light_vuln_damage_mult": 1.20,
	},
}

const COPY: Dictionary = {
	"game_title": "HELL GATE",
	"title_tagline": "Giữ ngọn lửa. Phá lời nguyền. Thoát khỏi cổng địa ngục.",
	"title_cta": "BƯỚC VÀO NGỤC",
	"biome1_title": "NGỤC TỐI",
	"biome1_subtitle": "THE FORSAKEN GAOL",
	"biome1_intro": "Không còn kẻ nào sống sót dưới đáy ngục này—ngoại trừ lời nguyền trong máu ngươi. Giữ ngọn đuốc cháy nếu muốn bước tới cánh cổng.",
	"biome1_intro_short": "Giữ lửa trên tay, kẻ gác ngục cuối cùng—bóng tối dưới đáy ngục chỉ chực nuốt chửng ngươi.",
	"death_title": "ÁNH LỬA ĐÃ TẮT",
	"death_subtitle": "FALLEN IN THE DARK",
	"death_body": "Bóng tối nuốt lấy thân xác bị nguyền, nhưng lời nguyền lại kéo ngươi về điểm khởi đầu.",
	"death_cta": "THỨC TỈNH LẠI",
	"victory_title": "VƯỢT QUA NGỤC TỐI",
	"victory_subtitle": "GATE UNSEALED",
	"victory_body": "Ngươi thoát khỏi tầng ngục đầu tiên với ngọn đuốc còn cháy—nhưng phía sau cánh cổng vẫn là vực sâu chờ đợi.",
	"victory_cta": "CHƠI LẠI",
	"torch_low": "Ánh đuốc đang lụi tàn...",
	"torch_out": "Đuốc đã tắt — bóng tối trỗi dậy!",
	"torch_refilled": "Ngọn lửa bùng sáng trở lại.",
	"brazier_prompt": "[E] Châm lại đuốc",
	"exit_prompt": "[E] Bước qua Cổng Thoát Ngục",
	"exit_locked": "Cánh cổng vẫn bị phong ấn — hãy hạ Cai Ngục Vô Diện.",
	"elite_defeated_title": "CAI NGỤC VÔ DIỆN ĐÃ NGÃ XUỐNG",
	"elite_defeated_body": "Phong ấn Cổng Thoát Ngục đã được giải trừ.",
}


static func get_weapon_count() -> int:
	return WEAPONS.size()


static func get_weapon(index: int) -> Dictionary:
	if index < 0 or index >= WEAPONS.size():
		return {}
	return WEAPONS[index].duplicate(true)


static func get_weapon_by_id(weapon_id: String) -> Dictionary:
	for w in WEAPONS:
		if str(w.get("id", "")) == weapon_id:
			return w.duplicate(true)
	return {}


static func get_all_weapons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w in WEAPONS:
		out.append(w.duplicate(true))
	return out


static func get_enemy(enemy_id: String) -> Dictionary:
	if not ENEMIES.has(enemy_id):
		return {}
	return (ENEMIES[enemy_id] as Dictionary).duplicate(true)


static func get_all_enemies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enemy_id in ENEMY_ORDER:
		if ENEMIES.has(enemy_id):
			out.append((ENEMIES[enemy_id] as Dictionary).duplicate(true))
	return out


static func get_copy(key: String, fallback: String = "") -> String:
	return str(COPY.get(key, fallback))
