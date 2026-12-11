#include <gdextension_interface.h>

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

#include "in_app_purchase.h"

using namespace godot;

static InAppPurchaseMacOS *plugin = nullptr;

// The same singleton name as the iOS plugin's, so Engine.get_singleton("IOSInAppPurchase")
// works on both platforms.
static const char *SINGLETON_NAME = "IOSInAppPurchase";

static void initialize_module(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	GDREGISTER_CLASS(InAppPurchaseMacOS);
	plugin = memnew(InAppPurchaseMacOS);
	plugin->connect_store();
	Engine::get_singleton()->register_singleton(SINGLETON_NAME, plugin);
}

static void uninitialize_module(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	if (plugin != nullptr) {
		Engine::get_singleton()->unregister_singleton(SINGLETON_NAME);
		memdelete(plugin);
		plugin = nullptr;
	}
}

extern "C" {
GDExtensionBool GDE_EXPORT ios_in_app_purchase_macos_init(GDExtensionInterfaceGetProcAddress p_get_proc_address,
		const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(initialize_module);
	init_obj.register_terminator(uninitialize_module);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
}
