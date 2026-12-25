class_name DisplaySettingsHelper
extends RefCounted

## Zentrale Darstellungs- & Skalierungssteuerung (Stufe 9).
## Wendet Auflösung (1024×768, 720p, 1080p, 2K, 4K), Fenstermodus/Vollbild
## sowie verzerrungsfreie 4:3-Seitenverhältnis-Anpassung sauber an.


static func resolve_display_plan(display_cfg: Dictionary) -> Dictionary:
	var res_arr: Array = display_cfg.get("resolution", [1920, 1080])
	var w := int(res_arr[0]) if res_arr.size() >= 2 else 1920
	var h := int(res_arr[1]) if res_arr.size() >= 2 else 1080
	var fullscreen := bool(display_cfg.get("fullscreen", false))
	var aspect_mode := str(display_cfg.get("aspect_mode", "keep_with_bars"))
	var stretch_aspect := Window.CONTENT_SCALE_ASPECT_KEEP
	if aspect_mode == "expand_canvas":
		stretch_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

	return {
		"width": maxi(640, w),
		"height": maxi(480, h),
		"fullscreen": fullscreen,
		"aspect_mode": aspect_mode,
		"stretch_aspect": stretch_aspect,
		"support_legacy_4_3": bool(display_cfg.get("support_legacy_4_3", true)),
	}


static func apply_to_window(window: Window, display_cfg: Dictionary) -> Dictionary:
	var plan := resolve_display_plan(display_cfg)
	if window == null or DisplayServer.get_name() == "headless":
		return plan
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = int(plan["stretch_aspect"])
	if bool(plan["fullscreen"]):
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		var screen_size := DisplayServer.screen_get_usable_rect().size
		var target_w := mini(int(plan["width"]), maxi(800, screen_size.x - 40))
		var target_h := mini(int(plan["height"]), maxi(600, screen_size.y - 60))
		window.size = Vector2i(target_w, target_h)
	return plan


static func toggle_fullscreen(window: Window) -> bool:
	if window == null or DisplayServer.get_name() == "headless":
		return false
	if window.mode == Window.MODE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
		return false
	window.mode = Window.MODE_FULLSCREEN
	return true
