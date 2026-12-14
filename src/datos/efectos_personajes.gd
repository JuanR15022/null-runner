class_name DatosEfectosPersonajes
extends RefCounted

## V2-4: recetas de efectos de la Daemonista y el Phreaker (mismo formato que DatosArte.CATALOGO_EFECTOS; Efectos.disparar
## las busca aquí si no están allí ni en DatosEfectosArma). Colores HDR (> 1) para el glow. Todo no-op en headless.

const CATALOGO: Dictionary[StringName, Dictionary] = {
	# Daemonista
	&"arma_consola": {"particulas": &"chispas_cian", "luz_color": Color("#b47bff"), "luz_escala": 0.9, "luz_energia": 0.8, "luz_dur": 0.08, "sonido": &"disparo", "tono": 0.8},
	&"arma_enjambre": {"particulas": &"chispas_cian", "sonido": &"tajo", "tono": 1.45},
	&"daemon_marca": {"fx": &"marca_daemon", "fx_escala": 1.0, "sonido": &"laser_carga", "tono": 1.6},
	&"daemon_vuelve": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color(1.6, 1.0, 2.8), "fx_escala": 0.45, "sonido": &"invocar", "tono": 1.5},
	&"hab_cron": {"particulas": &"aparicion_aliada", "fx": &"onda", "fx_color": Color(1.6, 0.9, 2.8), "fx_escala": 0.7, "luz_color": Color("#b47bff"), "luz_escala": 1.5, "luz_energia": 1.3, "luz_dur": 0.18, "sonido": &"cron", "vibracion": &"habilidad"},
	&"cron_explota": {"particulas": &"explosion", "fx": &"explosion_proceso", "fx_escala": 2.0, "luz_color": Color("#b47bff"), "luz_escala": 1.4, "luz_energia": 1.4, "luz_dur": 0.14, "sonido": &"mina_explota", "tono": 1.3},
	&"hab_sudo_kill": {"particulas": &"explosion", "fx": &"explosion_proceso", "fx_escala": 4.0, "luz_color": Color("#ff3bd4"), "luz_escala": 2.6, "luz_energia": 1.8, "luz_dur": 0.25, "sonido": &"explosion", "sacudida": 3.5, "sacudida_dur": 0.18, "hit_stop": 40.0, "vibracion": &"habilidad", "onda": true},
	# Phreaker
	&"arma_modem": {"particulas": &"chispas_cian", "luz_color": Color("#ffb02e"), "luz_escala": 1.0, "luz_energia": 0.8, "luz_dur": 0.08, "sonido": &"modem"},
	&"modem_aturde": {"particulas": &"aturdido", "fx": &"onda", "fx_color": Color(2.6, 1.8, 0.5), "fx_escala": 0.6, "sonido": &"onda_choque", "tono": 1.6},
	&"arma_diapason": {"particulas": &"chispas_cian", "luz_color": Color("#ffb02e"), "luz_escala": 0.9, "luz_energia": 0.8, "luz_dur": 0.08, "sonido": &"disparo", "tono": 1.7},
	&"diapason_anillo": {"particulas": &"aturdido", "fx": &"anillo_diapason", "fx_escala": 1.9, "luz_color": Color("#ffb02e"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.12, "sonido": &"onda_choque", "tono": 1.9},
	&"hab_tono_2600": {"particulas": &"aturdido", "luz_color": Color("#ffd23c"), "luz_escala": 2.2, "luz_energia": 1.6, "luz_dur": 0.22, "sonido": &"tono_2600", "sacudida": 2.0, "sacudida_dur": 0.12, "vibracion": &"habilidad", "onda": true},
	&"hab_ruido_blanco": {"particulas": &"rayo", "fx": &"onda", "fx_color": Color(2.2, 2.2, 2.4), "fx_escala": 1.1, "sonido": &"glitch", "tono": 0.7, "vibracion": &"habilidad"},
	&"ruido_desvia": {"particulas": &"chispas_cian", "sonido": &"golpe_pared", "tono": 1.8},
	# V2.2 · Artillera
	&"arma_mortero": {"particulas": &"chispas_cian", "luz_color": Color("#ff9a3c"), "luz_escala": 1.0, "luz_energia": 0.9, "luz_dur": 0.08, "sonido": &"disparo", "tono": 0.6},
	&"mortero_explota": {"particulas": &"explosion", "luz_color": Color("#ff9a3c"), "luz_escala": 1.6, "luz_energia": 1.4, "luz_dur": 0.16, "sonido": &"mina_explota", "tono": 0.9, "sacudida": 1.4, "sacudida_dur": 0.08},
	&"hab_bombardeo": {"particulas": &"aparicion_aliada", "fx": &"onda", "fx_color": Color(2.6, 1.4, 0.4), "fx_escala": 1.2, "sonido": &"laser_carga", "tono": 0.7, "vibracion": &"habilidad"},
	&"bombardeo_obus": {"particulas": &"explosion", "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.18, "sonido": &"explosion", "tono": 1.1, "sacudida": 2.0, "sacudida_dur": 0.1},
	# V2.2 · Ping
	&"arma_bujia": {"particulas": &"rayo", "luz_color": Color("#ffe84a"), "luz_escala": 0.8, "luz_energia": 0.8, "luz_dur": 0.06, "sonido": &"tajo", "tono": 1.6},
	&"hab_cero_ms": {"particulas": &"rayo", "fx": &"onda", "fx_color": Color(2.6, 2.4, 0.6), "fx_escala": 1.6, "luz_color": Color("#ffe84a"), "luz_escala": 2.4, "luz_energia": 1.4, "luz_dur": 0.2, "sonido": &"glitch", "tono": 0.5, "vibracion": &"habilidad", "onda": true},
	# V2.2 · Geómetra
	&"arma_baliza": {"particulas": &"chispas_cian", "luz_color": Color("#7dffc8"), "luz_escala": 0.9, "luz_energia": 0.8, "luz_dur": 0.08, "sonido": &"disparo", "tono": 1.3},
	&"hab_chmod": {"particulas": &"curar", "fx": &"onda", "fx_color": Color(0.8, 2.6, 1.8), "fx_escala": 1.4, "luz_color": Color("#7dffc8"), "luz_escala": 2.0, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"laser_carga", "tono": 1.2, "vibracion": &"habilidad"},
	# V2.2 · Overflow
	&"arma_revolver": {"particulas": &"chispas_cian", "luz_color": Color("#ffcc4a"), "luz_escala": 1.0, "luz_energia": 1.0, "luz_dur": 0.07, "sonido": &"disparo", "tono": 0.85},
	&"hab_doble_gana": {"particulas": &"nivel", "luz_color": Color("#ffcc4a"), "luz_escala": 2.2, "luz_energia": 1.6, "luz_dur": 0.22, "sonido": &"invocar", "tono": 1.4, "vibracion": &"habilidad"},
	&"hab_doble_pierde": {"particulas": &"muerte", "luz_color": Color("#ff3b5c"), "luz_escala": 1.6, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"glitch", "tono": 0.6, "vibracion": &"habilidad"},
	# ARCONTE copia las habilidades nuevas (fase 2)
	&"jefe_arconte_cron": {"particulas": &"aparicion", "fx": &"onda", "fx_color": Color(2.8, 0.6, 0.8), "fx_escala": 1.0, "sonido": &"cron", "tono": 0.7},
}
