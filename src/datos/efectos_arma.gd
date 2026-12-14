class_name DatosEfectosArma
extends RefCounted

## V2-3: recetas de efectos (mismo formato que DatosArte.CATALOGO_EFECTOS; Efectos.disparar las busca aquí si no están
## allí) para módulos, legendarios, armas en el suelo, comerciante y consumibles. Colores HDR (> 1) para el glow.

const CATALOGO: Dictionary[StringName, Dictionary] = {
	# Módulos
	&"firmware_eco": {"particulas": &"chispas_cian", "fx": &"impacto", "fx_color": Color(0.4, 2.2, 2.4), "fx_escala": 0.8, "sonido": &"tajo", "tono": 1.35},
	&"firmware_fragmentacion": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color(2.4, 1.3, 0.5), "fx_escala": 0.55, "luz_color": Color("#ff9a3c"), "luz_escala": 1.3, "luz_dur": 0.14, "sonido": &"mina_explota", "tono": 1.4},
	&"firmware_iman": {"particulas": &"corrupcion", "fx": &"onda", "fx_color": Color(1.4, 0.8, 2.6), "fx_escala": 0.6, "sonido": &"invocar", "tono": 1.3},
	&"firmware_desfase": {"particulas": &"dash", "fx": &"teleport", "fx_color": Color(0.8, 2.6, 2.4), "fx_escala": 0.6, "sonido": &"teletransporte", "tono": 1.5},
	&"firmware_centinela": {"particulas": &"xp", "fx": &"onda", "fx_color": Color(1.6, 2.6, 0.6), "fx_escala": 0.5, "luz_color": Color("#b6ff3c"), "luz_escala": 1.2, "luz_dur": 0.2, "sonido": &"laser_carga", "tono": 1.2},
	&"firmware_parasito": {"particulas": &"curar", "fx": &"impacto", "fx_color": Color(2.6, 0.6, 1.4), "fx_escala": 0.6, "sonido": &"recoger_vida", "tono": 0.9},
	&"firmware_carga": {"particulas": &"critico", "fx": &"onda", "fx_color": Color(2.6, 2.1, 0.6), "fx_escala": 0.75, "luz_color": Color("#ffd23c"), "luz_escala": 1.6, "luz_energia": 1.5, "luz_dur": 0.16, "sonido": &"golpe_critico", "tono": 0.8, "sacudida": 1.6, "sacudida_dur": 0.1},
	&"firmware_minero": {"particulas": &"bits", "sonido": &"recoger_llave"},
	&"firmware_polaridad": {"particulas": &"fuego", "fx": &"onda", "fx_color": Color(2.4, 1.0, 0.6), "fx_escala": 0.45, "sonido": &"hielo", "tono": 1.2},
	# Legendarios (fanfarria visual propia)
	&"firmware_segfault": {"particulas": &"escombros", "fx": &"explosion", "fx_color": Color(2.8, 0.5, 0.8), "fx_escala": 0.7, "luz_color": Color("#ff3b5c"), "luz_escala": 1.6, "luz_dur": 0.2, "sonido": &"glitch", "tono": 0.8, "glitch": 0.12},
	&"firmware_fork_fantasma": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color(1.8, 1.6, 2.8), "fx_escala": 0.5, "sonido": &"habilidad_forkbomb", "tono": 1.6},
	&"firmware_kernel_panic": {"particulas": &"hielo", "fx": &"onda", "fx_color": Color(1.0, 2.0, 2.8), "fx_escala": 2.2, "luz_color": Color("#7dc8ff"), "luz_escala": 3.0, "luz_energia": 1.8, "luz_dur": 0.3, "sonido": &"jefe_fase", "tono": 1.3, "sacudida": 3.0, "sacudida_dur": 0.2, "onda": true, "glitch": 0.25, "aberracion": true},
	&"firmware_desbordamiento": {"particulas": &"rayo", "fx": &"rayo", "fx_color": Color(2.8, 1.8, 0.5), "fx_escala": 0.7, "sonido": &"rayo", "tono": 1.2},
	&"firmware_dia_cero": {"particulas": &"corrupcion", "fx": &"corrupcion", "fx_color": Color(1.6, 2.8, 0.6), "fx_escala": 0.7, "sonido": &"corrupcion", "tono": 1.3},
	&"firmware_ttl": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color(2.8, 1.0, 2.4), "fx_escala": 0.5, "luz_color": Color("#ff6bd5"), "luz_escala": 1.3, "luz_dur": 0.14, "sonido": &"mina_explota", "tono": 1.25},
	# Armas en el suelo: destello de caída por rareza (la legendaria con fanfarria).
	&"arma_cae_comun": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color(1.6, 1.7, 1.8), "fx_escala": 0.5, "sonido": &"arma_cae"},
	&"arma_cae_rara": {"particulas": &"chispas_cian", "fx": &"onda", "fx_color": Color(0.6, 1.2, 2.8), "fx_escala": 0.7, "luz_color": Color("#2a6bff"), "luz_escala": 1.6, "luz_dur": 0.22, "sonido": &"arma_cae"},
	&"arma_cae_epica": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color(1.6, 0.9, 2.8), "fx_escala": 0.9, "luz_color": Color("#8a4bff"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.26, "sonido": &"arma_cae", "tono": 0.9},
	&"arma_cae_legendaria": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color(2.8, 1.9, 0.5), "fx_escala": 1.4, "luz_color": Color("#ffb02e"), "luz_escala": 2.6, "luz_energia": 1.8, "luz_dur": 0.4, "sonido": &"arma_legendaria", "sacudida": 2.0, "sacudida_dur": 0.2, "onda": true, "vibracion": &"recompensa"},
	&"arma_equipar": {"particulas": &"chispas_cian", "fx": &"onda", "fx_color": Color(0.6, 2.4, 2.6), "fx_escala": 0.7, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_dur": 0.2, "sonido": &"arma_equipar", "pulso": Vector2(0.86, 1.2)},
	&"arma_desmontar": {"particulas": &"bits", "fx": &"impacto", "fx_color": Color(2.4, 2.2, 0.8), "fx_escala": 0.6, "sonido": &"recoger_bits"},
	# V2.2: cambio de ranura (corto y seco), armas de botín y cofres de arma.
	&"arma_cambiar": {"particulas": &"chispas_cian", "sonido": &"arma_equipar", "tono": 1.45, "pulso": Vector2(1.12, 0.9)},
	&"arma_cambiar_vacia": {"sonido": &"compra_denegada", "tono": 1.3},
	&"granada_lanza": {"sonido": &"disparo", "tono": 0.7},
	&"granada_explota": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color(2.8, 1.5, 0.5), "fx_escala": 0.9, "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.18, "sonido": &"explosion", "tono": 1.1, "sacudida": 2.2, "sacudida_dur": 0.12},
	&"dron_despliega": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color(0.6, 2.6, 1.8), "fx_escala": 0.5, "sonido": &"invocar", "tono": 1.4},
	&"dron_dispara": {"sonido": &"disparo", "tono": 1.6},
	&"riel_carga": {"particulas": &"chispas_cian", "sonido": &"laser_carga", "tono": 1.1},
	&"riel_dispara": {"particulas": &"rayo", "fx": &"onda", "fx_color": Color(0.8, 2.2, 2.8), "fx_escala": 0.6, "luz_color": Color("#29f0ff"), "luz_escala": 2.2, "luz_energia": 1.7, "luz_dur": 0.16, "sonido": &"laser_dispara", "tono": 0.6, "hit_stop": 30.0},
	&"cofre_arma_abrir": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color(1.8, 1.8, 2.2), "fx_escala": 0.8, "sonido": &"cofre_abre"},
	&"arma_suelo_destello": {"particulas": &"nivel", "luz_color": Color("#ffb02e"), "luz_escala": 1.6, "luz_energia": 1.2, "luz_dur": 0.25},
	# Comerciante PROXY: se «descarga» con glitch.
	&"comerciante_aparece": {"particulas": &"terminal", "fx": &"teleport", "fx_color": Color(0.6, 2.8, 1.6), "fx_escala": 1.1, "luz_color": Color("#7dffb0"), "luz_escala": 2.0, "luz_energia": 1.4, "luz_dur": 0.35, "sonido": &"comerciante", "glitch": 0.3},
	# Consumibles
	&"consumible_parche_rapido": {"particulas": &"curar", "fx": &"onda", "fx_color": Color(1.6, 2.8, 0.6), "fx_escala": 0.7, "luz_color": Color("#b6ff3c"), "luz_escala": 1.6, "luz_dur": 0.2, "sonido": &"consumible", "pulso": Vector2(0.88, 1.18)},
	&"consumible_bomba_logica": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color(2.8, 1.4, 0.5), "fx_escala": 1.8, "luz_color": Color("#ff9a3c"), "luz_escala": 3.0, "luz_energia": 1.8, "luz_dur": 0.3, "sonido": &"explosion", "sacudida": 4.0, "sacudida_dur": 0.22, "hit_stop": 60.0, "onda": true},
	&"consumible_congelar_reloj": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color(1.0, 2.0, 2.8), "fx_escala": 2.0, "luz_color": Color("#7dc8ff"), "luz_escala": 3.0, "luz_energia": 1.6, "luz_dur": 0.4, "sonido": &"hielo", "tono": 0.7, "aberracion": true},
	&"consumible_humo": {"particulas": &"humo", "fx": &"teleport", "fx_color": Color(1.6, 1.5, 2.2), "fx_escala": 1.0, "sonido": &"habilidad_camuflaje"},
}
