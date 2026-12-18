extends Node
## Prüft: jeder Raider-Satz hat eine Aufnahme (Frau und Mann)
func _ready() -> void:
	var texte: Array = Data.SAY_F + Data.SAY_X + ["Hier, nimm den Verband!", "Nimm das, ich hab genug Schrott!", "Lauf weiter. Ohne mich."]
	for k in Data.LINES:
		texte += Data.LINES[k]
	var fehlt := 0
	for t in texte:
		for fem in [true, false]:
			var k: String = Sfx.voice_key(t, fem)
			if k == "" or Sfx.streams[k].get_length() < 0.3:
				print("FEHLT: ", t, " ", fem)
				fehlt += 1
	print("stimmen saetze=%d fehlt=%d ok=%s" % [texte.size(), fehlt, fehlt == 0])
	get_tree().quit()
