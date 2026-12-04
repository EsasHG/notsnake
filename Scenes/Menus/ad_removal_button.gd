extends AudioButton


func _ready() -> void:
	super()
	if not GameSettings.billingManager or GameSettings.billingManager.no_ads_purchased:
		visible = false
	else:
		visible = true
		var price = GameSettings.billingManager.remove_ads_product.one_time_purchase_offer_details_list[0].formatted_price
		text = tr(text) + "\n" + price
	pressed.connect(_open_purchase_popup)
	

func _open_purchase_popup() -> void:
	if GameSettings.billingManager:
		GameSettings.billingManager.show_ad_removal_popup()
	else:
		Logging.error("Billing manager not found in GameSettings!")
