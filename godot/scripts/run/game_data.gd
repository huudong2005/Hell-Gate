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
const TORCH_DRAIN_PER_SEC: float = 1.8
const TORCH_STRONG_MIN: float = 50.0
const TORCH_LOW_WARNING: float = 30.0

const BRAZIER_INTERACT_RADIUS: float = 40.0
const BRAZIER_AURA_RADIUS: float = 48.0
const BRAZIER_AURA_REFILL_PER_SEC: float = 25.0
const BRAZIER_FIRST_LIGHT_HEAL: int = 20

const WEAPON_COUNT: int = 1
const MAX_BIOME: int = 3
const BIOME_TRANSITION_HEAL_RATIO: float = 0.40
const MAX_ACTIVE_MUTATIONS: int = 0

## GĐ5 Blasphemous-inspired combat & progression constants
const MAX_FERVOUR: float = 100.0
const FERVOUR_ON_HIT: float = 8.0
const FERVOUR_MAX_PER_SWING: float = 16.0
const FERVOUR_ON_EXECUTION: float = 25.0
const BLOOD_PROJ_FERVOUR_COST: float = 20.0

const SKILL_T1_COST: int = 40
const SKILL_T2_COST: int = 80
const SKILL_META_POOL_COST: int = 30

const MAX_ROSARY_BEADS: int = 4
const MAX_SWORD_HEARTS: int = 1

const BASE_MAX_FLASKS: int = 2
const HARD_MAX_FLASKS: int = 4
const FLASK_HEAL_HP: int = 30

const BILE_FLASK: Dictionary = {
	"id": "bile_flask",
	"name_vi": "Bình Huyết Lộ",
	"name_en": "Crimson Bile Flask",
	"hud_label": "HUYẾT LỘ",
	"description_vi": "Uống một ngụm huyết lộ để hồi ngay 30 HP. Tự động nạp đầy khi dừng chân tại Đài Lửa.",
	"base_max_flasks": BASE_MAX_FLASKS,
	"hard_max_flasks": HARD_MAX_FLASKS,
	"heal_hp": FLASK_HEAL_HP,
	"drink_duration": 0.35,
	"heal_commit_time": 0.20,
	"drink_move_speed": 30.0,
}

const WEAPONS: Array[Dictionary] = [
	{
		"index": 0,
		"id": "warden_blade",
		"input_action": "",
		"key_hint": "",
		"name_vi": "Kiếm Gác Ngục",
		"name_en": "Warden’s Rusted Blade",
		"role": "Kiếm combo 6 nhát",
		"description_vi": "Thanh trường kiếm rỉ sét của kẻ gác ngục bị nguyền. Chém liên hoàn sáu nhịp từ nhanh tới cú kết liễu toàn lực.",
		"type": "melee",
		"combo_count": 6,
		"combo_window": 0.32,
		"damages": [14, 15, 17, 19, 22, 28],
		"hitbox_size": Vector2(44.0, 30.0),
		"fx_ref": "res://fx/sword-slash.json",
		"steps": [
			{
				"anim": "combo1",
				"damage": 14,
				"windup": 0.10,
				"active": 0.08,
				"recovery": 0.14,
				"hit_stop": 0.04,
				"shake_amp": 0.8,
				"shake_duration": 0.07,
				"push": 1.0,
				"knockback_px": 10.0,
				"lunge_speed": 45.0,
				"combo_window": 0.32,
				"hitbox_size": Vector2(44.0, 30.0),
			},
			{
				"anim": "combo2",
				"damage": 15,
				"windup": 0.09,
				"active": 0.07,
				"recovery": 0.14,
				"hit_stop": 0.05,
				"shake_amp": 1.0,
				"shake_duration": 0.08,
				"push": 1.2,
				"knockback_px": 12.0,
				"lunge_speed": 50.0,
				"combo_window": 0.32,
				"hitbox_size": Vector2(46.0, 34.0),
			},
			{
				"anim": "combo3",
				"damage": 17,
				"windup": 0.08,
				"active": 0.08,
				"recovery": 0.15,
				"hit_stop": 0.05,
				"shake_amp": 1.2,
				"shake_duration": 0.09,
				"push": 1.4,
				"knockback_px": 14.0,
				"lunge_speed": 95.0,
				"combo_window": 0.32,
				"hitbox_size": Vector2(54.0, 22.0),
			},
			{
				"anim": "combo4",
				"damage": 19,
				"windup": 0.11,
				"active": 0.08,
				"recovery": 0.16,
				"hit_stop": 0.06,
				"shake_amp": 1.5,
				"shake_duration": 0.11,
				"push": 1.6,
				"knockback_px": 16.0,
				"lunge_speed": 45.0,
				"combo_window": 0.32,
				"hitbox_size": Vector2(44.0, 42.0),
			},
			{
				"anim": "combo5",
				"damage": 22,
				"windup": 0.14,
				"active": 0.09,
				"recovery": 0.18,
				"hit_stop": 0.08,
				"shake_amp": 2.0,
				"shake_duration": 0.14,
				"push": 2.2,
				"knockback_px": 22.0,
				"lunge_speed": 60.0,
				"combo_window": 0.32,
				"hitbox_size": Vector2(52.0, 36.0),
			},
			{
				"anim": "combo6",
				"damage": 28,
				"windup": 0.22,
				"active": 0.10,
				"recovery": 0.26,
				"hit_stop": 0.14,
				"shake_amp": 3.0,
				"shake_duration": 0.22,
				"push": 3.4,
				"knockback_px": 34.0,
				"lunge_speed": 85.0,
				"combo_window": 0.0,
				"interrupts_windup": true,
				"poise_damage": 1,
				"hitbox_size": Vector2(62.0, 40.0),
			},
		],
	},
]

const SWORD_SKILL_BRANCH_ORDER: Array[String] = [
	"charged_slash",
	"plunge_attack",
	"dash_strike",
	"blood_projectile",
]

const SWORD_SKILLS: Dictionary = {
	"charged_slash": {
		"id": "charged_slash",
		"group_label_vi": "TỤ KHÍ",
		"name_vi": "Trọng Trảm Tụ Hồn",
		"name_en": "Charged Slash",
		"meta_unlock_cost": SKILL_META_POOL_COST,
		"tiers": {
			1: {
				"id": "charged_slash_t1",
				"branch_id": "charged_slash",
				"tier": 1,
				"cost": SKILL_T1_COST,
				"name_vi": "Trọng Trảm Tụ Khí",
				"name_en": "Charged Slash I",
				"description_vi": "Giữ tấn công để tụ lực, tung nhát chém nặng ×1.5 sát thương.",
				"charge_time": 0.55,
				"damage_mult": 1.5,
				"base_damage": 24,
				"damage": 36,
				"windup": 0.14,
				"active": 0.10,
				"recovery": 0.24,
				"hitbox_size": Vector2(60.0, 38.0),
				"hit_stop": 0.14,
				"shake_amp": 2.8,
				"poise_damage": 2,
			},
			2: {
				"id": "charged_slash_t2",
				"branch_id": "charged_slash",
				"tier": 2,
				"cost": SKILL_T2_COST,
				"name_vi": "Quang Kiếm Phá Ám",
				"name_en": "Charged Slash II",
				"description_vi": "Tụ lực nhanh hơn; khi đầy khí phóng tia sáng từ lưỡi kiếm.",
				"charge_time": 0.35,
				"damage_mult": 1.5,
				"base_damage": 24,
				"damage": 36,
				"windup": 0.14,
				"active": 0.10,
				"recovery": 0.24,
				"hitbox_size": Vector2(60.0, 38.0),
				"hit_stop": 0.14,
				"shake_amp": 2.8,
				"poise_damage": 2,
				"fires_beam": true,
				"beam_damage": 20,
				"beam_hitbox": Vector2(24.0, 14.0),
				"beam_speed": 340.0,
				"beam_range": 220.0,
				"beam_blind_duration": 2.0,
			},
		},
	},
	"plunge_attack": {
		"id": "plunge_attack",
		"group_label_vi": "THIÊN GIÁNG",
		"name_vi": "Kiếm Giáng Vực Sâu",
		"name_en": "Plunge Attack",
		"meta_unlock_cost": SKILL_META_POOL_COST,
		"tiers": {
			1: {
				"id": "plunge_attack_t1",
				"branch_id": "plunge_attack",
				"tier": 1,
				"cost": SKILL_T1_COST,
				"name_vi": "Kiếm Giáng Vực Sâu",
				"name_en": "Plunge Strike I",
				"description_vi": "Đâm thẳng xuống khi đang rơi; rơi càng cao, sát thương càng lớn.",
				"dive_speed": 480.0,
				"min_damage": 18,
				"max_damage": 42,
				"min_fall_px": 32.0,
				"damage_per_px": 0.25,
				"hitbox_size": Vector2(30.0, 38.0),
				"recovery": 0.22,
				"hit_stop": 0.10,
				"poise_damage": 1,
			},
			2: {
				"id": "plunge_attack_t2",
				"branch_id": "plunge_attack",
				"tier": 2,
				"cost": SKILL_T2_COST,
				"name_vi": "Chấn Địa Tàn Tro",
				"name_en": "Plunge Strike II",
				"description_vi": "Chạm đất phát nổ xung kích, hất văng mọi kẻ địch xung quanh.",
				"dive_speed": 480.0,
				"min_damage": 18,
				"max_damage": 42,
				"min_fall_px": 32.0,
				"damage_per_px": 0.25,
				"hitbox_size": Vector2(30.0, 38.0),
				"recovery": 0.22,
				"hit_stop": 0.10,
				"shockwave_radius": 56.0,
				"shockwave_height": 24.0,
				"shockwave_damage": 18,
				"knockback_px": 38.0,
				"interrupts_windup": true,
				"poise_damage": 2,
			},
		},
	},
	"dash_strike": {
		"id": "dash_strike",
		"group_label_vi": "ẢNH BỘ",
		"name_vi": "Lao Kiếm Xuyên Sương",
		"name_en": "Dash Strike",
		"meta_unlock_cost": SKILL_META_POOL_COST,
		"tiers": {
			1: {
				"id": "dash_strike_t1",
				"branch_id": "dash_strike",
				"tier": 1,
				"cost": SKILL_T1_COST,
				"name_vi": "Lao Kiếm Xuyên Sương",
				"name_en": "Dash Thrust I",
				"description_vi": "Tấn công trong lúc trượt né để đâm lướt xa về phía trước.",
				"lunge_speed": 260.0,
				"lunge_duration": 0.14,
				"damage": 24,
				"hitbox_size": Vector2(58.0, 26.0),
				"windup": 0.06,
				"active": 0.12,
				"recovery": 0.20,
				"hit_stop": 0.07,
				"iframes": 0.08,
			},
			2: {
				"id": "dash_strike_t2",
				"branch_id": "dash_strike",
				"tier": 2,
				"cost": SKILL_T2_COST,
				"name_vi": "Song Ba Trảm Ảnh",
				"name_en": "Dash Thrust II",
				"description_vi": "Đòn lao né tung ra luồng sóng kiếm quét cả tầng trên và dưới.",
				"lunge_speed": 260.0,
				"lunge_duration": 0.14,
				"damage": 34,
				"wave_bonus_damage": 10,
				"hitbox_size": Vector2(66.0, 52.0),
				"windup": 0.06,
				"active": 0.12,
				"recovery": 0.20,
				"hit_stop": 0.07,
				"iframes": 0.08,
				"dual_wave": true,
			},
		},
	},
	"blood_projectile": {
		"id": "blood_projectile",
		"group_label_vi": "HUYẾT ẤN",
		"name_vi": "Huyết Tiễn Đoạt Mệnh",
		"name_en": "Blood Projectile",
		"meta_unlock_cost": SKILL_META_POOL_COST,
		"tiers": {
			1: {
				"id": "blood_proj_t1",
				"branch_id": "blood_projectile",
				"tier": 1,
				"cost": SKILL_T1_COST,
				"name_vi": "Huyết Tiễn Nguyền",
				"name_en": "Blood Rite I",
				"description_vi": "Tiêu hao 20 Nhiệt Huyết để phóng luồng đạn máu từ lưỡi kiếm.",
				"fervour_cost": BLOOD_PROJ_FERVOUR_COST,
				"damage": 22,
				"hitbox_size": Vector2(16.0, 10.0),
				"speed": 320.0,
				"range": 240.0,
				"windup": 0.12,
				"active": 0.06,
				"recovery": 0.16,
				"cooldown": 0.45,
				"boomerang": false,
			},
			2: {
				"id": "blood_proj_t2",
				"branch_id": "blood_projectile",
				"tier": 2,
				"cost": SKILL_T2_COST,
				"name_vi": "Huyết Luân Hồi Quy",
				"name_en": "Blood Rite II",
				"description_vi": "Đạn máu bay hết tầm sẽ quay ngược trở về như luân hồi.",
				"fervour_cost": BLOOD_PROJ_FERVOUR_COST,
				"damage": 22,
				"hitbox_size": Vector2(16.0, 10.0),
				"speed": 320.0,
				"range": 240.0,
				"windup": 0.12,
				"active": 0.06,
				"recovery": 0.16,
				"cooldown": 0.45,
				"boomerang": true,
				"return_speed": 360.0,
				"return_damage": 16,
				"max_pierce": 2,
			},
		},
	},
}

const PRAYER_ORDER: Array[String] = [
	"prayer_light_pillar",
	"prayer_twin_lightning",
	"prayer_aegis",
]

const PRAYERS: Dictionary = {
	"prayer_light_pillar": {
		"id": "prayer_light_pillar",
		"name_vi": "Thánh Trụ Quang Minh",
		"name_en": "Pillar of Light",
		"description_vi": "Triệu hồi cột sáng thiêng giáng xuống thiêu đốt kẻ thù.",
		"cost": 120,
		"fervour_cost": 50.0,
		"cooldown": 1.5,
		"windup": 0.25,
		"active": 0.45,
		"recovery": 0.20,
		"pillar_count": 3,
		"pillar_offset_x": 44.0,
		"pillar_size": Vector2(28.0, 140.0),
		"damage": 55,
		"poise_damage": 2,
		"blind_duration": 2.5,
	},
	"prayer_twin_lightning": {
		"id": "prayer_twin_lightning",
		"name_vi": "Song Lôi Phán Quyết",
		"name_en": "Twin Lightning",
		"description_vi": "Gọi hai luồng sét xé màn đêm đánh dạt về cả hai phía.",
		"cost": 150,
		"fervour_cost": 60.0,
		"cooldown": 1.5,
		"windup": 0.22,
		"active": 0.25,
		"recovery": 0.22,
		"range": 180.0,
		"height": 36.0,
		"damage": 65,
		"poise_damage": 1,
		"stun_duration": 0.35,
	},
	"prayer_aegis": {
		"id": "prayer_aegis",
		"name_vi": "Thánh Giáp Hộ Thân",
		"name_en": "Aegis of Dawn",
		"description_vi": "Khấn nguyện ánh sáng che chở, bất tử trước mọi đòn đánh trong 3s.",
		"cost": 180,
		"fervour_cost": 80.0,
		"cooldown": 4.0,
		"windup": 0.15,
		"active": 3.0,
		"recovery": 0.10,
		"duration": 3.0,
		"invulnerable": true,
	},
}

const ROSARY_BEAD_ORDER: Array[String] = [
	"bead_damage_up",
	"bead_max_hp",
	"bead_fervour_gain",
	"bead_cells_bonus",
	"bead_fire_resist",
	"bead_dark_resist",
	"bead_move_speed",
	"bead_exec_heal",
]

const ROSARY_BEADS: Dictionary = {
	"bead_damage_up": {
		"id": "bead_damage_up",
		"name_vi": "Hạt Huyết Sắt",
		"name_en": "Bead of Iron Blood",
		"description_vi": "Khắc lời thề chiến trận, tăng +10% sát thương kiếm.",
		"damage_bonus_pct": 0.10,
	},
	"bead_max_hp": {
		"id": "bead_max_hp",
		"name_vi": "Hạt Sinh Mệnh Cổ",
		"name_en": "Bead of Old Vitality",
		"description_vi": "Gìn giữ tàn hồn trong xác thịt, tăng +20 máu tối đa.",
		"max_hp_bonus": 20,
	},
	"bead_fervour_gain": {
		"id": "bead_fervour_gain",
		"name_vi": "Hạt Tụng Nhiệt Huyết",
		"name_en": "Bead of Fervour",
		"description_vi": "Khuếch đại Nhiệt Huyết tích tụ từ đòn đánh thêm +25%.",
		"fervour_gain_bonus_pct": 0.25,
	},
	"bead_cells_bonus": {
		"id": "bead_cells_bonus",
		"name_vi": "Hạt Lệ Tro Tàn",
		"name_en": "Bead of Ashen Tears",
		"description_vi": "Hút thêm tinh chất từ xác gục ngã, tăng +20% Cells rơi.",
		"cells_bonus_pct": 0.20,
	},
	"bead_fire_resist": {
		"id": "bead_fire_resist",
		"name_vi": "Hạt Tro Nguội",
		"name_en": "Bead of Cold Ash",
		"description_vi": "Phủ tro lạnh lên giáp sắt, tăng 25% kháng sát thương lửa.",
		"fire_resist_pct": 0.25,
	},
	"bead_dark_resist": {
		"id": "bead_dark_resist",
		"name_vi": "Hạt Quang Minh",
		"name_en": "Bead of Pale Light",
		"description_vi": "Đẩy lùi tà khí ngục sâu, tăng 25% kháng sát thương bóng tối.",
		"dark_resist_pct": 0.25,
	},
	"bead_move_speed": {
		"id": "bead_move_speed",
		"name_vi": "Hạt Phong Hành",
		"name_en": "Bead of Swift Vigil",
		"description_vi": "Làm nhẹ bước chân gác ngục, tăng +10% tốc độ di chuyển.",
		"move_speed_bonus_pct": 0.10,
	},
	"bead_exec_heal": {
		"id": "bead_exec_heal",
		"name_vi": "Hạt Huyết Lễ Kết Liễu",
		"name_en": "Bead of Execution",
		"description_vi": "Thâu tóm sinh khí khi KẾT LIỄU kẻ địch, hồi ngay +5 HP.",
		"exec_heal_hp": 5,
	},
}

const SWORD_HEART_ORDER: Array[String] = [
	"heart_hellfire",
	"heart_blood",
	"heart_stone",
]

const SWORD_HEARTS: Dictionary = {
	"heart_hellfire": {
		"id": "heart_hellfire",
		"name_vi": "Tim Lửa Ngục",
		"name_en": "Heart of Hellfire",
		"description_vi": "Ngọn lửa hung tàn rèn vào lưỡi kiếm: +25% sát thương, -20% máu tối đa.",
		"cost": 100,
		"damage_bonus_pct": 0.25,
		"max_hp_mult": 0.80,
	},
	"heart_blood": {
		"id": "heart_blood",
		"name_vi": "Tim Huyết Tế",
		"name_en": "Heart of Blood Rite",
		"description_vi": "Lưỡi kiếm khát máu hiến dâng linh lực: +50% Nhiệt Huyết, -10% sát thương.",
		"cost": 100,
		"fervour_gain_bonus_pct": 0.50,
		"damage_bonus_pct": -0.10,
	},
	"heart_stone": {
		"id": "heart_stone",
		"name_vi": "Tim Đá Hắc Diện",
		"name_en": "Heart of Obsidian",
		"description_vi": "Thân kiếm nặng tựa bia mộ cổ: +20% phòng thủ, -10% tốc độ di chuyển.",
		"cost": 100,
		"damage_taken_mult": 0.80,
		"move_speed_bonus_pct": -0.10,
	},
}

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
	"biome1_intro": "Không còn ai sống sót dưới đáy ngục, ngoại trừ lời nguyền đang chảy trong huyết quản. Giữ ngọn đuốc sáng để tìm lối thoát.",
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
	# GĐ2 Copy (docs/GAME-DESIGN.md §11-§16 & docs/COPY-GD2.md)
	"elite_biome2_defeated_title": "THẨM PHÁN TRO TÀN ĐÃ NGÃ XUỐNG",
	"elite_biome2_defeated_body": "Phong ấn Cổng Thoát Ngục đã được giải trừ.",
	"elite_biome2_exit_locked": "Cánh cổng vẫn bị phong ấn — hãy hạ Thẩm Phán Tro Tàn.",
	"biome2_title": "HẦM MỘ TRO TÀN",
	"biome2_subtitle": "THE ASHEN CATACOMBS",
	"biome2_intro": "Hơi nóng âm ỉ bốc lên từ tầng hầm mộ cổ, nơi tro tàn kẻ bị nguyền chưa bao giờ nguội. Giữ vững ánh đuốc giữa bóng tối tầng sâu.",
	"boss_malakor_title": "ĐẠI CAI NGỤC MALAKOR",
	"boss_malakor_subtitle": "MALAKOR, THE UNDYING GAOLER",
	"boss_malakor_defeated_title": "ĐẠI CAI NGỤC MALAKOR ĐÃ GỤC NGÃ",
	"boss_malakor_defeated_body": "Lối xuống Hầm Mộ Tro Tàn đã rộng mở.",
	"biome2_victory_title": "VƯỢT QUA CỔNG ĐỊA NGỤC",
	"biome2_victory_subtitle": "HELL GATE CONQUERED",
	"biome2_victory_body": "Ngươi bước ra khỏi tầng tro tàn với ngọn đuốc vẫn cháy—lời nguyền đã bị bẻ gãy qua cả hai tầng ngục.",
	"biome2_exit_prompt": "[E] Bước xuống Hầm Mộ Tro Tàn",
	"shop_title": "NGƯỜI BUÔN TRO TÀN",
	"shop_subtitle": "ASHEN MERCHANT",
	"shop_greeting_gd5": "Tinh chất đổi lấy kinh nguyện, tim kiếm và huyết lộ.",
	"shop_insufficient_cells": "Không đủ Cells.",
	"shop_purchased": "Giao dịch hoàn tất.",
	"pause_title": "TẠM DỪNG",
	"settings_title": "CÀI ĐẶT",
	"rune_door_locked": "Cổ tự phong ấn lối đi — cần Ấn Ký Lửa Ngục để mở.",
	"secret_room_title": "PHÁT HIỆN PHÒNG BÍ MẬT",
	# GĐ5 Copy (docs/GAME-DESIGN.md §25 & docs/COPY-GD5.md)
	"flask_name": "Bình Huyết Lộ",
	"flask_hud_label": "HUYẾT LỘ",
	"flask_desc": "Uống một ngụm huyết lộ để hồi ngay 30 HP. Tự động nạp đầy khi dừng chân tại Đài Lửa.",
	"brazier_flask_refilled": "Bình Huyết Lộ đã được nạp đầy tại Đài Lửa.",
	"flask_upgrade_notice": "Nhận +1 Bình Huyết Lộ tối đa.",
	"hud_fervour": "NHIỆT HUYẾT",
	"hud_fervour_short": "HUYẾT",
	"hud_prayer": "CẦU NGUYỆN",
	"hud_prayer_short": "KHẤN",
	"hud_heart": "TIM KIẾM",
	"hud_heart_short": "TIM",
	"hud_beads": "CHUỖI KINH",
	"hud_beads_short": "KINH",
	"hud_flask": "HUYẾT LỘ",
	"hud_flask_short": "BÌNH",
	"prayer_equipped_label": "ĐANG KHẤN",
	"heart_intro": "Chỉ một trái tim được rèn vào chuôi Kiếm Gác Ngục—mỗi ban phước đều đòi một cái giá.",
	"skill_shrine_prompt": "[E] Khấn Đền Rèn Kiếm",
	"skill_shrine_title": "ĐỀN RÈN KIẾM GÁC NGỤC",
	"skill_shrine_subtitle": "SANCTUARY OF THE WARDEN’S BLADE",
	"skill_shrine_intro": "Dùng tinh chất Cells khắc sâu bốn nhánh kiếm pháp cổ vào thanh Kiếm Gác Ngục.",
	"skill_shrine_need_t1": "Cần mở khóa Tầng 1 trước.",
	"skill_shrine_mastered": "ĐÃ KHẮC ẤN",
	"skill_shrine_unlocked": "Kiếm pháp mới đã khắc vào lưỡi kiếm.",
	"skill_shrine_insufficient_cells": "Không đủ Cells.",
	"bead_altar_prompt": "[E] Đền Chuỗi Kinh",
	"bead_altar_title": "CHUỖI KINH CẦU NGUYỆN",
	"bead_altar_subtitle": "ROSARY OF PENANCE",
	"bead_altar_intro": "Xâu từng hạt kinh thánh vào chuỗi—mang sức mạnh hộ thân suốt hành trình.",
	"bead_altar_equip": "XÂU HẠT",
	"bead_altar_unequip": "THÁO RA",
	"bead_altar_equipped": "ĐÃ XÂU",
	"bead_altar_full": "CHUỖI ĐÃ ĐẦY",
	"bead_altar_equipped_msg": "Hạt kinh đã nhập vào chuỗi.",
	"bead_altar_full_msg": "Chuỗi kinh đã đủ số hạt tối đa.",
	"callout_parry": "PHẢN ĐÒN!",
	"callout_execution": "KẾT LIỄU!",
	"callout_flask_refilled": "ĐÃ NẠP BÌNH MÁU",
	"callout_no_fervour": "KHÔNG ĐỦ NHIỆT HUYẾT",
	"callout_flask_max_up": "+1 BÌNH HUYẾT LỘ TỐI ĐA",
	"blueprint_refund_title": "HOÀN TRẢ BẢN VẼ CŨ",
	"blueprint_refund_body": "Kiếm Gác Ngục nay là lưỡi kiếm duy nhất — hoàn trả +60 Cells từ bản vẽ cũ.",
	"blueprint_refund_short": "HOÀN +60 CELLS TỪ BẢN VẼ CŨ",
	# GĐ3 Copy (docs/GAME-DESIGN.md §18-§20 & docs/COPY-GD3.md)
	"biome3_title": "THÁNH ĐIỆN LÒ NGỤC",
	"biome3_subtitle": "THE INFERNAL SANCTUM",
	"biome3_intro": "Nơi đây nằm sát vết nứt Cổng Địa Ngục, giữa gạch hắc diện ám muội và xiềng sắt nung đỏ. Bóng tối không chỉ ẩn mình—nó rình rập để rút cạn ngọn đuốc trên tay ngươi. Giữ vững ánh lửa cho đến tận ngai vàng cuối cùng.",
	"biome3_intro_short": "Dưới đáy thánh điện hắc diện này, bóng tối rình rập rút cạn ngọn lửa cuối cùng của ngươi.",
	"biome3_exit_prompt": "[E] Bước xuống Thánh Điện Lò Ngục",
	"biome3_final_exit_prompt": "[E] Bước qua Cổng Địa Ngục",
	"elite_biome3_defeated_title": "KẺ GÁC CỔNG HẮC DIỆN ĐÃ NGÃ XUỐNG",
	"elite_biome3_defeated_body": "Phong ấn Điện Thờ Vua Nguyền Azrael đã được giải trừ.",
	"elite_biome3_exit_locked": "Lối vào điện thờ vẫn bị phong ấn — hãy hạ Kẻ Gác Cổng Hắc Diện.",
	"boss_azrael_title": "VUA NGUYỀN AZRAEL",
	"boss_azrael_subtitle": "AZRAEL, SOVEREIGN OF THE HELL GATE",
	"boss_azrael_intro": "Sau lớp tro đỏ là ngai vàng nứt vỡ trước Cổng Địa Ngục. Ngọn đuốc cuối cùng trên tay ngươi sắp đối diện Vua Nguyền Azrael.",
	"boss_azrael_quote_intro": "Ánh lửa nhỏ nhoi... tới nộp mạng trước ngai tro sao?",
	"boss_azrael_quote_phase2": "Lửa phàm vô dụng—bóng tối sẽ nuốt cạn đuốc của ngươi!",
	"boss_azrael_quote_phase3": "Nhật thực đã buông! Quỳ xuống trước Cổng Địa Ngục!",
	"boss_azrael_quote_death": "Ngọn đuốc ấy... đã thiêu đứt xiềng nguyền. Cổng Địa Ngục... mở cho ngươi.",
	"boss_azrael_defeated_title": "VUA NGUYỀN AZRAEL ĐÃ BỊ HẠ GỤC",
	"boss_azrael_defeated_body": "Cổng Địa Ngục đã rộng mở phía trước.",
	"biome3_victory_title": "PHÁ TAN CỔNG ĐỊA NGỤC",
	"biome3_victory_subtitle": "CURSE BROKEN — HELL GATE UNSEALED",
	"biome3_victory_body": "Vua Nguyền Azrael đã gục ngã giữa tro tàn thánh điện. Ngọn đuốc bất tử soi bước ngươi vượt qua cả ba tầng địa ngục, chấm dứt vĩnh viễn lời nguyền.",
	"biome3_victory_cta": "CHƠI LẠI",
}

const BIOMES: Dictionary = {
	1: {
		"id": 1,
		"name_vi": "Ngục Tối",
		"name_en": "The Forsaken Gaol",
		"scene_path": "res://scenes/Biome1.tscn",
	},
	2: {
		"id": 2,
		"name_vi": "Hầm Mộ Tro Tàn",
		"name_en": "The Ashen Catacombs",
		"scene_path": "res://scenes/Biome2.tscn",
	},
	3: {
		"id": 3,
		"name_vi": "Thánh Điện Lò Ngục",
		"name_en": "The Infernal Sanctum",
		"scene_path": "res://scenes/Biome3.tscn",
	},
}

const BOSS_ORDER: Array[String] = [
	"malakor",
	"azrael",
]

const BOSSES: Dictionary = {
	"malakor": {
		"id": "malakor",
		"name_vi": "Đại Cai Ngục Malakor",
		"name_en": "Malakor, The Undying Gaoler",
		"role": "boss",
		"role_vi": "Boss Biome 1",
		"biome_id": 1,
		"is_elite": true,
		"is_boss": true,
		"max_hp": 650,
		"phases": 3,
		"phase_thresholds": [0.65, 0.30],
		"arena_width_px": 576.0,
		"poise_threshold": 3,
		"poise_stun_duration": 0.45,
		"light_vuln_damage_mult": 1.15,
		"dark_damage_mult": 1.20,
		"dark_windup_mult": 0.85,
		"cells_drop": 45,
		"bonus_max_flask": 1,
		"damage": 26,
		"patterns": {
			"chain_sweep": {
				"phase_min": 1,
				"damage": 22,
				"range": 96.0,
				"hitbox_size": Vector2(96.0, 34.0),
				"windup": 0.55,
				"active": 0.16,
				"recovery": 0.55,
			},
			"ground_slam": {
				"phase_min": 1,
				"damage": 26,
				"range": 64.0,
				"hitbox_size": Vector2(56.0, 40.0),
				"windup": 0.60,
				"active": 0.15,
				"recovery": 0.60,
				"shockwave_damage": 16,
				"shockwave_speed": 170.0,
				"shockwave_height": 14.0,
			},
			"hook_throw": {
				"phase_min": 1,
				"damage": 18,
				"min_range": 120.0,
				"max_range": 260.0,
				"cooldown": 4.0,
				"windup": 0.50,
				"active": 0.25,
				"recovery": 0.50,
				"speed": 280.0,
				"hitbox_size": Vector2(14.0, 10.0),
				"pull_px": 64.0,
			},
			"phase1_to_2_roar": {
				"invuln_duration": 1.0,
				"windup": 0.60,
				"active": 0.40,
				"push_radius": 120.0,
				"damage": 10,
				"extinguishes_braziers": true,
			},
			"fiery_dash": {
				"phase_min": 2,
				"damage": 22,
				"trail_damage": 8,
				"trail_duration": 2.0,
				"trail_count": 3,
				"cooldown": 4.5,
				"windup": 0.55,
				"active": 0.50,
				"recovery": 0.55,
				"speed": 260.0,
				"wall_stun": 0.75,
			},
			"ember_volley": {
				"phase_min": 2,
				"damage": 18,
				"count": 4,
				"radius": 22.0,
				"telegraph": 0.55,
				"cooldown": 6.0,
				"windup": 0.65,
				"active": 0.20,
				"recovery": 0.45,
			},
			"phase2_to_3_shatter": {
				"invuln_duration": 1.2,
				"extinguishes_braziers": true,
			},
			"double_cleave_slam": {
				"phase_min": 3,
				"sweep_damage": 22,
				"slam_damage": 26,
				"shockwave_damage": 18,
				"shockwave_speed": 200.0,
				"windup_mult": 0.85,
				"min_windup": 0.40,
			},
			"ceiling_chains": {
				"phase_min": 3,
				"damage": 24,
				"count": 3,
				"column_width": 20.0,
				"cooldown": 5.5,
				"windup": 0.70,
				"warning": 0.65,
				"active": 0.25,
				"recovery": 0.50,
			},
		},
	},
	"azrael": {
		"id": "azrael",
		"name_vi": "Vua Nguyền Azrael",
		"name_en": "Azrael, Sovereign of the Hell Gate",
		"role": "boss",
		"role_vi": "Boss Cuối (Biome 3)",
		"biome_id": 3,
		"is_elite": true,
		"is_boss": true,
		"max_hp": 950,
		"phases": 3,
		"phase_thresholds": [0.70, 0.35],
		"arena_width_px": 640.0,
		"poise_threshold": 3,
		"poise_stun_duration": 0.50,
		"light_vuln_damage_mult": 1.15,
		"two_braziers_bonus_mult": 1.10,
		"dark_damage_mult": 1.20,
		"dark_windup_mult": 0.85,
		"cells_drop": 80,
		"damage": 26,
		"description_vi": "Chúa tể bị xiềng vĩnh viễn bên vết nứt Cổng Địa Ngục, điều khiển hắc hỏa và nhật thực để dập tắt mọi ánh sáng dám bước tới.",
		"patterns": {
			"dual_blade_combo": {
				"phase_min": 1,
				"damage_1": 26,
				"damage_2": 28,
				"range": 88.0,
				"hitbox_1": Vector2(72.0, 34.0),
				"hitbox_2": Vector2(84.0, 34.0),
				"lunge_2_px": 40.0,
				"windup_1": 0.50,
				"active_1": 0.12,
				"windup_2": 0.25,
				"active_2": 0.14,
				"recovery": 0.55,
			},
			"eclipse_crescent": {
				"phase_min": 1,
				"damage": 22,
				"min_range": 100.0,
				"max_range": 320.0,
				"cooldown": 3.8,
				"windup": 0.55,
				"active": 0.12,
				"recovery": 0.45,
				"speed": 230.0,
				"hitbox_size": Vector2(20.0, 44.0),
			},
			"abyssal_lunge": {
				"phase_min": 1,
				"damage": 24,
				"min_range": 90.0,
				"max_range": 220.0,
				"cooldown": 4.5,
				"windup": 0.52,
				"active": 0.40,
				"recovery": 0.60,
				"speed": 280.0,
				"hitbox_size": Vector2(30.0, 44.0),
			},
			"phase1_to_2_storm": {
				"invuln_duration": 1.1,
				"windup": 0.60,
				"active": 0.50,
				"push_radius": 140.0,
				"damage": 0,
				"extinguishes_braziers": true,
			},
			"infernal_pillars": {
				"phase_min": 2,
				"damage": 26,
				"count": 4,
				"hitbox_size": Vector2(28.0, 110.0),
				"cooldown": 5.0,
				"windup": 0.65,
				"warning": 0.60,
				"active": 0.35,
				"recovery": 0.50,
			},
			"shadow_orbs": {
				"phase_min": 2,
				"damage": 18,
				"torch_drain_on_hit": 6.0,
				"count": 3,
				"speed": 175.0,
				"hitbox_size": Vector2(12.0, 12.0),
				"breakable_in_strong_torch": true,
				"cooldown": 6.0,
				"windup": 0.60,
				"active": 0.25,
				"recovery": 0.45,
			},
			"phase2_to_3_eclipse": {
				"invuln_duration": 1.3,
				"extinguishes_braziers": true,
			},
			"apocalypse_slam": {
				"phase_min": 3,
				"damage": 32,
				"hitbox_size": Vector2(64.0, 44.0),
				"shockwave_damage": 20,
				"shockwave_speed": 210.0,
				"shockwave_height": 16.0,
				"cooldown": 4.8,
				"windup": 0.65,
				"active": 0.20,
				"recovery": 0.75,
			},
			"eclipse_beam": {
				"phase_min": 3,
				"damage": 24,
				"sweep_angle_deg": 45.0,
				"cooldown": 6.5,
				"windup": 0.80,
				"active": 0.55,
				"recovery": 0.65,
				"counter_stun_duration": 0.65,
				"counter_range_px": 80.0,
			},
		},
	},
}

const ENEMY_BIOME2_ORDER: Array[String] = [
	"crypt_spearman",
	"lantern_wraith",
	"cursed_bell_bearer",
	"ashen_inquisitor",
]

const ENEMIES_BIOME2: Dictionary = {
	"crypt_spearman": {
		"id": "crypt_spearman",
		"name_vi": "Bộ Xương Cầm Giáo",
		"name_en": "Crypt Spearman",
		"role": "walker",
		"role_vi": "Cận chiến tầm trung",
		"biome_id": 2,
		"is_elite": false,
		"max_hp": 60,
		"patrol_speed": 44.0,
		"chase_speed": 78.0,
		"chase_speed_dark": 94.0,
		"damage": 18,
		"damage_dark": 23,
		"detect_range": 170.0,
		"detect_range_dark": 220.0,
		"attack_range": 48.0,
		"windup": 0.45,
		"windup_lit": 0.55,
		"active": 0.14,
		"recovery": 0.50,
		"lunge_px": 24.0,
		"hitbox_size": Vector2(46.0, 18.0),
		"light_vuln_damage_mult": 1.25,
	},
	"lantern_wraith": {
		"id": "lantern_wraith",
		"name_vi": "Hồn Ma Lồng Đèn",
		"name_en": "Lantern Wraith",
		"role": "flyer_ranged",
		"role_vi": "Bay lơ lửng / Bắn kép",
		"biome_id": 2,
		"is_elite": false,
		"max_hp": 42,
		"fly_speed": 65.0,
		"fly_speed_dark": 78.0,
		"projectile_speed": 140.0,
		"projectile_range": 260.0,
		"projectile_hitbox": Vector2(10.0, 10.0),
		"damage": 16,
		"damage_dark": 20,
		"contact_damage": 12,
		"detect_range": 220.0,
		"detect_range_dark": 285.0,
		"attack_range": 180.0,
		"cast_windup": 0.60,
		"cast_windup_lit": 0.72,
		"shoot_active": 0.10,
		"shoot_cooldown": 1.35,
		"shot_count": 2,
		"spread_deg": 14.0,
		"light_vuln_damage_mult": 1.25,
		"light_projectile_speed_mult": 0.85,
	},
	"cursed_bell_bearer": {
		"id": "cursed_bell_bearer",
		"name_vi": "Kẻ Đập Chuông Nguyền",
		"name_en": "Cursed Bell-Bearer",
		"role": "heavy",
		"role_vi": "Quái nặng / Sóng âm",
		"biome_id": 2,
		"is_elite": false,
		"max_hp": 85,
		"patrol_speed": 36.0,
		"chase_speed": 52.0,
		"chase_speed_dark": 62.0,
		"damage": 24,
		"damage_dark": 30,
		"shockwave_damage": 14,
		"shockwave_damage_dark": 18,
		"shockwave_range": 72.0,
		"shockwave_height": 16.0,
		"detect_range": 160.0,
		"detect_range_dark": 210.0,
		"attack_range": 46.0,
		"windup": 0.65,
		"windup_lit": 0.78,
		"active": 0.18,
		"recovery": 0.65,
		"hitbox_size": Vector2(48.0, 36.0),
		"light_vuln_damage_mult": 1.25,
	},
	"ashen_inquisitor": {
		"id": "ashen_inquisitor",
		"name_vi": "Thẩm Phán Tro Tàn",
		"name_en": "The Ashen Inquisitor",
		"role": "elite",
		"role_vi": "Elite Biome 2",
		"biome_id": 2,
		"is_elite": true,
		"max_hp": 360,
		"move_speed": 58.0,
		"frenzy_speed": 82.0,
		"frenzy_hp_threshold": 0.45,
		"damage": 26,
		"cleave_1_damage": 22,
		"cleave_2_damage": 26,
		"shadow_step_damage": 24,
		"ash_rain_damage": 18,
		"attack_range": 64.0,
		"shadow_step_min_range": 100.0,
		"shadow_step_max_range": 200.0,
		"shadow_step_cooldown": 4.0,
		"ash_rain_cooldown": 5.0,
		"poise_threshold": 2,
		"light_vuln_damage_mult": 1.20,
	},
}

const ENEMY_BIOME3_ORDER: Array[String] = [
	"cinder_knight",
	"wick_leech_imp",
	"blood_sigil_acolyte",
	"obsidian_goliath",
	"obsidian_gatekeeper",
]

const ENEMIES_BIOME3: Dictionary = {
	"cinder_knight": {
		"id": "cinder_knight",
		"name_vi": "Hắc Kỵ Sĩ Xiềng Lửa",
		"name_en": "Cinder Knight",
		"role": "shield_walker",
		"role_vi": "Cận chiến có khiên",
		"biome_id": 3,
		"is_elite": false,
		"description_vi": "Kỵ sĩ hắc diện giơ khiên sắt chắn đòn mặt trước; chỉ vỡ thế thủ dưới ánh đuốc sáng hoặc đòn nặng sau lưng.",
		"max_hp": 105,
		"patrol_speed": 46.0,
		"chase_speed": 84.0,
		"chase_speed_dark": 102.0,
		"damage": 24,
		"damage_dark": 30,
		"bash_damage": 18,
		"bash_damage_dark": 22,
		"shield_damage_reduction": 0.40,
		"detect_range": 180.0,
		"detect_range_dark": 235.0,
		"attack_range": 44.0,
		"bash_range": 28.0,
		"windup": 0.48,
		"windup_lit": 0.58,
		"active": 0.14,
		"recovery": 0.52,
		"hitbox_size": Vector2(44.0, 28.0),
		"light_vuln_damage_mult": 1.25,
	},
	"wick_leech_imp": {
		"id": "wick_leech_imp",
		"name_vi": "Ác Linh Hút Đuốc",
		"name_en": "Wick-Leech Imp",
		"role": "flyer_leech",
		"role_vi": "Quái bay hút lửa",
		"biome_id": 3,
		"is_elite": false,
		"description_vi": "Sinh vật cánh tối lao vút từ trên cao để cào xé và rút bớt lửa đuốc, nhưng sẽ trả lại ánh sáng khi bị hạ trong vùng lửa.",
		"max_hp": 54,
		"fly_speed": 82.0,
		"dive_speed": 230.0,
		"dive_speed_dark": 275.0,
		"damage": 16,
		"damage_dark": 20,
		"torch_drain_on_hit": 8.0,
		"torch_restore_on_lit_kill": 10.0,
		"torch_restore_radius": 112.0,
		"detect_range": 210.0,
		"detect_range_dark": 270.0,
		"attack_range": 135.0,
		"telegraph": 0.42,
		"telegraph_lit": 0.52,
		"dive_duration": 0.36,
		"light_vuln_damage_mult": 1.30,
		"light_dive_speed_mult": 0.85,
	},
	"blood_sigil_acolyte": {
		"id": "blood_sigil_acolyte",
		"name_vi": "Tế Tư Huyết Ấn",
		"name_en": "Blood-Sigil Acolyte",
		"role": "ranged_sigil",
		"role_vi": "Bắn xa / Bẫy ấn",
		"biome_id": 3,
		"is_elite": false,
		"description_vi": "Kẻ tế lễ phóng tia máu từ xa và khắc huyết ấn phát nổ ngay dưới chân kẻ xâm nhập.",
		"max_hp": 64,
		"move_speed": 44.0,
		"projectile_speed": 165.0,
		"projectile_range": 260.0,
		"projectile_hitbox": Vector2(10.0, 10.0),
		"damage": 22,
		"damage_dark": 27,
		"sigil_damage": 20,
		"sigil_damage_dark": 25,
		"sigil_radius": 28.0,
		"sigil_radius_lit": 20.0,
		"sigil_windup": 0.65,
		"sigil_cooldown": 4.2,
		"detect_range": 250.0,
		"detect_range_dark": 310.0,
		"attack_range": 230.0,
		"retreat_trigger_range": 58.0,
		"retreat_distance": 52.0,
		"cast_windup": 0.65,
		"cast_windup_lit": 0.78,
		"shoot_cooldown": 1.50,
		"light_vuln_damage_mult": 1.25,
	},
	"obsidian_goliath": {
		"id": "obsidian_goliath",
		"name_vi": "Cự Khối Tro Sắt",
		"name_en": "Obsidian Goliath",
		"role": "heavy_chain",
		"role_vi": "Quái nặng / Kéo xích",
		"biome_id": 3,
		"is_elite": false,
		"description_vi": "Khối giáp hắc diện nặng nề quăng xích sắt kéo con mồi vào tầm giáng tạ nghiền nát.",
		"max_hp": 135,
		"patrol_speed": 32.0,
		"chase_speed": 50.0,
		"chase_speed_dark": 60.0,
		"damage": 30,
		"damage_dark": 37,
		"chain_damage": 20,
		"chain_damage_dark": 25,
		"chain_speed": 240.0,
		"chain_pull_px": 48.0,
		"chain_cooldown": 4.0,
		"detect_range": 170.0,
		"detect_range_dark": 220.0,
		"attack_range": 52.0,
		"chain_min_range": 64.0,
		"chain_range": 115.0,
		"windup": 0.70,
		"windup_lit": 0.84,
		"active": 0.18,
		"recovery": 0.70,
		"hitbox_size": Vector2(54.0, 38.0),
		"poise_threshold": 2,
		"poise_stun_duration": 0.35,
		"light_vuln_damage_mult": 1.25,
	},
	"obsidian_gatekeeper": {
		"id": "obsidian_gatekeeper",
		"name_vi": "Kẻ Gác Cổng Hắc Diện",
		"name_en": "Obsidian Gatekeeper",
		"role": "elite",
		"role_vi": "Elite Biome 3",
		"biome_id": 3,
		"is_elite": true,
		"description_vi": "Hộ vệ cuối cùng trước Điện Thờ; tung tam liên trảm, nhảy nện hố lửa và quét xiềng hút sáng khi cuồng bạo.",
		"max_hp": 480,
		"move_speed": 62.0,
		"frenzy_speed": 88.0,
		"frenzy_hp_threshold": 0.45,
		"damage": 24,
		"cleave_damages": [24, 24, 30],
		"leap_slam_damage": 28,
		"leap_pillar_damage": 16,
		"drain_sweep_damage": 24,
		"drain_sweep_torch_drain": 10.0,
		"attack_range": 64.0,
		"leap_min_range": 80.0,
		"leap_max_range": 150.0,
		"leap_cooldown": 4.5,
		"drain_sweep_cooldown": 5.5,
		"arena_width_px": 544.0,
		"poise_threshold": 3,
		"light_vuln_damage_mult": 1.20,
	},
}

const LORE_ORDER: Array[String] = [
	"lore_b3_sanctum",
	"lore_b3_grates",
	"lore_b3_azrael",
]

const LORE_ENTRIES: Dictionary = {
	"lore_b3_sanctum": {
		"id": "lore_b3_sanctum",
		"biome_id": 3,
		"room_hint": "START",
		"title_vi": "Bia Khắc Hắc Diện",
		"body_vi": "Trước khi trở thành Vua Nguyền, Azrael từng là người canh giữ cánh cổng này. Hắn tự rèn xiềng sắt khóa linh hồn mình vào lò ngục, để không kẻ bị nguyền nào thoát ra.",
	},
	"lore_b3_grates": {
		"id": "lore_b3_grates",
		"biome_id": 3,
		"room_hint": "RUNE_LOCK",
		"title_vi": "Di Chúc Kẻ Thắp Lửa",
		"body_vi": "Lưới than dưới sàn vẫn rực cháy qua hàng thế kỷ như hơi thở của địa ngục. Kẻ khôn ngoan biết dẫn bước xác tù qua ngọn lửa ấy thay vì bỏ mạng trên sắt nung.",
	},
	"lore_b3_azrael": {
		"id": "lore_b3_azrael",
		"biome_id": 3,
		"room_hint": "SECRET",
		"title_vi": "Ấn Ký Nhật Thực",
		"body_vi": "Ánh sáng không thể giết chết một chúa tể bất tử, nhưng đủ sức làm rạn vỡ lớp giáp bóng đêm quanh hắn. Đừng bước vào điện thờ với ngọn đuốc đã tàn.",
	},
}

const CELLS_DROPS: Dictionary = {
	"biome1_regular": {"min": 2, "max": 4, "avg": 3},
	"biome1_elite": {"min": 15, "max": 20, "avg": 18},
	"biome1_boss": {"min": 45, "max": 45, "avg": 45},
	"biome2_regular": {"min": 4, "max": 7, "avg": 5},
	"biome2_elite": {"min": 22, "max": 28, "avg": 25},
	"secret_chest": {"min": 15, "max": 25, "avg": 20},
	"biome3_regular": {"min": 6, "max": 12, "avg": 8},
	"biome3_elite": {"min": 30, "max": 38, "avg": 34},
	"biome3_boss": {"min": 80, "max": 80, "avg": 80},
	"biome3_secret_chest": {"min": 25, "max": 35, "avg": 30},
}

const SHOP_ITEM_ORDER: Array[String] = [
	"skill_charged_slash_t1",
	"skill_charged_slash_t2",
	"skill_plunge_attack_t1",
	"skill_plunge_attack_t2",
	"skill_dash_strike_t1",
	"skill_dash_strike_t2",
	"skill_blood_projectile_t1",
	"skill_blood_projectile_t2",
	"prayer_light_pillar",
	"prayer_twin_lightning",
	"prayer_aegis",
	"heart_hellfire",
	"heart_blood",
	"heart_stone",
	"flask_upgrade",
	"flask_refill",
	"sacred_oil",
]

const SHOP_ITEMS: Dictionary = {
	"skill_charged_slash_t1": {
		"id": "skill_charged_slash_t1",
		"category": "skill",
		"skill_branch": "charged_slash",
		"skill_tier": 1,
		"name_vi": "Trọng Trảm Tụ Khí",
		"name_en": "Charged Slash I",
		"description_vi": "Giữ tấn công để tụ lực, tung nhát chém nặng ×1.5 sát thương.",
		"cost": SKILL_T1_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_charged_slash_t2": {
		"id": "skill_charged_slash_t2",
		"category": "skill",
		"skill_branch": "charged_slash",
		"skill_tier": 2,
		"name_vi": "Quang Kiếm Phá Ám",
		"name_en": "Charged Slash II",
		"description_vi": "Tụ lực nhanh hơn; khi đầy khí phóng tia sáng từ lưỡi kiếm.",
		"cost": SKILL_T2_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_plunge_attack_t1": {
		"id": "skill_plunge_attack_t1",
		"category": "skill",
		"skill_branch": "plunge_attack",
		"skill_tier": 1,
		"name_vi": "Kiếm Giáng Vực Sâu",
		"name_en": "Plunge Strike I",
		"description_vi": "Đâm thẳng xuống khi đang rơi; rơi càng cao, sát thương càng lớn.",
		"cost": SKILL_T1_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_plunge_attack_t2": {
		"id": "skill_plunge_attack_t2",
		"category": "skill",
		"skill_branch": "plunge_attack",
		"skill_tier": 2,
		"name_vi": "Chấn Địa Tàn Tro",
		"name_en": "Plunge Strike II",
		"description_vi": "Chạm đất phát nổ xung kích, hất văng mọi kẻ địch xung quanh.",
		"cost": SKILL_T2_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_dash_strike_t1": {
		"id": "skill_dash_strike_t1",
		"category": "skill",
		"skill_branch": "dash_strike",
		"skill_tier": 1,
		"name_vi": "Lao Kiếm Xuyên Sương",
		"name_en": "Dash Thrust I",
		"description_vi": "Tấn công trong lúc trượt né để đâm lướt xa về phía trước.",
		"cost": SKILL_T1_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_dash_strike_t2": {
		"id": "skill_dash_strike_t2",
		"category": "skill",
		"skill_branch": "dash_strike",
		"skill_tier": 2,
		"name_vi": "Song Ba Trảm Ảnh",
		"name_en": "Dash Thrust II",
		"description_vi": "Đòn lao né tung ra luồng sóng kiếm quét cả tầng trên và dưới.",
		"cost": SKILL_T2_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_blood_projectile_t1": {
		"id": "skill_blood_projectile_t1",
		"category": "skill",
		"skill_branch": "blood_projectile",
		"skill_tier": 1,
		"name_vi": "Huyết Tiễn Nguyền",
		"name_en": "Blood Rite I",
		"description_vi": "Tiêu hao 20 Nhiệt Huyết để phóng luồng đạn máu từ lưỡi kiếm.",
		"cost": SKILL_T1_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"skill_blood_projectile_t2": {
		"id": "skill_blood_projectile_t2",
		"category": "skill",
		"skill_branch": "blood_projectile",
		"skill_tier": 2,
		"name_vi": "Huyết Luân Hồi Quy",
		"name_en": "Blood Rite II",
		"description_vi": "Đạn máu bay hết tầm sẽ quay ngược trở về như luân hồi.",
		"cost": SKILL_T2_COST,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"prayer_light_pillar": {
		"id": "prayer_light_pillar",
		"category": "prayer",
		"prayer_id": "prayer_light_pillar",
		"name_vi": "Thánh Trụ Quang Minh",
		"name_en": "Pillar of Light",
		"description_vi": "Triệu hồi cột sáng thiêng giáng xuống thiêu đốt kẻ thù.",
		"cost": 120,
		"fervour_cost": 50.0,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"prayer_twin_lightning": {
		"id": "prayer_twin_lightning",
		"category": "prayer",
		"prayer_id": "prayer_twin_lightning",
		"name_vi": "Song Lôi Phán Quyết",
		"name_en": "Twin Lightning",
		"description_vi": "Gọi hai luồng sét xé màn đêm đánh dạt về cả hai phía.",
		"cost": 150,
		"fervour_cost": 60.0,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"prayer_aegis": {
		"id": "prayer_aegis",
		"category": "prayer",
		"prayer_id": "prayer_aegis",
		"name_vi": "Thánh Giáp Hộ Thân",
		"name_en": "Aegis of Dawn",
		"description_vi": "Khấn nguyện ánh sáng che chở, bất tử trước mọi đòn đánh trong 3s.",
		"cost": 180,
		"fervour_cost": 80.0,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"heart_hellfire": {
		"id": "heart_hellfire",
		"category": "heart",
		"heart_id": "heart_hellfire",
		"name_vi": "Tim Lửa Ngục",
		"name_en": "Heart of Hellfire",
		"description_vi": "Ngọn lửa hung tàn rèn vào lưỡi kiếm: +25% sát thương, -20% máu tối đa.",
		"cost": 100,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
	},
	"heart_blood": {
		"id": "heart_blood",
		"category": "heart",
		"heart_id": "heart_blood",
		"name_vi": "Tim Huyết Tế",
		"name_en": "Heart of Blood Rite",
		"description_vi": "Lưỡi kiếm khát máu hiến dâng linh lực: +50% Nhiệt Huyết, -10% sát thương.",
		"cost": 100,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [2, 3],
	},
	"heart_stone": {
		"id": "heart_stone",
		"category": "heart",
		"heart_id": "heart_stone",
		"name_vi": "Tim Đá Hắc Diện",
		"name_en": "Heart of Obsidian",
		"description_vi": "Thân kiếm nặng tựa bia mộ cổ: +20% phòng thủ, -10% tốc độ di chuyển.",
		"cost": 100,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [2, 3],
	},
	"flask_upgrade": {
		"id": "flask_upgrade",
		"category": "flask",
		"name_vi": "Nâng Cấp Bình Huyết Lộ",
		"name_en": "Bile Flask Vessel",
		"description_vi": "Tăng +1 Bình Huyết Lộ tối đa và nạp đầy ngay (tối đa 1 lần/run tại Shop).",
		"cost": 90,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
		"bonus_max_flask": 1,
		"refill_flasks": true,
	},
	"flask_refill": {
		"id": "flask_refill",
		"category": "flask",
		"name_vi": "Nạp Đầy Huyết Lộ",
		"name_en": "Crimson Refill",
		"description_vi": "Nạp đầy lại toàn bộ Bình Huyết Lộ hiện có.",
		"cost": 20,
		"limit_per_shop": 1,
		"limit_per_run": -1,
		"biomes": [1, 2, 3],
		"refill_flasks": true,
	},
	"sacred_oil": {
		"id": "sacred_oil",
		"category": "torch",
		"name_vi": "Dầu Đuốc Vĩnh Cửu",
		"name_en": "Sacred Oil",
		"description_vi": "Nạp 100% Đuốc ngay và giảm -25% tốc độ tắt đuốc suốt run.",
		"cost": 25,
		"limit_per_shop": 1,
		"limit_per_run": 1,
		"biomes": [1, 2, 3],
		"refill_torch": true,
		"torch_drain_mult": 0.75,
	},
}

## Deprecated in GĐ5 (1-sword Blasphemous redesign); kept as empty stubs for caller safety.
const BLUEPRINT_ORDER: Array[String] = []
const BLUEPRINTS: Dictionary = {}
const MUTATION_ORDER: Array[String] = []
const MUTATIONS: Dictionary = {}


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
	if ENEMIES.has(enemy_id):
		return (ENEMIES[enemy_id] as Dictionary).duplicate(true)
	if ENEMIES_BIOME2.has(enemy_id):
		return (ENEMIES_BIOME2[enemy_id] as Dictionary).duplicate(true)
	if ENEMIES_BIOME3.has(enemy_id):
		return (ENEMIES_BIOME3[enemy_id] as Dictionary).duplicate(true)
	if BOSSES.has(enemy_id):
		return (BOSSES[enemy_id] as Dictionary).duplicate(true)
	return {}


static func get_all_enemies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enemy_id in ENEMY_ORDER:
		if ENEMIES.has(enemy_id):
			out.append((ENEMIES[enemy_id] as Dictionary).duplicate(true))
	return out


static func get_biome2_enemies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enemy_id in ENEMY_BIOME2_ORDER:
		if ENEMIES_BIOME2.has(enemy_id):
			out.append((ENEMIES_BIOME2[enemy_id] as Dictionary).duplicate(true))
	return out


static func get_biome3_enemies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enemy_id in ENEMY_BIOME3_ORDER:
		if ENEMIES_BIOME3.has(enemy_id):
			out.append((ENEMIES_BIOME3[enemy_id] as Dictionary).duplicate(true))
	return out


static func get_enemies_for_biome(biome_id: int) -> Array[Dictionary]:
	if biome_id == 2:
		return get_biome2_enemies()
	if biome_id == 3:
		return get_biome3_enemies()
	return get_all_enemies()


static func get_torch_drain_per_sec(_biome_id: int = 1) -> float:
	return TORCH_DRAIN_PER_SEC


static func get_lore_entry(lore_id: String) -> Dictionary:
	if not LORE_ENTRIES.has(lore_id):
		return {}
	return (LORE_ENTRIES[lore_id] as Dictionary).duplicate(true)


static func get_all_lore_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lore_id in LORE_ORDER:
		if LORE_ENTRIES.has(lore_id):
			out.append((LORE_ENTRIES[lore_id] as Dictionary).duplicate(true))
	return out


static func get_boss(boss_id: String = "malakor") -> Dictionary:
	if not BOSSES.has(boss_id):
		return {}
	return (BOSSES[boss_id] as Dictionary).duplicate(true)


static func get_biome_info(biome_id: int) -> Dictionary:
	if not BIOMES.has(biome_id):
		return {}
	return (BIOMES[biome_id] as Dictionary).duplicate(true)


static func get_shop_item(item_id: String) -> Dictionary:
	if not SHOP_ITEMS.has(item_id):
		return {}
	return (SHOP_ITEMS[item_id] as Dictionary).duplicate(true)


static func get_all_shop_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item_id in SHOP_ITEM_ORDER:
		if SHOP_ITEMS.has(item_id):
			out.append((SHOP_ITEMS[item_id] as Dictionary).duplicate(true))
	return out


static func get_shop_items_for_biome(biome_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item_id in SHOP_ITEM_ORDER:
		if not SHOP_ITEMS.has(item_id):
			continue
		var item: Dictionary = SHOP_ITEMS[item_id]
		var allowed: Array = item.get("biomes", [1, 2])
		if biome_id in allowed:
			out.append(item.duplicate(true))
	return out


static func get_blueprint(blueprint_id: String) -> Dictionary:
	if not BLUEPRINTS.has(blueprint_id):
		return {}
	return (BLUEPRINTS[blueprint_id] as Dictionary).duplicate(true)


static func get_all_blueprints() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bp_id in BLUEPRINT_ORDER:
		if BLUEPRINTS.has(bp_id):
			out.append((BLUEPRINTS[bp_id] as Dictionary).duplicate(true))
	return out


static func get_blueprint_weapon(blueprint_id: String = "hellfire_greatsword") -> Dictionary:
	var bp := get_blueprint(blueprint_id)
	if bp.is_empty():
		return {}
	var spec: Variant = bp.get("weapon_spec", {})
	if spec is Dictionary:
		return (spec as Dictionary).duplicate(true)
	return {}


static func get_mutation(mutation_id: String) -> Dictionary:
	if not MUTATIONS.has(mutation_id):
		return {}
	return (MUTATIONS[mutation_id] as Dictionary).duplicate(true)


static func get_all_mutations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mut_id in MUTATION_ORDER:
		if MUTATIONS.has(mut_id):
			out.append((MUTATIONS[mut_id] as Dictionary).duplicate(true))
	return out


static func get_cells_drop_range(source_key: String) -> Dictionary:
	if not CELLS_DROPS.has(source_key):
		return {"min": 0, "max": 0, "avg": 0}
	return (CELLS_DROPS[source_key] as Dictionary).duplicate(true)


static func get_cells_drop_for_enemy(enemy_id: String, biome_id: int = 1) -> Dictionary:
	if enemy_id == "azrael":
		return get_cells_drop_range("biome3_boss")
	if enemy_id == "malakor" or BOSSES.has(enemy_id):
		return get_cells_drop_range("biome1_boss")
	if enemy_id == "obsidian_gatekeeper":
		return get_cells_drop_range("biome3_elite")
	if enemy_id == "faceless_warden":
		return get_cells_drop_range("biome1_elite")
	if enemy_id == "ashen_inquisitor":
		return get_cells_drop_range("biome2_elite")
	if ENEMIES_BIOME3.has(enemy_id) or biome_id == 3:
		return get_cells_drop_range("biome3_regular")
	if ENEMIES_BIOME2.has(enemy_id) or biome_id == 2:
		return get_cells_drop_range("biome2_regular")
	return get_cells_drop_range("biome1_regular")


static func get_copy(key: String, fallback: String = "") -> String:
	return str(COPY.get(key, fallback))


## GĐ5 Lookup Helpers: Sword Skills, Prayers, Rosary Beads, Sword Hearts, Bile Flask
static func get_skill_branch(branch_id: String) -> Dictionary:
	if not SWORD_SKILLS.has(branch_id):
		return {}
	return (SWORD_SKILLS[branch_id] as Dictionary).duplicate(true)


static func get_skill_tier(branch_id: String, tier: int) -> Dictionary:
	if not SWORD_SKILLS.has(branch_id):
		return {}
	var branch: Dictionary = SWORD_SKILLS[branch_id]
	var tiers: Dictionary = branch.get("tiers", {})
	if not tiers.has(tier):
		return {}
	return (tiers[tier] as Dictionary).duplicate(true)


static func get_skill_by_id(skill_id: String) -> Dictionary:
	for branch_id in SWORD_SKILL_BRANCH_ORDER:
		for tier in [1, 2]:
			var spec := get_skill_tier(branch_id, tier)
			if str(spec.get("id", "")) == skill_id:
				return spec
	return {}


static func get_all_skills() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for branch_id in SWORD_SKILL_BRANCH_ORDER:
		for tier in [1, 2]:
			var spec := get_skill_tier(branch_id, tier)
			if not spec.is_empty():
				out.append(spec)
	return out


static func get_all_skill_branches() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for branch_id in SWORD_SKILL_BRANCH_ORDER:
		var b := get_skill_branch(branch_id)
		if not b.is_empty():
			out.append(b)
	return out


static func get_prayer(prayer_id: String) -> Dictionary:
	if not PRAYERS.has(prayer_id):
		return {}
	return (PRAYERS[prayer_id] as Dictionary).duplicate(true)


static func get_all_prayers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for prayer_id in PRAYER_ORDER:
		if PRAYERS.has(prayer_id):
			out.append((PRAYERS[prayer_id] as Dictionary).duplicate(true))
	return out


static func get_rosary_bead(bead_id: String) -> Dictionary:
	if not ROSARY_BEADS.has(bead_id):
		return {}
	return (ROSARY_BEADS[bead_id] as Dictionary).duplicate(true)


static func get_all_rosary_beads() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bead_id in ROSARY_BEAD_ORDER:
		if ROSARY_BEADS.has(bead_id):
			out.append((ROSARY_BEADS[bead_id] as Dictionary).duplicate(true))
	return out


static func get_sword_heart(heart_id: String) -> Dictionary:
	if not SWORD_HEARTS.has(heart_id):
		return {}
	return (SWORD_HEARTS[heart_id] as Dictionary).duplicate(true)


static func get_all_sword_hearts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for heart_id in SWORD_HEART_ORDER:
		if SWORD_HEARTS.has(heart_id):
			out.append((SWORD_HEARTS[heart_id] as Dictionary).duplicate(true))
	return out


static func get_bile_flask_spec() -> Dictionary:
	return BILE_FLASK.duplicate(true)
