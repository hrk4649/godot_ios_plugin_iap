#import <Foundation/Foundation.h>

#include "in_app_purchase.h"

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#import "godot_plugin-Swift.h"

using namespace godot;

// Type conversions between Godot and Foundation, as in the iOS plugin (godot_plugin_class.mm).

static Variant nsobject_to_variant(NSObject *object);
static NSObject *variant_to_nsobject(const Variant &v);

static NSString *to_nsstring(const String &str) {
	return [[NSString alloc] initWithUTF8String:str.utf8().get_data()];
}

static String from_nsstring(NSString *str) {
	const char *s = [str UTF8String];
	return String::utf8(s != NULL ? s : "");
}

static NSArray *to_nsarray(const Array &arr) {
	NSMutableArray *result = [[NSMutableArray alloc] init];
	for (int i = 0; i < arr.size(); ++i) {
		NSObject *value = variant_to_nsobject(arr[i]);
		if (value != NULL) {
			[result addObject:value];
		} else {
			UtilityFunctions::push_warning("IOSInAppPurchase: an unsupported value in an array was left out.");
		}
	}
	return result;
}

static Array from_nsarray(NSArray *array) {
	Array result;
	for (NSUInteger i = 0; i < [array count]; ++i) {
		result.push_back(nsobject_to_variant([array objectAtIndex:i]));
	}
	return result;
}

static NSDictionary *to_nsdictionary(const Dictionary &dic) {
	NSMutableDictionary *result = [[NSMutableDictionary alloc] init];
	Array keys = dic.keys();
	for (int i = 0; i < keys.size(); ++i) {
		NSString *key = to_nsstring(String(keys[i]));
		NSObject *value = variant_to_nsobject(dic[keys[i]]);
		if (key == NULL || value == NULL) {
			return NULL;
		}
		[result setObject:value forKey:key];
	}
	return result;
}

static Dictionary from_nsdictionary(NSDictionary *dic) {
	Dictionary result;
	for (NSObject *k in [dic allKeys]) {
		result[nsobject_to_variant(k)] = nsobject_to_variant([dic objectForKey:k]);
	}
	return result;
}

static Variant nsobject_to_variant(NSObject *object) {
	if (object == nil || [object isKindOfClass:[NSNull class]]) {
		return Variant();
	} else if ([object isKindOfClass:[NSString class]]) {
		return from_nsstring((NSString *)object);
	} else if ([object isKindOfClass:[NSData class]]) {
		PackedByteArray ret;
		NSData *data = (NSData *)object;
		if ([data length] > 0) {
			ret.resize([data length]);
			memcpy(ret.ptrw(), [data bytes], [data length]);
		}
		return ret;
	} else if ([object isKindOfClass:[NSArray class]]) {
		return from_nsarray((NSArray *)object);
	} else if ([object isKindOfClass:[NSDictionary class]]) {
		return from_nsdictionary((NSDictionary *)object);
	} else if ([object isKindOfClass:[NSNumber class]]) {
		// As on iOS: booleans and integers become int, floating point numbers float.
		NSNumber *num = (NSNumber *)object;
		const char *type = [num objCType];
		if (strcmp(type, @encode(float)) == 0 || strcmp(type, @encode(double)) == 0) {
			return Variant([num doubleValue]);
		}
		return Variant((int64_t)[num longLongValue]);
	}
	UtilityFunctions::push_warning("IOSInAppPurchase: an unsupported Foundation value became null.");
	return Variant();
}

static NSObject *variant_to_nsobject(const Variant &v) {
	switch (v.get_type()) {
		case Variant::STRING:
		case Variant::STRING_NAME:
			return to_nsstring(String(v));
		case Variant::FLOAT:
			return [NSNumber numberWithDouble:(double)v];
		case Variant::INT:
			return [NSNumber numberWithLongLong:(int64_t)v];
		case Variant::BOOL:
			return [NSNumber numberWithBool:(bool)v];
		case Variant::DICTIONARY:
			return to_nsdictionary(v);
		case Variant::ARRAY:
			return to_nsarray(v);
		case Variant::PACKED_STRING_ARRAY: {
			PackedStringArray arr = v;
			NSMutableArray *result = [[NSMutableArray alloc] init];
			for (int i = 0; i < arr.size(); ++i) {
				[result addObject:to_nsstring(arr[i])];
			}
			return result;
		}
		case Variant::PACKED_BYTE_ARRAY: {
			PackedByteArray arr = v;
			return [NSData dataWithBytes:arr.ptr() length:arr.size()];
		}
		default:
			break;
	}
	UtilityFunctions::push_warning("IOSInAppPurchase: unsupported request value of type ", Variant::get_type_name(v.get_type()), ".");
	return NULL;
}

void InAppPurchaseMacOS::_bind_methods() {
	ClassDB::bind_method(D_METHOD("request", "name", "data"), &InAppPurchaseMacOS::request);
	ADD_SIGNAL(MethodInfo("response",
			PropertyInfo(Variant::STRING, "responseName"),
			PropertyInfo(Variant::DICTIONARY, "data")));
}

static uint64_t connected_instance = 0;

void InAppPurchaseMacOS::connect_store() {
	// StoreKit answers on its own tasks' threads; the signal is emitted on the main thread, at
	// the end of the frame, so the game's handlers run as they do for any other signal.
	const uint64_t instance_id = get_instance_id();
	connected_instance = instance_id;
	[SwiftClass shared].callback = ^(NSString *responseName, NSDictionary *data) {
		String name = from_nsstring(responseName);
		Dictionary dict = from_nsdictionary(data);
		Object *self = ObjectDB::get_instance(instance_id);
		if (self != nullptr) {
			self->call_deferred("emit_signal", "response", name, dict);
		}
	};
}

InAppPurchaseMacOS::InAppPurchaseMacOS() {
}

InAppPurchaseMacOS::~InAppPurchaseMacOS() {
	if (connected_instance == get_instance_id()) {
		connected_instance = 0;
		[SwiftClass shared].callback = nil;
	}
}

int InAppPurchaseMacOS::request(const String &p_name, const Dictionary &p_data) {
	NSDictionary *data = to_nsdictionary(p_data);
	if (data == NULL) {
		data = @{};
	}
	return (int)[SwiftClass requestWithA1:to_nsstring(p_name) a2:data];
}
