extends Control
## Credits: alle Beteiligten und verwendeten Bestandteile, mit Lizenztexten.
## Laufen langsam durch; Mausrad, Pfeiltasten oder rechter Stick scrollen selbst.
## Schließen: B, Esc, Rücktaste, Start oder Knopf „Schließen“.

signal closed

const SECTIONS := [
	["STUDIO", ["Nebelwand"]],
	["IDEE, SPIELDESIGN & STORY", ["Nebelwand"]],
	["ENTWICKLER", ["Claude.ai (Anthropic)", "Programmierung, Grafik, Effekte, Töne, Musik, Trailer und Briefing"]],
	["STIMME VON KONRAD (BRIEFING)", ["Nebelwand"]],
	["SPIELETEST", ["Die Spieletester von Nebelwand"]],
	["ENGINE", ["Godot Engine 4.7", "godotengine.org · MIT-Lizenz"]],
	["GELÄNDE", ["Terrain3D 1.1.0", "Cory Petkovsek, Roope Palmroos und Mitwirkende · MIT-Lizenz"]],
	["FIGUREN & ANIMATIONEN", ["Quaternius", "Universal Base Characters · Universal Animation Library", "CC0 1.0 (gemeinfrei) · quaternius.com"]],
	["FOTO-TEXTUREN (BODEN, FELSEN, HÄUSER, ERNTER, LEDER)", ["Rob Tuytel · Poly Haven", "CC0 1.0 (gemeinfrei) · polyhaven.com"]],
	["STOFFE DER FIGUREN", ["colormass (Fotos), Rico Cilliers · Poly Haven", "denim_fabric_03, hessian_230 · CC0 1.0 (gemeinfrei) · polyhaven.com"]],
	["GRAS UND FARNE", ["Rico Cilliers, Rob Tuytel · Poly Haven", "grass_medium_02, fern_02 · CC0 1.0 (gemeinfrei) · polyhaven.com"]],
	["INNENRÄUME DER HÄUSER", ["Amal Kumar, Rob Tuytel, Dimitrios Savva, Rico Cilliers · Poly Haven", "damaged_plaster, weathered_brown_planks, rough_wood · CC0 1.0 (gemeinfrei) · polyhaven.com"]],
	["BÄUME UND PALMEN", ["Rob Tuytel, Rico Cilliers, Dimitrios Savva · Poly Haven", "fir_sapling, island_tree_02, fern_02, Rinden-Texturen · CC0 1.0 (gemeinfrei) · polyhaven.com"]],
	["WAFFENMODELLE", ["„HK G3 Rifle Game Ready“ – Ulrik Langvandsbråten · CC BY 4.0 · sketchfab.com/3d-models/hk-g3-rifle-game-ready-2cd63366353b4e8fbc9eff81b1fe922f",
		"„AA-12 Redesign“ – Naudaff3D · CC BY 4.0 · sketchfab.com/3d-models/aa-12-redesign-c68a127798084ca7b302d6066bc23a25",
		"„RPG-7“ – paolinorenzo · CC BY 4.0 · sketchfab.com/3d-models/rpg-7-6c8683f0dbc04d75b610a2e656e639a8",
		"„Bolt Action Rifle 7.62“ – Mateusz Sadek · Poly Haven · CC0 1.0 (gemeinfrei)",
		"Aufbereitet (Größe, Griffpunkt, Texturen, Zubehör entfernt) von Christian Deacon · github.com/zees-games/fc-weapons",
		"Lizenz CC BY 4.0: creativecommons.org/licenses/by/4.0"]],
	["GEBÄUDE", ["Kenney", "Starter Kit City Builder · MIT-Lizenz · kenney.nl"]],
	["PVP-MUSIK UND KILL-KLÄNGE", ["Voicy · voicy.network (ausgewählt von Nebelwand)", "„Head shot“, „Double kill“, „Multi kill“ · Musik: Unreal-Tournament-Thema (Epic Games)", "nur für private Runden unter Freunden"]],
	["SCHRIFTEN", ["Inter – The Inter Project Authors", "Barlow Condensed – The Barlow Project Authors", "Big Shoulders Stencil – The Big Shoulders Project Authors", "Chakra Petch – The Chakra Petch Project Authors", "SIL Open Font License 1.1"]],
	["STIMMEN DER RAIDER", ["Erstellt mit ElevenLabs · elevenlabs.io", "Stimmen „Lola“ und „Roderich“ aus der ElevenLabs-Stimmbibliothek · Regie: Nebelwand"]],
	["SPRACHAUSGABE", ["Systemstimmen von Windows (Microsoft)", "über die Sprachausgabe der Godot Engine (wenn keine Aufnahme da ist)"]],
	["VIDEO- UND TONFORMATE", ["Ogg Theora und Vorbis – Xiph.Org Foundation", "in der Godot Engine enthalten"]],
	["WERKZEUGE FÜR TRAILER UND BRIEFING", ["Python · Cairo · OpenCV · NumPy · SciPy · FFmpeg"]],
]

const MIT_HOLDERS := [
	"Godot Engine: Copyright (c) 2014-present Godot Engine contributors. Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
	"Terrain3D: Copyright (c) 2023-2026 Cory Petkovsek, Roope Palmroos, and Contributors.",
	"Kenney Starter Kit City Builder: Copyright (c) 2025 Kenney.",
]
const OFL_HOLDERS := [
	"Copyright 2016 The Inter Project Authors (https://github.com/rsms/inter)",
	"Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)",
	"Copyright 2019 The Big Shoulders Project Authors (https://github.com/xotypeco/big_shoulders)",
	"Copyright 2018 The Chakra Petch Project Authors (https://github.com/m4rc1e/Chakra-Petch)",
]
const MIT_TEXT := "Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."
const OFL_TEXT := "-----------------------------------------------------------\nSIL OPEN FONT LICENSE Version 1.1 - 26 February 2007\n-----------------------------------------------------------\n\nPREAMBLE\nThe goals of the Open Font License (OFL) are to stimulate worldwide\ndevelopment of collaborative font projects, to support the font creation\nefforts of academic and linguistic communities, and to provide a free and\nopen framework in which fonts may be shared and improved in partnership\nwith others.\n\nThe OFL allows the licensed fonts to be used, studied, modified and\nredistributed freely as long as they are not sold by themselves. The\nfonts, including any derivative works, can be bundled, embedded, \nredistributed and/or sold with any software provided that any reserved\nnames are not used by derivative works. The fonts and derivatives,\nhowever, cannot be released under any other type of license. The\nrequirement for fonts to remain under this license does not apply\nto any document created using the fonts or their derivatives.\n\nDEFINITIONS\n\"Font Software\" refers to the set of files released by the Copyright\nHolder(s) under this license and clearly marked as such. This may\ninclude source files, build scripts and documentation.\n\n\"Reserved Font Name\" refers to any names specified as such after the\ncopyright statement(s).\n\n\"Original Version\" refers to the collection of Font Software components as\ndistributed by the Copyright Holder(s).\n\n\"Modified Version\" refers to any derivative made by adding to, deleting,\nor substituting -- in part or in whole -- any of the components of the\nOriginal Version, by changing formats or by porting the Font Software to a\nnew environment.\n\n\"Author\" refers to any designer, engineer, programmer, technical\nwriter or other person who contributed to the Font Software.\n\nPERMISSION & CONDITIONS\nPermission is hereby granted, free of charge, to any person obtaining\na copy of the Font Software, to use, study, copy, merge, embed, modify,\nredistribute, and sell modified and unmodified copies of the Font\nSoftware, subject to the following conditions:\n\n1) Neither the Font Software nor any of its individual components,\nin Original or Modified Versions, may be sold by itself.\n\n2) Original or Modified Versions of the Font Software may be bundled,\nredistributed and/or sold with any software, provided that each copy\ncontains the above copyright notice and this license. These can be\nincluded either as stand-alone text files, human-readable headers or\nin the appropriate machine-readable metadata fields within text or\nbinary files as long as those fields can be easily viewed by the user.\n\n3) No Modified Version of the Font Software may use the Reserved Font\nName(s) unless explicit written permission is granted by the corresponding\nCopyright Holder. This restriction only applies to the primary font name as\npresented to the users.\n\n4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font\nSoftware shall not be used to promote, endorse or advertise any\nModified Version, except to acknowledge the contribution(s) of the\nCopyright Holder(s) and the Author(s) or with their explicit written\npermission.\n\n5) The Font Software, modified or unmodified, in part or in whole,\nmust be distributed entirely under this license, and must not be\ndistributed under any other license. The requirement for fonts to\nremain under this license does not apply to any document created\nusing the Font Software.\n\nTERMINATION\nThis license becomes null and void if any of the above conditions are\nnot met.\n\nDISCLAIMER\nTHE FONT SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND,\nEXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF\nMERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT\nOF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE\nCOPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,\nINCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL\nDAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING\nFROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM\nOTHER DEALINGS IN THE FONT SOFTWARE."

const SPEED := 38.0  # Pixel pro Sekunde beim Durchlaufen

var scroll: ScrollContainer
var col: VBoxContainer
var close_b: Button
var hint: Label
var _auto := true
var _pause_t := 0.0
var _pos := 0.0
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.026, 0.022, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	col = UI.vbox(6)
	col.custom_minimum_size.x = 600
	center.add_child(col)
	_build()
	close_b = UI.btn("Schließen", _close)
	close_b.custom_minimum_size.x = 140
	add_child(close_b)
	hint = UI.lbl("Scrollen: Mausrad · Pfeiltasten · rechter Stick    Schließen: B · Esc", "Note")
	hint.add_theme_color_override("font_color", Color("#857b6a"))
	add_child(hint)

func _gap(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	col.add_child(c)

func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 600
	return l

func _build() -> void:
	# Platz, damit der Abspann von unten ins Bild läuft
	_gap(560)
	var lg := UI.logo(120)
	lg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(lg)
	var by := _center(UI.lbl("EIN SPIEL VON NEBELWAND", "H3"))
	by.add_theme_color_override("font_color", Data.C_ACC)
	col.add_child(by)
	var neb := TextureRect.new()
	neb.texture = load("res://assets/textures/nebelwand.webp")
	neb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	neb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	neb.custom_minimum_size = Vector2(150, 150)
	neb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(neb)
	col.add_child(_center(UI.lbl("Version " + Data.VERSION, "Note")))
	_gap(60)
	for s in SECTIONS:
		var h := _center(UI.lbl(s[0], "H3"))
		h.add_theme_color_override("font_color", Data.C_ACC)
		col.add_child(h)
		for i in s[1].size():
			var l := _center(UI.lbl(s[1][i], "Big" if i == 0 else "Note"))
			col.add_child(l)
		_gap(44)
	_gap(40)
	var thx := _center(UI.lbl("DANKE FÜRS SPIELEN!", "Big"))
	thx.add_theme_font_size_override("font_size", 34)
	thx.add_theme_color_override("font_color", Data.C_ACC)
	col.add_child(thx)
	col.add_child(_center(UI.lbl("© 2026 Nebelwand", "Note")))
	_gap(220)
	# ---- Lizenztexte ----
	var lt := _center(UI.lbl("LIZENZEN", "H3"))
	lt.add_theme_color_override("font_color", Data.C_ACC)
	col.add_child(lt)
	_gap(10)
	_small("MIT-Lizenz", true)
	for m in MIT_HOLDERS:
		_small(m)
	_small(MIT_TEXT)
	_gap(24)
	_small("SIL Open Font License 1.1 (Schriften)", true)
	for o in OFL_HOLDERS:
		_small(o)
	_small(OFL_TEXT)
	_gap(24)
	_small("CC0 1.0 (Quaternius, Poly Haven): gemeinfrei, keine Bedingungen – https://creativecommons.org/publicdomain/zero/1.0/", true)
	_gap(24)
	_small("Godot Engine – Lizenztext", true)
	_small(Engine.get_license_text())
	_gap(16)
	_small("Godot Engine – enthaltene Fremdbibliotheken", true)
	var names := []
	for c in Engine.get_copyright_info():
		names.append(str(c.get("name", "")))
	_small(" · ".join(names))
	_small("Die Lizenzen dieser Bibliotheken sind in der Godot Engine hinterlegt und unter godotengine.org/license nachzulesen.")
	_gap(360)

func _small(t: String, head := false) -> void:
	var l := UI.lbl(t, "Note", true)
	l.custom_minimum_size.x = 600
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if head else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", 13 if head else 11)
	if head:
		l.add_theme_color_override("font_color", Data.C_INK)
	col.add_child(l)

func open() -> void:
	_pos = 0.0
	_t = 0.0
	_auto = true
	_pause_t = 0.0
	modulate.a = 0.0
	visible = true
	scroll.scroll_vertical = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	get_viewport().gui_release_focus()
	if Sfx.pad_on:
		close_b.grab_focus.call_deferred()

func _close() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func():
		visible = false
		closed.emit())

func _manual(dy: float) -> void:
	_auto = false
	_pause_t = 4.0
	_pos = clampf(_pos + dy, 0.0, float(scroll.get_v_scroll_bar().max_value))
	scroll.scroll_vertical = int(_pos)

func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	var s := size
	close_b.position = Vector2(s.x - close_b.size.x - 18, 14)
	hint.position = Vector2(18, s.y - 30)
	if not _auto:
		_pause_t -= dt
		if _pause_t <= 0:
			_auto = true
	if _auto and _t > 1.0:
		_pos += SPEED * dt
	# rechter Stick / Steuerkreuz
	if Sfx.pad_dev >= 0:
		var ry := Input.get_joy_axis(Sfx.pad_dev, JOY_AXIS_RIGHT_Y)
		if absf(ry) > 0.2:
			_manual(ry * 900.0 * dt)
	var mx := float(scroll.get_v_scroll_bar().max_value) - scroll.size.y
	_pos = clampf(_pos, 0.0, maxf(mx, 0.0))
	scroll.scroll_vertical = int(_pos)

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_manual(60)
			get_viewport().set_input_as_handled()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_manual(-60)
			get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_DOWN, KEY_S, KEY_PAGEDOWN:
				_manual(120 if e.keycode != KEY_PAGEDOWN else 500)
			KEY_UP, KEY_W, KEY_PAGEUP:
				_manual(-120 if e.keycode != KEY_PAGEUP else -500)
			KEY_ESCAPE, KEY_BACKSPACE:
				_close()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_DOWN:
				_manual(120)
			JOY_BUTTON_DPAD_UP:
				_manual(-120)
			JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK:
				_close()
			_:
				return
		get_viewport().set_input_as_handled()
