#pragma once

#include "core/object/object.h"
#include "core/object/class_db.h"

class PluginClass : public Object {
    GDCLASS(IOSInAppPurchase, Object);
    
    static void _bind_methods();
    
public:
    int request (String arg1, Dictionary arg2);

    // Makes this instance (the singleton) the one StoreKit's responses go to. Godot also makes
    // instances of its own (for default values and docs); they must not take the responses
    // away, or clear them when they are freed.
    void connect_store();
    
    PluginClass();
    ~PluginClass();
};

// callback definition
typedef void (^ResponseCallback)(NSString *responseName, NSDictionary *data);

