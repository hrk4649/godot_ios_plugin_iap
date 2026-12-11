# Godot iOS Plugin For In-App Purchase

This is a Godot iOS plugin for In-App purchase.
This plugin uses Storekit in Swift.

## Contents

- Features
- Install the plugin
- Export and start the project on the device
- Build the plugin from source code
- How to use
- macOS
- visionOS
- Bug report
- Acknowledgements
- License

## Features

- Request product list
- Request purchase a product
- Request current entitlements (purchased item lists)
- Receive actions outside of the app and send them as purchase responses
- macOS too: the same StoreKit code as a GDExtension with the same singleton and requests (see "macOS")
- visionOS too: the same plugin built for the visionOS device and simulator (see "visionOS")

## Export the project and run it on the device

If you try exporting your godot project to an iOS device for the first time, my recommendation is to export your project without the plugin installed and start it on the iOS device using Xcode. This is to confirm that exported project works on the device correctly. The following document will be helpful.

- Exporting for iOS https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html

## Install the plugin

The following steps are to download and install the plugin from the Godot editor. 

- Open AssetLib and search ```Godot iOS plugin for In-App purchase```
- Select the plugin and click ```Download```
    -  In ```Configure Asset Before Installing``` dialog, set ```Ignore asset root``` checkbox to off to include ```ios``` directory (image 1)
- Open Export dialog and create an iOS export (image 2)
    - set ```Bundle Identifier``` for your app
    - ensure that ```Ios In App Purchase``` checkbox in ```Plugins``` is on
- Export the project and try starting the exported project on an iOS using Xcode

Note: the exported project may be failed to start on an emulator. use a real device.

image 1

![install 1](asset/install_01.png)

image 2

![install 2](asset/install_02.png)


## Build the plugin from source code

The build steps are confirmed in the following environments.

- Godot: 4.7
- macOS: Tahoe 26.5.1
- Xcode: 26.5
    - Xcode minimum Deployment Target for iOS is 15
- scons: v4.10.1
	- scons is used to generate Godot header files
- python: 3.12.2
- iPhone: iPhone SE, iOS 26.5

There are build steps.

- Generate Godot header files
- Generate plugin's static library
- Copy it into your Godot project

### Generate Godot header files

```bash
% cd godot_ios_plugin_iap
# Clean godot directory
% script/build.sh -g
# Download specified godot version
% script/build.sh -G 4.7
# Generate godot header. In this case, it waits 600 seconds, assuming that the build process would be finished 
% script/build.sh -Ht 600
```

### Generate plugin's static library and copy it into your Godot project

```bash
% ./generate_static_library.sh
```

### Copy it into your Godot project

run ```copy_plugin.sh``` to copy files of the plugin.

```bash
% ./copy_plugin.sh ../your_godot_project
```

## How to use the plugin

This plugin singleton's ```request``` method calls the methods implemented in StoreKit.
```request``` takes two arguments, a name of request and a Dictionary that contains key and values used in the request. 
```request``` method returns 0 if the request is succeeded or 1 if failed. 

All response from the plugin singleton is returned as a signal named ```response```. 
It is recommended that connecting to ```response``` signal before calling ```request``` method not to miss the responses.

### Request and response

This is a list of requests.
The list shows what each request does and what information is returned in response.

- `startUpdateTask`
    - starts a task to receive callbacks from [Transaction.updates](https://developer.apple.com/documentation/storekit/transaction/updates)
    - returns purchase response when purchasing is done outside of the app
- `products`
	- gets a list of products.
	- requires "productIDs" which value is an array of product id registered in app store or StoreKit configuration
	- returns the result of [Product.products()](https://developer.apple.com/documentation/storekit/product/products(for:))
- `purchase`
	- purchases an item specified by its product id
	- requires "productID"
	- returns the result of [Product.purchase()](https://developer.apple.com/documentation/storekit/product/purchase(options:))
	- the result includes [jwsRepresentation](https://developer.apple.com/documentation/storekit/verificationresult/jwsrepresentation-21vgo)
- `purchasedProducts`
	- gets a list of products the user purchased
	- no argument required
	- returns a list of products the user purchased. a product with revocationDate is not included in the list
- `transactionCurrentEntitlements`
	- returns a result of [Transaction.currentEntitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements)
	- no argument required
	- Verified purchased items include [jwsRepresentation](https://developer.apple.com/documentation/storekit/verificationresult/jwsrepresentation-21vgo)
- `transactionAll`
	- returns a result of [Transaction.all](https://developer.apple.com/documentation/storekit/transaction/all)
	- no argument required
	- Verified purchased items include [jwsRepresentation](https://developer.apple.com/documentation/storekit/verificationresult/jwsrepresentation-21vgo)
- `proceedUnfinishedTransactions`
	- proceeds unfinished transactions
	- no argument required
	- returns results as purchase response
- `appStoreSync`
	- call [AppStore.sync()](https://developer.apple.com/documentation/storekit/appstore/sync()) to restore transaction information ```when a user suspects the app isn’t showing all the transactions.```
	- Calling this method causes that Apple ID Login popup shows
	- no argument required
- `setAutoFinish`
	- requires "autoFinish" (bool). The default is true, which keeps the existing behaviour: verified transactions are finished before they are reported
	- with false, verified transactions are reported unfinished, and the app calls `finishTransaction` after it has delivered the content. This is the order Apple recommends for [Transaction.finish()](https://developer.apple.com/documentation/storekit/transaction/finish()): if the app quits in between, the transaction comes back from `proceedUnfinishedTransactions` or `startUpdateTask` instead of being lost
	- call it before `startUpdateTask` and `proceedUnfinishedTransactions`
	- every purchase response now includes "transactionID"
- `finishTransaction`
	- requires "transactionID" (String), from a purchase response
	- finishes that transaction. One reported before the app last quit is looked up in [Transaction.unfinished](https://developer.apple.com/documentation/storekit/transaction/unfinished)
	- returns a `finishTransaction` response with "result" "success", or "error" if no such unfinished transaction exists
	- because an unfinished transaction is delivered again after a relaunch, record delivered transaction IDs so the same purchase is not delivered twice

### Sample project

The following code is from the sample project.

iap-sample-project/main.gd
```
extends Control

var ItemButton = preload("res://item_button.tscn")
var ItemLabel = preload("res://item_label.tscn")

@onready var container_purchase_items = $VBoxContainer/PurchaseItems
@onready var container_purchased_items = $VBoxContainer/PurchasedItems

var singleton

func _ready() -> void:
	print("_ready")
	if !Engine.has_singleton("IOSInAppPurchase"):
		print("IOSInAppPurchase is not found")
		return

	print("IOSInAppPurchase is found")

	# get the singleton
	singleton = Engine.get_singleton("IOSInAppPurchase")

	# connect response signal with the callback method.
	# It should be done before calling startUpdateTask to receive
	# purchase responses occured outside of the app.
	singleton.response.connect(_receive_response)

	# start update task to receive update outside of the app
	print("startUpdateTask:%s" % singleton.request("startUpdateTask", {}))

	call_products()

	print("transactionCurrentEntitlements:%s" % 
		singleton.request("transactionCurrentEntitlements", {}))

func call_products() -> void:
	# get product list
	var product_data = {
		"productIDs":[
			"dummy_consumable001", 
			"dummy_non_consumable001",
			"okinawa.flat_e.iap_demo_project.sg1.premium",
			"okinawa.flat_e.iap_demo_project.sg1.standard",
			"okinawa.flat_e.iap_demo_project.non_auto_renewal_subscription001"
			]
		}
	print(singleton.request("products", product_data))

func _receive_response(response_name:String, data:Dictionary) -> void:
	# receive response signals from the plugin.
	print("response:%s data:%s" % [response_name, data])
	match response_name:
		"products":
			if data["result"] == "success":
				call_deferred("update_product_list", data)
			else:
				# retry request
				await get_tree().create_timer(5.0).timeout
				call_deferred("call_products")
		"purchase":
			if data["result"] == "success":
				call_deferred("item_purchased", data)
		"purchasedProducts":
			call_deferred("handle_purchased_products", data)
		"transactionCurrentEntitlements":
			call_deferred("handle_transaction_current_entitlements", data)

func item_purchased(data) -> void:
	# When purchasing a consumable item, 
	# increasing number of item in your app may be needed

	# response of purchase is like:
	# {
	#     "request": "purchase",
	#     "result": "success",
	#     "productID": "xxxxxxxx",
	#     "purchasedQuantity": "1"
	#     "productType": "Consumable",
	#     "json": "{ ... }",
	#     "jwsRepresentation": "...",
	#     "revocationDate": "",  // revoked purchase has "revocationDate"
	# }

	print("item_purchased:%s" % data)
	print("transactionCurrentEntitlements:%s" % 
		singleton.request("transactionCurrentEntitlements", {}))

func update_product_list(data) -> void:
	for child in container_purchase_items.get_children():
		container_purchase_items.remove_child(child)

	var products = data["products"]
	for product in products:
		var button = ItemButton.instantiate()
		container_purchase_items.add_child(button)
		button.text = "ID:%s ITEM:%s PRICE:%s TYPE:%s" % [
			product["id"], 
			product["displayName"], 
			product["displayPrice"],
			product["type"]
		]
		button.pressed.connect(purchase_item.bind(product["id"]))

func purchase_item(product_id) -> void:
	print("purchase_item:%s" % product_id)
	# specify "productID" to purchase
	singleton.request("purchase", {"productID":product_id})

func handle_purchased_products(data) -> void:
	for child in container_purchased_items.get_children():
		container_purchased_items.remove_child(child)
	# response of purchasedProducts includes only product id
	var product_ids = data["productIDs"]
	for product_id in product_ids:
		var label = ItemLabel.instantiate()
		container_purchased_items.add_child(label)
		label.text = product_id

func handle_transaction_current_entitlements(data) -> void:
	# response of transactionCurrentEntitlements is like:
	# {
	#     "transactions": [
	#         {
	#             "productID": "xxxxxxxx",
	#             "signedDate": "2025-05-23 15:14:13",
	#             "productType": "Non-Renewing Subscription",
	#             "appTransactionID": "704407022484307126",
	#             "id": "2000000902286324",
	#             "purchasedQuantity": "1",
	#             "originalPurchaseDate": "2025-04-21 06:58:55",
	#             "json": "{...}",
	#             "jwsRepresentation": "...",
	#             "isUpgraded": "false",
	#             "purchaseDate": "2025-04-21 06:58:55",
	#             "originalID": "2000000902286324",
	#             "ownershipType": "PURCHASED"
	#         }
	#     ],
	#     "result": "success",
	#     "request": "transactionCurrentEntitlements"
	# }

	for child in container_purchased_items.get_children():
		container_purchased_items.remove_child(child)
	var transactions = data["transactions"]
	for transaction in transactions:
		var label = ItemLabel.instantiate()
		container_purchased_items.add_child(label)
		label.text = "PRODUCT_ID:%s EXPIRATION_DATE:%s" % [
			transaction["productID"], 
			transaction["expirationDate"]
		]

func _on_button_purchased_item_pressed() -> void:
	if singleton:
		print(singleton.request("transactionCurrentEntitlements", {}))

func _on_button_transaction_history_pressed() -> void:
	if singleton:
		# transactionAll gets all transaction
		print(singleton.request("transactionAll", {}))

func _on_button_proceed_unfinished_pressed() -> void:
	if singleton:
		# proceedUnfinishedTransactions finishes unfinished transactions
		print(singleton.request("proceedUnfinishedTransactions", {}))

func _on_button_app_store_sync_pressed() -> void:
	if singleton:
		# appStoreSync restores purchase
		print(singleton.request("appStoreSync", {}))
```

## macOS

StoreKit 2 is the same on macOS (12 and later), so the plugin's Swift code (`godot_plugin/SwiftClass.swift`) also
runs in a macOS game. Godot loads no iOS-style plugin on macOS; there the plugin is a GDExtension in `macos/`, built
with [godot-cpp](https://github.com/godotengine/godot-cpp) from the same Swift file. It registers the same engine
singleton, `IOSInAppPurchase`, with the same `request` method and `response` signal, so one script serves both
platforms, for example an app sold on iOS and macOS with one App Store Connect record and universal purchases:

```gdscript
if OS.get_name() in ["iOS", "macOS"] and Engine.has_singleton("IOSInAppPurchase"):
    var store = Engine.get_singleton("IOSInAppPurchase")
    store.response.connect(_on_response)
    store.request("products", {"productIDs": ["com.example.full_version"]})
```

On macOS the `response` signal is emitted on the main thread (deferred to the end of the frame): StoreKit answers
on its own threads.

### Build

Needs Xcode and scons (godot-cpp is fetched once, tag `godot-4.5-stable`, so the extension works in Godot 4.5 and
later):

```bash
% macos/build.sh
```

It writes a universal (arm64 and x86_64) `macos/addon/ios_in_app_purchase_macos/bin/libios_in_app_purchase.macos.dylib`
for macOS 12 and later. Copy `macos/addon/ios_in_app_purchase_macos` into your project's `addons/`. Exclude that
folder (`addons/ios_in_app_purchase_macos/*`) from the export presets of other platforms, or they warn that the
extension has no library for them.

### Test

A Mac app reaches the App Store sandbox when it is signed for development (Apple Development) with the bundle ID of
an app whose in-app purchases are set up in App Store Connect. Sign in to a sandbox Apple Account in System Settings,
App Store, Sandbox Account (or when the purchase asks), then run the exported app.

## visionOS

Godot's visionOS export reads Apple embedded plugins from `res://visionos/plugins/`, the way the iOS export reads
`res://ios/plugins/`. The same Swift and Objective-C++ sources build for visionOS (device and simulator); the one
difference is the purchase itself: visionOS has no `Product.purchase(options:)`, so the plugin calls
`purchase(confirmIn:)` with the app's active window scene.

```bash
% cd godot_ios_plugin_iap
# Godot headers as for iOS (script/build.sh -G 4.8 -H), then:
% script/build.sh -v
```

`-v` writes `bin/framework/visionos/ios-in-app-purchase.{release,debug}.xcframework` (slices `xros-arm64` and
`xros-arm64-simulator`). Copy them with `ios-in-app-purchase.gdip` into your project's
`visionos/plugins/ios-in-app-purchase/` and turn on `Ios In App Purchase` under `Plugins` in the visionOS export preset.
The singleton and the requests are the same as on iOS.

## Bug report

Bug report is important. Feel free to leave a report on [issues](https://github.com/hrk4649/godot_ios_plugin_iap/issues).

## Acknowledgements

This plugin is built on the following works.
Thank you [DrMoriarty](https://github.com/DrMoriarty) and [cengiz-pz](https://github.com/cengiz-pz) !

- Godot iOS Plugin template https://github.com/DrMoriarty/godot_ios_plugin_template
- In-app Review Plugin https://github.com/cengiz-pz/godot-ios-inapp-review-plugin
    - godot_ios_plugin_iap
        - script
            - LICENSE

## License

```
MIT License

Copyright (c) 2025-2026 Hiroki Taira

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```