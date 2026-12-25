extends ScrollContainer

## Freundliche Übersichtsseite für kommende Ausbaustufen (Stufe 2 bis 9)
## sowie Live-Vorschau der bereits geladenen erweiterbaren Audio- & Stimmenkataloge.

@onready var stage_badge: Label = %StageBadge
@onready var title_label: Label = %TitleLabel
@onready var summary_label: Label = %SummaryLabel
@onready var details_box: VBoxContainer = %DetailsBox
@onready var info_card: PanelContainer = %InfoCard


func _ready() -> void:
	AppTheme.style_card_panel(info_card)


func configure(section: Dictionary) -> void:
	stage_badge.text = "GEPLANT FÜR AUSBAUSTUFE %d" % int(section.get("stage", 2))
	title_label.text = str(section.get("title", "Bereich"))
	summary_label.text = str(section.get("summary", ""))

	for child in details_box.get_children():
		child.queue_free()

	var sec_id := str(section.get("id", ""))
	if sec_id == "audio":
		_add_audio_preview()
	else:
		var hint := Label.new()
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		hint.text = (
			"Das Datenmodell und die Ordnerstruktur für diesen Bereich sind bereits in Stufe 1 angelegt. "
			+ "Die grafische Bearbeitungsoberfläche folgt schrittweise in Ausbaustufe %d."
		) % int(section.get("stage", 2))
		details_box.add_child(hint)


func _add_audio_preview() -> void:
	var heading := Label.new()
	heading.text = "Bereits geladene erweiterbare Stimmenprofile (ohne Neukompilieren erweiterbar):"
	heading.add_theme_font_size_override("font_size", 16)
	details_box.add_child(heading)

	var profiles := AudioCatalogSchema.load_merged_voice_profiles(ProjectManager.get_project_dir())
	for p in profiles:
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		lbl.text = "• %s (%s) – %s" % [
			str(p.get("name", "")),
			str(p.get("category", "")),
			str(p.get("description", "")),
		]
		details_box.add_child(lbl)

	var cat_heading := Label.new()
	cat_heading.text = "\nVorbereitete Geräusch- & Musikkategorien (v1.0 & v2.0):"
	cat_heading.add_theme_font_size_override("font_size", 16)
	details_box.add_child(cat_heading)

	var categories := AudioCatalogSchema.load_default_audio_categories()
	for c in categories:
		var clbl := Label.new()
		clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		clbl.text = "• %s (Beispiele: %s)" % [
			str(c.get("name", "")),
			str(c.get("examples", "")),
		]
		details_box.add_child(clbl)
