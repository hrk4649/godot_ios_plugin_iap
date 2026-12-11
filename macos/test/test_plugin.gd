extends SceneTree
# Smoke test of the macOS extension, run headless by macos/test.sh: the singleton is there with the iOS plugin's
# interface, an unknown request is refused, and a request is answered through the response signal on the main
# thread.

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	check(Engine.has_singleton("IOSInAppPurchase"), "the singleton IOSInAppPurchase is registered")
	var store: Object = Engine.get_singleton("IOSInAppPurchase")
	if store == null:
		quit(1)
		return
	check(store.has_method("request"), "it has request()")
	check(store.has_signal("response"), "it has the response signal")
	check(store.request("noSuchRequest", {}) != 0, "an unknown request is refused")
	check(store.request("purchase", {}) != 0, "a purchase without a productID is refused")
	var answers: Array = []
	store.response.connect(func(name: String, data: Dictionary) -> void:
		answers.append([name, data, OS.get_thread_caller_id() == OS.get_main_thread_id()]))
	check(store.request("products", {"productIDs": PackedStringArray(["com.example.none"])}) == 0,
		"a products request is taken")
	var waited := 0.0
	while answers.is_empty() and waited < 30.0:
		await create_timer(0.1).timeout
		waited += 0.1
	check(not answers.is_empty(), "the products request is answered")
	if not answers.is_empty():
		check(answers[0][0] == "products", "the answer is named products")
		check(answers[0][1] is Dictionary, "the answer carries a Dictionary")
		check(answers[0][2], "the answer comes on the main thread")
		print("answer: ", answers[0][1])
	# Another instance of the class (Godot makes one for default values, docs) must not take the answers away.
	var other: Object = ClassDB.instantiate("InAppPurchaseMacOS")
	if other != null:
		other.free()
	answers.clear()
	check(store.request("purchase", {"productID": "com.example.none"}) == 0, "a purchase request is taken")
	waited = 0.0
	while answers.is_empty() and waited < 30.0:
		await create_timer(0.1).timeout
		waited += 0.1
	check(not answers.is_empty() and answers[0][0] == "purchase",
		"the purchase is answered after another instance was freed")
	quit(1 if failures else 0)
