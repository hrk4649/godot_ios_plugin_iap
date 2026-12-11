#pragma once

#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

// The macOS build of the plugin: the same StoreKit 2 code (SwiftClass.swift) as the iOS plugin,
// loaded as a GDExtension, and registered as the same engine singleton, "IOSInAppPurchase", with
// the same interface (request(name, data) -> int, signal response(name, data)), so one script
// serves both platforms.
class InAppPurchaseMacOS : public godot::Object {
	GDCLASS(InAppPurchaseMacOS, godot::Object);

protected:
	static void _bind_methods();

public:
	int request(const godot::String &p_name, const godot::Dictionary &p_data);

	// Makes this instance (the singleton) the one StoreKit's answers go to. Only one can be: Godot also makes
	// instances of its own (for default values and docs), which must not take the answers away or clear them.
	void connect_store();

	InAppPurchaseMacOS();
	~InAppPurchaseMacOS();
};
