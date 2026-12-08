class_name ShopLogic
extends RefCounted

## Pure shop & Blueprint #1 contribution logic for Hell Gate GĐ2 (Seam 7).
## Synchronized with GameData.SHOP_ITEMS and GameData.BLUEPRINTS.

const _GameData := preload("res://scripts/run/game_data.gd")

const BLUEPRINT_HELLFIRE_ID: String = "hellfire_greatsword"
const BLUEPRINT_HELLFIRE_COST: int = 60


static func get_shop_inventory(biome_id: int, run_snapshot: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var shop_counts: Dictionary = run_snapshot.get("shop_counts", {})
	var run_counts: Dictionary = run_snapshot.get("run_counts", {})
	for item in _GameData.get_shop_items_for_biome(biome_id):
		var item_id: String = str(item.get("id", ""))
		var limit_shop := int(item.get("limit_per_shop", 1))
		var limit_run := int(item.get("limit_per_run", -1))
		var s_used := int(shop_counts.get(item_id, 0))
		var r_used := int(run_counts.get(item_id, 0))
		item["sold_out"] = (limit_shop > 0 and s_used >= limit_shop) or (limit_run > 0 and r_used >= limit_run)
		out.append(item)
	return out


static func get_item_by_id(item_id: String) -> Dictionary:
	return _GameData.get_shop_item(item_id)


static func can_purchase(cells: int, item: Dictionary, run_snapshot: Dictionary = {}) -> Dictionary:
	if item.is_empty():
		return {"ok": false, "reason": "INVALID_ITEM"}
	var item_id := str(item.get("id", ""))
	var biome_id := int(run_snapshot.get("biome_id", 1))
	var allowed_biomes: Array = item.get("biomes", [1, 2])
	if not (biome_id in allowed_biomes):
		return {"ok": false, "reason": "WRONG_BIOME"}

	var cost := int(item.get("cost", item.get("price", 0)))
	if cells < cost:
		return {"ok": false, "reason": "INSUFFICIENT_CELLS"}

	var shop_counts: Dictionary = run_snapshot.get("shop_counts", {})
	var run_counts: Dictionary = run_snapshot.get("run_counts", {})
	var limit_shop := int(item.get("limit_per_shop", 1))
	var limit_run := int(item.get("limit_per_run", -1))
	if limit_shop > 0 and int(shop_counts.get(item_id, 0)) >= limit_shop:
		return {"ok": false, "reason": "SHOP_LIMIT_REACHED"}
	if limit_run > 0 and int(run_counts.get(item_id, 0)) >= limit_run:
		return {"ok": false, "reason": "RUN_LIMIT_REACHED"}

	return {"ok": true, "reason": ""}


static func apply_purchase(cells: int, item: Dictionary, run_snapshot: Dictionary = {}) -> Dictionary:
	var check := can_purchase(cells, item, run_snapshot)
	if not bool(check.get("ok", false)):
		return {
			"ok": false,
			"reason": str(check.get("reason", "BLOCKED")),
			"next_cells": cells,
		}

	var item_id := str(item.get("id", ""))
	var cost := int(item.get("cost", item.get("price", 0)))
	var next_cells := cells - cost

	var shop_counts: Dictionary = (run_snapshot.get("shop_counts", {}) as Dictionary).duplicate()
	var run_counts: Dictionary = (run_snapshot.get("run_counts", {}) as Dictionary).duplicate()
	shop_counts[item_id] = int(shop_counts.get(item_id, 0)) + 1
	run_counts[item_id] = int(run_counts.get(item_id, 0)) + 1

	return {
		"ok": true,
		"reason": "",
		"item_id": item_id,
		"next_cells": next_cells,
		"hp_heal": int(item.get("heal_hp", 0)),
		"full_heal": bool(item.get("full_heal", false)),
		"torch_refill": bool(item.get("refill_torch", false)),
		"torch_drain_mult_factor": float(item.get("torch_drain_mult", 1.0)),
		"max_hp_bonus": int(item.get("max_hp_bonus", 0)),
		"damage_bonus_pct": float(item.get("damage_bonus_pct", 0.0)),
		"shop_counts": shop_counts,
		"run_counts": run_counts,
	}


static func contribute_blueprint(cells: int, bp_progress: Dictionary, amount: int = -1, blueprint_id: String = BLUEPRINT_HELLFIRE_ID) -> Dictionary:
	var bp_spec := _GameData.get_blueprint(blueprint_id)
	var default_cost := int(bp_spec.get("unlock_cost", BLUEPRINT_HELLFIRE_COST))
	var cost := int(bp_progress.get("cost", default_cost))
	var contributed := int(bp_progress.get("contributed", 0))
	var unlocked := bool(bp_progress.get("unlocked", false))

	if unlocked or contributed >= cost:
		return {
			"ok": false,
			"reason": "ALREADY_UNLOCKED",
			"blueprint_id": blueprint_id,
			"spent": 0,
			"next_cells": cells,
			"contributed": cost,
			"cost": cost,
			"remaining": 0,
			"unlocked": true,
		}

	if cells <= 0:
		return {
			"ok": false,
			"reason": "INSUFFICIENT_CELLS",
			"blueprint_id": blueprint_id,
			"spent": 0,
			"next_cells": cells,
			"contributed": contributed,
			"cost": cost,
			"remaining": cost - contributed,
			"unlocked": false,
		}

	var needed := maxi(0, cost - contributed)
	var desired := needed if amount < 0 else mini(amount, needed)
	var spend := mini(cells, desired)
	if spend <= 0:
		return {
			"ok": false,
			"reason": "INVALID_AMOUNT",
			"blueprint_id": blueprint_id,
			"spent": 0,
			"next_cells": cells,
			"contributed": contributed,
			"cost": cost,
			"remaining": needed,
			"unlocked": false,
		}

	var new_contributed := contributed + spend
	var now_unlocked := new_contributed >= cost
	return {
		"ok": true,
		"reason": "",
		"blueprint_id": blueprint_id,
		"spent": spend,
		"next_cells": cells - spend,
		"contributed": new_contributed,
		"cost": cost,
		"remaining": maxi(0, cost - new_contributed),
		"unlocked": now_unlocked,
	}
