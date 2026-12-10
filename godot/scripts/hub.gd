extends Control
## Die Basis in Tiefstadt: Raid-Auswahl, Werkstatt, Story, Protokoll, Einstellungen.

signal start_raid
signal open_story(i: int)

const TABS := ["raid", "werk", "waff", "ausr", "gesch", "log", "opt"]
const TAB_N := {"raid": "Raid", "werk": "Werkstatt", "waff": "Waffen", "ausr": "Ausrüstung", "gesch": "Story", "log": "Log", "opt": "Mehr"}

var cur_tab := "raid"
var col: VBoxContainer
var head_title: Label
var lvl_big: Label
var lvl_small: Label
var stash: HBoxContainer
var meta_l: Label
var pad_l: Label
var tabs_box: HBoxContainer
var scroll: ScrollContainer
var content: VBoxContainer
var startbar: Button
var pad_diag: RichTextLabel
var del_arm := false
var _diag_t := 0.0
var _bg_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	refresh()

func _draw() -> void:
	# Abdunkeln über dem 3D-Hintergrund, Mitte heller, Ränder dunkel
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.043, 0.035, 0.5))
	var bands := 12
	for i in bands:
		var k := float(i) / bands
		var w := s.x * 0.18 * (1.0 - k)
		var a := 0.06
		draw_rect(Rect2(0, 0, w, s.y), Color(0.03, 0.025, 0.02, a))
		draw_rect(Rect2(s.x - w, 0, w, s.y), Color(0.03, 0.025, 0.02, a))
		draw_rect(Rect2(0, s.y - s.y * 0.25 * (1.0 - k), s.x, s.y * 0.25 * (1.0 - k)), Color(0.03, 0.025, 0.02, a))

func _build() -> void:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	add_child(m)
	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(center)
	col = UI.vbox(6)
	col.custom_minimum_size.x = 0
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(col)
	# Kopf: eine schlanke Zeile (Emblem, Titel, Lager, Läuferstufe)
	var hd := UI.hbox(10)
	col.add_child(hd)
	hd.add_child(UI.emblem(34))
	var tv := UI.vbox(-2)
	head_title = UI.lbl("SCHROTTLÄUFER", "H1")
	head_title.add_theme_font_size_override("font_size", 26)
	head_title.add_theme_color_override("font_shadow_color", Color(0.91, 0.64, 0.23, 0.25))
	head_title.add_theme_constant_override("shadow_outline_size", 6)
	tv.add_child(head_title)
	var sh := UI.hbox(8)
	sh.add_child(UI.lbl("T I E F S T A D T", "Sub"))
	meta_l = UI.lbl("", "Note")
	meta_l.add_theme_font_size_override("font_size", 10)
	sh.add_child(meta_l)
	tv.add_child(sh)
	hd.add_child(tv)
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(spc)
	stash = UI.hbox(5)
	stash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(stash)
	var lp := PanelContainer.new()
	lp.theme_type_variation = "Chip"
	lp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lh := UI.hbox(7)
	lp.add_child(lh)
	lvl_big = UI.lbl("1", "Big")
	lvl_big.add_theme_font_size_override("font_size", 22)
	lvl_big.add_theme_color_override("font_color", Data.C_ACC)
	lh.add_child(lvl_big)
	var lv := UI.vbox(-3)
	var lt := UI.lbl("Läuferstufe", "H3")
	lt.add_theme_font_size_override("font_size", 13)
	lv.add_child(lt)
	lvl_small = UI.lbl("", "Note")
	lvl_small.add_theme_font_size_override("font_size", 10)
	lv.add_child(lvl_small)
	lh.add_child(lv)
	hd.add_child(lp)
	pad_l = UI.lbl("", "Note")
	# Reiter, rechts Version
	var tp := PanelContainer.new()
	tp.theme_type_variation = "Chip"
	var trow := UI.hbox(6)
	tp.add_child(trow)
	tabs_box = UI.hbox(2)
	tabs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(tabs_box)
	var ver := UI.lbl("v" + Data.VERSION, "Note")
	ver.add_theme_font_size_override("font_size", 10)
	ver.modulate.a = 0.6
	ver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(ver)
	col.add_child(tp)
	# Inhalt
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	content = UI.vbox(8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	startbar = UI.btn("RAID STARTEN", func(): start_raid.emit(), "Go", "go")
	startbar.custom_minimum_size.y = 46
	col.add_child(startbar)

func _process(dt: float) -> void:
	var w := minf(size.x - 20, 1180.0)
	if absf(col.custom_minimum_size.x - w) > 1:
		col.custom_minimum_size.x = w
	_diag_t -= dt
	if _diag_t <= 0 and pad_diag and is_instance_valid(pad_diag) and is_visible_in_tree():
		_diag_t = 0.2
		pad_diag.text = _diag_text()
	pad_l.text = "🎮 LB/RB wechselt den Bereich" if Sfx.pad_on else ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

# ---------- Aktualisieren ----------
func refresh(keep_focus := true) -> void:
	var fk := ""
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if keep_focus and f and f.has_meta("key") and is_ancestor_of(f):
		fk = f.get_meta("key")
	var S := Data.S
	var L := Data.r_lvl()
	var hp: int = 100 + S.lv.panzer * 25 + (L - 1) * Data.LV_HP
	var st: int = 100 + (L - 1) * Data.LV_ST
	lvl_big.text = str(L)
	lvl_small.text = "%d Leben · %d Ausdauer" % [hp, st]
	for c in stash.get_children():
		c.queue_free()
	for k in Data.MAT:
		_mini_chip(stash, str(S.mat[k]), Data.MN[k])
	_mini_chip(stash, str(S.cr), "Credits")
	meta_l.text = ("%d von %d Raids überlebt" % [S.ok, S.raids]) if S.raids else "Noch kein Raid gelaufen"
	for c in tabs_box.get_children():
		c.queue_free()
	if Sfx.pad_on:
		tabs_box.add_child(UI.lbl(" LB ", "Note"))
	for t in TABS:
		var b := UI.btn(TAB_N[t], _tab.bind(t, false), "TabOn" if t == cur_tab else "Tab", "tab_" + t)
		b.custom_minimum_size.y = 32
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		tabs_box.add_child(b)
	if Sfx.pad_on:
		tabs_box.add_child(UI.lbl(" RB ", "Note"))
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	pad_diag = null
	match cur_tab:
		"raid": _raid_tab()
		"werk": _werk_tab()
		"waff": _waff_tab()
		"ausr": _ausr_tab()
		"gesch": _story_tab()
		"log": _log_tab()
		"opt": _opt_tab()
	startbar.visible = cur_tab == "raid"
	startbar.text = "RAID STARTEN  ·  " + Data.MAPS[S.map].n
	if fk != "":
		_refocus.call_deferred(fk)

## kleine Lager-Anzeige: Zahl und Name in einer Zeile
func _mini_chip(parent: Control, big: String, small: String) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = "Chip"
	var h := UI.hbox(5)
	p.add_child(h)
	var b := UI.lbl(big, "Big")
	b.add_theme_font_size_override("font_size", 17)
	h.add_child(b)
	var l := UI.lbl(small, "Note")
	l.add_theme_font_size_override("font_size", 11)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	parent.add_child(p)

## Inhalt in n gleich breite Spalten teilen (damit alles auf eine Seite passt)
func _cols(n: int) -> Array:
	var hb := UI.hbox(8)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(hb)
	var out := []
	for i in n:
		var v := UI.vbox(8)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(v)
		out.append(v)
	return out

## Karte im kompakten Stil
func _card(parent: Control, title: String) -> VBoxContainer:
	var v := UI.card(parent, title, "CardS")
	v.add_theme_constant_override("separation", 4)
	return v

## kleiner Knopf für Listenzeilen
func _sbtn(text: String, cb: Callable, variation := "", key := "") -> Button:
	var b := UI.btn(text, cb, variation, key)
	b.custom_minimum_size.y = 30
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func _refocus(key: String) -> void:
	var l := buttons()
	for b in l:
		if b.get_meta("key", "") == key:
			b.grab_focus()
			return
	if l.size():
		l[0].grab_focus()

func buttons() -> Array:
	var out := []
	_collect(content, out)
	if startbar.visible:
		out.append(startbar)
	return out

func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and not c.disabled and c.visible and not c.is_queued_for_deletion():
			out.append(c)
		_collect(c, out)

func focus_first() -> void:
	var l := buttons()
	if l.size():
		l[0].grab_focus()

func _tab(t: String, focus: bool) -> void:
	cur_tab = t
	scroll.scroll_vertical = 0
	refresh(false)
	if focus:
		focus_first.call_deferred()

func switch_tab(d: int) -> void:
	var i := (TABS.find(cur_tab) + d + TABS.size()) % TABS.size()
	_tab(TABS[i], true)

func _act() -> void:
	Data.save()
	refresh()

# ---------- Reiter: Raid ----------
func _raid_tab() -> void:
	var cs := _cols(2)
	for i in Data.MAPS.size():
		var m: Dictionary = Data.MAPS[i]
		var o := Data.map_open(i)
		var sel: bool = Data.S.map == i
		var colv: VBoxContainer = cs[0] if i < (Data.MAPS.size() + 1) / 2 else cs[1]
		if colv.get_child_count() == 0:
			var c := _card(colv, "Gebiet wählen" if colv == cs[0] else "Weitere Gebiete")
			if colv == cs[0]:
				c.add_child(UI.lbl("Neue Gebiete schaltest du mit Story-Kapiteln frei.", "Note"))
		var v: VBoxContainer = colv.get_child(0).get_child(0)
		if v.get_child_count() > 2:
			v.add_child(UI.sep())
		var row := UI.hbox(10)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var th := UI.hbox(8)
		th.add_child(UI.lbl(m.n if o else "Gesperrtes Gebiet", "H3"))
		th.add_child(UI.pips(5, m.diff, Data.C_ACC, 8, 8))
		tv.add_child(th)
		var need: int = Data.STORY[i].need
		var d: String = (m.d + ((" Beute ×%s" % str(m.loot).replace(".", ",")) if m.loot > 1 else "")) if o else ("🔒 ab %d Raid%s" % [need, "" if need == 1 else "s"])
		var dl := UI.lbl(d, "Note", true)
		dl.add_theme_font_size_override("font_size", 11)
		tv.add_child(dl)
		row.add_child(tv)
		var b := _sbtn(("Gewählt ✓" if sel else "Wählen") if o else "🔒", _pick_map.bind(i), "Ziel" if sel else "", "map%d" % i)
		b.disabled = not o
		row.add_child(b)
		v.add_child(row)

func _pick_map(i: int) -> void:
	if Data.map_open(i):
		Data.S.map = i
	_act()

# ---------- Reiter: Werkstatt ----------
func _cost_txt(c: Dictionary) -> String:
	var parts := []
	for k in Data.MAT:
		if c[k]:
			var ok: bool = Data.S.mat[k] >= c[k]
			parts.append("[color=%s]%d/%d[/color] %s" % ["#3fd0b8" if ok else "#ff5a4d", Data.S.mat[k], c[k], Data.MN[k]])
	return "[color=#a89f8c]" + " · ".join(parts) + "[/color]"

func _werk_tab() -> void:
	var S := Data.S
	var cs := _cols(2)
	var v := _card(cs[0], "Werkbank")
	var first := true
	for u in Data.UPG:
		var l: int = S.lv[u.id]
		var c := Data.cost(l)
		var mx := l >= Data.MAX
		if not first:
			v.add_child(UI.sep())
		first = false
		var row := UI.hbox(8)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var th := UI.hbox(8)
		th.add_child(UI.lbl(u.n, "H3"))
		th.add_child(UI.pips(Data.MAX, l, Data.C_ACC, 10, 5))
		tv.add_child(th)
		tv.add_child(UI.lbl(u.d, "Note"))
		tv.add_child(UI.rich("[color=#a89f8c]Maximal ausgebaut[/color]" if mx else _cost_txt(c), 12))
		row.add_child(tv)
		if not mx:
			var z: bool = S.ziel == u.id
			row.add_child(_sbtn("Ziel ✓" if z else "Als Ziel", _ziel.bind(u.id), "Ziel" if z else "", "z_" + u.id))
			var bb := _sbtn("Bauen", _build_upg.bind(u.id), "Pri", "b_" + u.id)
			bb.disabled = not Data.can_pay(c)
			row.add_child(bb)
		v.add_child(row)
	# Händler
	var h := _card(cs[1], "Händler")
	h.add_child(UI.lbl("Tausch 3 : 1.", "Note"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for pr in [["s", "e"], ["s", "k"], ["e", "s"], ["e", "k"], ["k", "s"], ["k", "e"]]:
		var b := _sbtn("3 %s → 1 %s" % [Data.MN[pr[0]], Data.MN[pr[1]]], _trade.bind(pr[0], pr[1]), "", "t" + pr[0] + pr[1])
		b.disabled = S.mat[pr[0]] < 3
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	h.add_child(g)
	h.add_child(UI.sep())
	h.add_child(UI.lbl("Notluken-Schlüssel", "H3"))
	h.add_child(UI.lbl("Öffnet die Notluke sofort.", "Note"))
	var kb := _sbtn(("Im Gepäck: %d · weiteren kaufen: 120 Credits" % S.key) if S.key else "Schlüssel kaufen · 120 Credits", _buy_key, "", "keyBtn")
	kb.disabled = S.cr < 120
	h.add_child(kb)

func _waff_tab() -> void:
	var S := Data.S
	var list := []
	for id in Data.WP_ORDER:
		# Startgewehr nur, solange man es hat; das Sturmgewehr ersetzt es
		if id == "rf" and not S.own.has(id):
			continue
		list.append(id)
	var cs := _cols(2)
	var half := (list.size() + 1) / 2
	var cards := [_card(cs[0], "Waffen"), _card(cs[1], "Weitere Waffen")]
	cards[0].add_child(UI.lbl("Zwei Waffen mitnehmen, im Raid mit Y wechseln.", "Note"))
	for n in list.size():
		var id: String = list[n]
		var w: VBoxContainer = cards[0] if n < half else cards[1]
		var wp: Dictionary = Data.WP[id]
		var own: bool = S.own.has(id)
		if w.get_child_count() > (2 if w == cards[0] else 1):
			w.add_child(UI.sep())
		var row := UI.hbox(8)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UI.lbl(wp.n, "H3"))
		var dl := UI.lbl(wp.d, "Note", true)
		dl.add_theme_font_size_override("font_size", 11)
		tv.add_child(dl)
		if own:
			var il := UI.lbl("Schaden %d%s · %s · Magazin %d · %s" % [wp.dmg, (" × %d" % wp.pel) if wp.pel > 1 else "", "Einzelschuss" if wp.get("semi", false) else "%d Schuss/min" % round(60.0 / wp.rate), wp.mag, Data.AM_N[wp.get("am", "n")]], "Note", true)
			il.add_theme_font_size_override("font_size", 11)
			tv.add_child(il)
		else:
			tv.add_child(UI.rich("[color=#a89f8c]Braucht %s ·[/color] %s" % [Data.AM_N[wp.get("am", "n")], _cost_txt(wp.cost)], 12))
		row.add_child(tv)
		if own:
			for i in 2:
				var on: bool = S.load[i] == id
				row.add_child(_sbtn("Slot %d%s" % [i + 1, " ✓" if on else ""], _slot.bind(i, id), "Ziel" if on else "", "ws%d%s" % [i, id]))
		else:
			var b := _sbtn("Herstellen", _make_wp.bind(id), "Pri", "wm" + id)
			b.disabled = not Data.can_pay(wp.cost)
			row.add_child(b)
		w.add_child(row)

func _ziel(id: String) -> void:
	Data.S.ziel = id
	_act()

func _build_upg(id: String) -> void:
	var S := Data.S
	var c := Data.cost(S.lv[id])
	if Data.can_pay(c):
		Data.pay(c)
		S.lv[id] += 1
		Sfx.play("loot")
		if S.ziel == id and S.lv[id] >= Data.MAX:
			for u in Data.UPG:
				if S.lv[u.id] < Data.MAX:
					S.ziel = u.id
					break
	_act()

func _slot(i: int, id: String) -> void:
	var S := Data.S
	if S.load[1 - i] == id:
		S.load[1 - i] = S.load[i]
	S.load[i] = id
	if S.load[0] == null:
		S.load[0] = S.load[1]
		S.load[1] = null
	Sfx.play("swap")
	_act()

func _make_wp(id: String) -> void:
	var S := Data.S
	var c = Data.WP[id].cost
	if Data.can_pay(c):
		Data.pay(c)
		if id == "ar" and S.own.has("rf"):
			# Sturmgewehr ersetzt das Startgewehr
			S.own[S.own.find("rf")] = "ar"
			for i in 2:
				if S.load[i] == "rf":
					S.load[i] = "ar"
		else:
			S.own.append(id)
			if S.load[1] == null:
				S.load[1] = id
		Sfx.play("loot")
	_act()

func _trade(a: String, b: String) -> void:
	if Data.S.mat[a] >= 3:
		Data.S.mat[a] -= 3
		Data.S.mat[b] += 1
	_act()

# ---------- Reiter: Ausrüstung ----------
func _ausr_tab() -> void:
	var S := Data.S
	var lv: int = clampi(int(S.get("ausr", 0)), 0, Data.AUSR.size() - 1)
	var A: Dictionary = Data.AUSR[lv]
	var cs := _cols(2)
	var v := _card(cs[0], "Ausrüstung")
	var th := UI.hbox(8)
	th.add_child(UI.lbl("Munitionsgurt & Sanitasche", "H3"))
	th.add_child(UI.pips(Data.AUSR.size() - 1, lv, Data.C_ACC, 14, 6))
	v.add_child(th)
	v.add_child(UI.lbl("Stufe %d von %d · so viel nimmst du in jeden Raid mit:" % [lv, Data.AUSR.size() - 1], "Note"))
	var big := UI.hbox(6)
	_mini_chip(big, str(A.ammo), "Patronen")
	_mini_chip(big, str(A.sp), "Sondermunition")
	_mini_chip(big, str(A.med), "Verband" if A.med == 1 else "Verbände")
	v.add_child(big)
	v.add_child(UI.sep())
	if lv < Data.AUSR.size() - 1:
		var nx: Dictionary = Data.AUSR[lv + 1]
		v.add_child(UI.lbl("Nächste Stufe %d: %d Patronen · %d Sondermunition · %d %s" % [lv + 1, nx.ammo, nx.sp, nx.med, "Verband" if nx.med == 1 else "Verbände"], "Note", true))
		var row := UI.hbox(8)
		var ct := UI.rich(_cost_txt(nx.cost), 12)
		row.add_child(ct)
		var ab := _sbtn("Ausbauen", _build_ausr, "Pri", "b_ausr")
		ab.disabled = not Data.can_pay(nx.cost)
		row.add_child(ab)
		v.add_child(row)
	else:
		v.add_child(UI.rich("[color=#a89f8c]Maximal ausgebaut[/color]", 12))
	var nl := UI.lbl("Patronen: Start- und Sturmgewehr. Sondermunition: MP, Schrotflinte, Präzisionsgewehr. Geladene Magazine zählen mit. Kisten füllen nach, aber nie über die Grenze.", "Note", true)
	nl.add_theme_font_size_override("font_size", 11)
	v.add_child(nl)
	# Übersicht aller Stufen
	var t := _card(cs[1], "Alle Stufen")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 3)
	for hdr in ["Stufe", "Patronen", "Sondermun.", "Verbände"]:
		var l := UI.lbl(hdr, "H3")
		l.add_theme_font_size_override("font_size", 13)
		g.add_child(l)
	for i in Data.AUSR.size():
		var a: Dictionary = Data.AUSR[i]
		var vals := [str(i), str(a.ammo), str(a.sp), str(a.med)]
		for k in vals.size():
			var l := UI.lbl(vals[k] + ("  ◀ jetzt" if i == lv and k == 0 else ""), "Note")
			if i == lv:
				l.add_theme_color_override("font_color", Data.C_ACC)
			elif i < lv:
				l.add_theme_color_override("font_color", Data.C_INK)
			g.add_child(l)
	t.add_child(g)

func _build_ausr() -> void:
	var S := Data.S
	var lv: int = clampi(int(S.get("ausr", 0)), 0, Data.AUSR.size() - 1)
	if lv >= Data.AUSR.size() - 1:
		return
	var c: Dictionary = Data.AUSR[lv + 1].cost
	if Data.can_pay(c):
		Data.pay(c)
		S.ausr = lv + 1
		Sfx.play("loot")
	_act()

func _buy_key() -> void:
	if Data.S.cr >= 120:
		Data.S.cr -= 120
		Data.S.key += 1
	_act()

# ---------- Reiter: Story ----------
func _story_tab() -> void:
	var S := Data.S
	var cs := _cols(2)
	var v := _card(cs[0], "Die Geschichte der Läufer")
	var v2 := _card(cs[1], "Weitere Kapitel")
	var nx = null
	for c in Data.STORY:
		if c.need > S.ok:
			nx = c
			break
	var prog := "Stufe [b][color=#f2c46b]%d[/color][/b]/%d · %d erfolgreiche Raids" % [Data.r_lvl(), Data.max_lvl(), S.ok]
	prog += (" · nächstes Kapitel noch [b][color=#f2c46b]%d[/color][/b]" % (nx.need - S.ok)) if nx else " · alles frei"
	prog += "\n[color=#a89f8c]Jedes Kapitel: +%d Leben, +%d Ausdauer[/color]" % [Data.LV_HP, Data.LV_ST]
	v.add_child(UI.rich(prog, 12))
	var half := (Data.STORY.size() + 1) / 2
	for i in Data.STORY.size():
		var c: Dictionary = Data.STORY[i]
		var w: VBoxContainer = v if i < half else v2
		var open: bool = S.ok >= c.need
		var nw: bool = open and not S.seen.has(i)
		if w == v or w.get_child_count() > 1:
			w.add_child(UI.sep())
		var row := UI.hbox(8)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UI.lbl("Kapitel %d · %s%s" % [i + 1, c.t if open else "???", "  · NEU" if nw else ""], "H3"))
		var st := 1
		for q in Data.STORY:
			if q.need > 0 and q.need <= c.need:
				st += 1
		var info: String = ("Gebiet: " + Data.MAPS[i].n) if open else ("🔒 ab %d Raid%s" % [c.need, "s" if c.need > 1 else ""])
		if c.need:
			info += " · Stufe %d" % st
		tv.add_child(UI.lbl(info, "Note"))
		row.add_child(tv)
		var b := _sbtn("Lesen" if open else "🔒", func(): open_story.emit(i), "Pri" if open else "", "ch%d" % i)
		b.disabled = not open
		row.add_child(b)
		w.add_child(row)

# ---------- Reiter: Log ----------
func _fmt_t(t: int) -> String:
	return "%d:%02d" % [t / 60, t % 60]

func _log_tab() -> void:
	var S := Data.S
	var L: Array = S.log
	var ok := L.filter(func(x): return x.get("ok", false))
	var sum := UI.hbox(6)
	var val := 0
	for x in ok:
		val += int(x.v)
	var kills := 0
	for x in L:
		kills += int(x.get("kills", 0))
	_mini_chip(sum, str(L.size()), "Raids")
	_mini_chip(sum, ("%d %%" % round(ok.size() * 100.0 / L.size())) if L.size() else "–", "überlebt")
	_mini_chip(sum, str(val), "Wert gesichert")
	_mini_chip(sum, str(kills), "Ernter zerstört")
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum.add_child(sp)
	var db := _sbtn("Wirklich löschen? Nochmal drücken" if del_arm else "Protokoll löschen", _del_log, "", "logDel")
	db.disabled = L.is_empty()
	sum.add_child(db)
	content.add_child(sum)
	var cs := _cols(2)
	if L.is_empty():
		var e := _card(cs[0], "Raid-Protokoll")
		e.add_child(UI.lbl("Noch keine Raids aufgezeichnet. Ab dem nächsten Raid erscheint hier jeder Lauf.", "Note", true))
		return
	# die neuesten sechs Läufe, in zwei Spalten
	var shown := L.slice(0, mini(6, L.size()))
	var cards := [_card(cs[0], "Letzte Raids"), _card(cs[1], "Davor" if shown.size() > 3 else "")]
	var bias: int = Time.get_time_zone_from_system().get("bias", 0) * 60
	for n in shown.size():
		var x: Dictionary = shown[n]
		var v: VBoxContainer = cards[0] if n < 3 else cards[1]
		if v.get_child_count() > 1:
			v.add_child(UI.sep())
		var row := UI.hbox(8)
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(6, 34)
		var why: String = str(x.get("why", ""))
		bar.color = Data.C_S4 if x.get("ok", false) else (Data.C_S3 if why == "Aufgegeben" else Data.C_S1)
		row.add_child(bar)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ttl: String = why if why != "" else "Verloren"
		if x.get("ok", false):
			ttl = "Entkommen"
			if x.get("exit"):
				ttl += " · " + ("Notluke" if x.exit == "Luke" else "Aufzug " + str(x.exit))
		tv.add_child(UI.lbl(ttl, "H3"))
		var d := Time.get_datetime_dict_from_unix_time(int(x.get("at", 0)) + bias)
		var wn := []
		for id in x.get("ws", []):
			wn.append(Data.WP[id].n.split(" ")[0] if Data.WP.has(id) else str(id))
		var heals: int = int(x.get("heals", 0))
		var l1 := UI.lbl("%s%02d.%02d. %02d:%02d · %s min · %d Ernter%s · %d Verb%s · %s" % [
			(str(x.map) + " · ") if x.get("map") else "", d.day, d.month, d.hour, d.minute, _fmt_t(int(x.get("t", 0))), int(x.get("kills", 0)),
			(" · %d Läufer" % x.pk) if x.get("pk") else "", heals, "and" if heals == 1 else "ände", " + ".join(wn)], "Note", true)
		l1.add_theme_font_size_override("font_size", 11)
		tv.add_child(l1)
		var lo: Dictionary = x.get("loot", {"s": 0, "e": 0, "k": 0})
		var l2 := UI.lbl("%d Schrott · %d Elektronik · %d Kern%s" % [lo.s, lo.e, lo.k, "" if x.get("ok", false) else " (verloren)"], "Note")
		l2.add_theme_font_size_override("font_size", 11)
		tv.add_child(l2)
		row.add_child(tv)
		var big := UI.lbl(str(x.v) if x.get("ok", false) else "0", "Big")
		big.add_theme_font_size_override("font_size", 20)
		big.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not x.get("ok", false):
			big.add_theme_color_override("font_color", Data.C_MUTE)
		row.add_child(big)
		v.add_child(row)

func _del_log() -> void:
	if del_arm:
		Data.S.log = []
		del_arm = false
	else:
		del_arm = true
		get_tree().create_timer(3.0).timeout.connect(func():
			if del_arm:
				del_arm = false
				refresh())
	_act()

# ---------- Reiter: Mehr ----------
func _opt_tab() -> void:
	var S := Data.S
	var cs := _cols(3)
	var v := _card(cs[0], "Einstellungen")
	v.add_child(UI.lbl("Grafik Hoch = schöner, Mittel = flüssiger.", "Note"))
	var items := [
		["qBtn", "Grafik: %s" % ("Hoch" if Data.quality() == "hoch" else "Mittel")],
		["sndBtn", "Ton: " + ("An" if S.snd else "Aus")],
		["musBtn", "Menümusik: " + ("Aus" if S.mus == false else "An")],
		["voxBtn", "Sprachausgabe: " + ("Aus" if S.voice == false else "An") + ("" if Sfx.tts_ok() else " (–)")],
		["aaBtn", "Zielhilfe: " + {"aus": "Aus", "normal": "Normal", "stark": "Stark"}[Data.aim_assist()]],
		["afBtn", "Auto-Feuer (Touch): " + ("Aus" if S.af == false else "An")],
		["tsBtn", "Touch-Tempo: " + {"langsam": "Langsam", "normal": "Normal", "schnell": "Schnell"}[S.get("ts", "normal")]],
		["rbBtn", "Vibration: " + {"aus": "Aus", "normal": "Normal", "stark": "Stark"}[S.get("rb", "normal")]],
		["rbTest", "Vibration testen"],
	]
	for it in items:
		var b := _sbtn(it[1], _opt.bind(it[0]), "", it[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(b)
	var c := _card(cs[1], "Controller")
	pad_diag = UI.rich(_diag_text(), 12)
	c.add_child(pad_diag)
	var cl := UI.lbl("Bei mehreren Controllern wird automatisch der genommen, an dem du gerade drückst.", "Note", true)
	cl.add_theme_font_size_override("font_size", 11)
	c.add_child(cl)
	var a := _card(cs[1], "Über das Spiel")
	a.add_child(UI.lbl("Schrottläufer · ein Spiel von Nebelwand", "Note"))
	var vl := UI.lbl("Version " + Data.VERSION, "Big")
	vl.add_theme_color_override("font_color", Data.C_S3)
	vl.add_theme_font_size_override("font_size", 16)
	a.add_child(vl)
	var r := _card(cs[2], "Anleitung")
	var rules := [
		["Ziel", "Kisten plündern und über einen Ausgang entkommen."],
		["Ausgänge", "A offen · B nach 75 s · C braucht Strom · Notluke braucht Schlüssel."],
		["Verstecken", "Geduckt im Busch fast unsichtbar. Blau ruhig, Gelb misstrauisch, Rot Jagd."],
		["Treffer", "Roter Bogen zeigt, woher geschossen wird."],
		["Läufer", "Grün ✓ hilft, Rot ✖ greift an."],
		["Controller", "L3 Sprint · R3 Ducken · A Springen · LT Zielen · RT/RB Feuer · LT+RB Markieren · X Laden · Y Waffe · B Verband · Start Pause · LB/RB Menü"],
		["Touch", "Links laufen · rechts umsehen · Auto-Feuer auf erfasste Ziele · Rand rechts: ✚ ⇄ ⤓ ⤒"],
		["PC", "WASD · Maus · Shift Sprint · Leertaste Springen · F Markieren · C Ducken · R Laden · 1/2 Waffe · H Verband · P Pause"],
	]
	var t := ""
	for x in rules:
		t += "• [b]%s:[/b] [color=#a89f8c]%s[/color]\n" % x
	r.add_child(UI.rich(t.strip_edges(), 11))

func _opt(id: String) -> void:
	var S := Data.S
	match id:
		"qBtn": S.q = "mittel" if Data.quality() == "hoch" else "hoch"
		"sndBtn":
			S.snd = not S.snd
			Sfx.apply_sound()
			if S.snd:
				Sfx.music_start()
			else:
				Sfx.music_stop()
		"musBtn":
			S.mus = S.mus == false
			if S.mus:
				Sfx.music_start()
			else:
				Sfx.music_stop()
		"voxBtn":
			S.voice = S.voice == false
			Sfx.hush()
		"aaBtn": S.aa = {"aus": "normal", "normal": "stark", "stark": "aus"}[Data.aim_assist()]
		"afBtn": S.af = S.af == false
		"tsBtn": S.ts = {"langsam": "normal", "normal": "schnell", "schnell": "langsam"}[S.get("ts", "normal")]
		"rbBtn":
			S.rb = {"aus": "normal", "normal": "stark", "stark": "aus"}[S.get("rb", "normal")]
			Sfx.rumble(0.4, 0.6, 250)
		"rbTest":
			if not Sfx.pad_on and not Data.touch_dev:
				toast_req.emit("Kein Controller erkannt")
				return
			Sfx.rumble(0.3, 0.8, 300)
			get_tree().create_timer(0.4).timeout.connect(func(): Sfx.rumble(0.0, 0.0, 10))
			get_tree().create_timer(0.9).timeout.connect(func(): Sfx.rumble(0.8, 0.2, 250))
			return
	_act()

signal toast_req(t: String)

const BN := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→", JOY_BUTTON_GUIDE: "Home"}

func _diag_text() -> String:
	var l := Input.get_connected_joypads()
	if l.is_empty():
		return "[b][color=#ffc21a]Kein Controller gefunden.[/color][/b]\nController verbinden und eine Taste drücken."
	var out := []
	for d in l:
		var on: bool = d == Sfx.pad_dev
		var pr := []
		for b in BN:
			if Input.is_joy_button_pressed(d, b):
				pr.append(BN[b])
		var lt := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT)
		var rt := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT)
		if lt > 0.3:
			pr.append("LT")
		if rt > 0.3:
			pr.append("RT")
		var ax := []
		for a in 4:
			ax.append("%.1f" % Input.get_joy_axis(d, a))
		out.append("[b][color=%s]%s[/color][/b] %s\n[color=#a89f8c]Layout: %s%s · Sticks %s[/color]" % [
			"#3db54a" if on else "#a89f8c", "✓ aktiv" if on else "○", Input.get_joy_name(d).left(60),
			"Standard" if Input.is_joy_known(d) else "unbekannt", (" · gedrückt: [b]%s[/b]" % " ".join(pr)) if pr.size() else "", " ".join(ax)])
	return "\n".join(out)
