extends Node
## All cave spiders leave a Spider Silk Bundle behind, not just the thread.

var _checks := 0
var _failures := 0

const SPIDERS: Array[String] = [
	"res://features/world/cave/trapdoor_spider.tscn",
	"res://features/world/cave/threadling.tscn",
	"res://features/world/cave/threadstalker.tscn",
]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	for path in SPIDERS:
		var packed := load(path) as PackedScene
		_check(packed != null, "%s loads" % String(path).get_file())
		if packed == null:
			continue
		var host := Node.new()
		add_child(host)
		var spider := packed.instantiate() as Node3D
		host.add_child(spider)
		spider.set("save_id", StringName("test.%s" % String(path).get_basename()))
		await get_tree().process_frame
		if spider.has_method("_on_died"):
			spider.call("_on_died")
		else:
			var health := spider.get_node_or_null("HealthComponent") as HealthComponent
			if health != null:
				health.take_damage(1000.0)
		await get_tree().process_frame

		var found := 0
		for child in host.get_children():
			var item_id: Variant = child.get("item_id")
			if item_id != null and String(item_id) == "item.spider_silk_bundle":
				found += 1
		_check(found == 1, "%s drops one spider silk bundle" % String(path).get_file())

	var helper := load("res://features/world/cave/spider_silk.gd") as Script
	_check(helper != null, "shared SpiderSilk helper exists")
	var item := load("res://data/items/spider_silk_bundle.tres")
	_check(item != null, "the spider silk item definition exists")
	_finish()


func _finish() -> void:
	print("SPIDER_SILK_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("SPIDER_SILK_SMOKE_OK" if _failures == 0 else "SPIDER_SILK_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
