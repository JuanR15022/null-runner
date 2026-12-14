class_name DatosEfectosAtaques
extends RefCounted

## V2.2 (variedad de ataques): recetas de efectos de los estados nuevos y de los ataques nuevos de enemigos y jefes
## (mismo formato que DatosArte.CATALOGO_EFECTOS; Efectos.disparar las busca aquí si no están en las otras tablas).
## Reutilizan partículas, sprites de FX y sonidos que ya existen.

const CATALOGO: Dictionary[StringName, Dictionary] = {
	# Estados nuevos sobre NULL (al aplicarse y al acabar).
	&"estado_invertido": {"particulas": &"corrupcion", "fx": &"corrupcion", "fx_color": Color("#ff4fd8"), "fx_escala": 1.2, "luz_color": Color("#ff4fd8"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.2, "sonido": &"glitch", "tono": 0.8, "pulso": Vector2(1.18, 0.84)},
	&"estado_invertido_fin": {"particulas": &"humo", "sonido": &"corrupcion", "tono": 1.35},
	&"estado_silencio": {"particulas": &"humo", "luz_color": Color("#b8c4e0"), "luz_escala": 1.1, "luz_energia": 0.8, "luz_dur": 0.16, "sonido": &"sello", "tono": 0.85},
	&"estado_silencio_fin": {"particulas": &"chispas_cian", "sonido": &"sello", "tono": 1.3},
	&"estado_sobrecarga": {"particulas": &"rayo", "fx": &"impacto", "fx_color": Color("#fff36b"), "fx_escala": 0.9, "luz_color": Color("#fff36b"), "luz_escala": 1.2, "luz_energia": 1.2, "luz_dur": 0.14, "sonido": &"rayo", "tono": 1.2},
	&"estado_sobrecarga_fin": {"particulas": &"chispas_cian", "sonido": &"rayo", "tono": 1.5},
	&"estado_marcado": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.0, "luz_energia": 0.9, "luz_dur": 0.14, "sonido": &"enemigo_aviso", "tono": 1.3},
	&"estado_marcado_fin": {"particulas": &"chispas_cian"},
	# Ataques nuevos de los enemigos por zona.
	&"enemigo_arco": {"particulas": &"rayo", "luz_color": Color("#fff36b"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.16, "sonido": &"rayo", "tono": 0.9},
	&"enemigo_marca_refuerzo": {"particulas": &"fogonazo_enemigo", "sonido": &"invocar", "tono": 1.2},
	# Jefes: patrones nuevos (al ejecutarse).
	&"jefe_escarcha": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color("#7cc4ff"), "fx_escala": 1.4, "luz_color": Color("#7cc4ff"), "luz_escala": 1.6, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"hielo", "tono": 0.85},
	&"jefe_indice": {"particulas": &"humo", "luz_color": Color("#b8c4e0"), "luz_escala": 1.8, "luz_energia": 1.2, "luz_dur": 0.22, "sonido": &"pagina", "tono": 0.8, "pulso": Vector2(1.2, 0.85)},
	&"jefe_estanteria": {"particulas": &"escombros", "sonido": &"golpe_pared", "tono": 0.8, "sacudida": 1.5, "sacudida_dur": 0.1},
	&"jefe_corromper": {"particulas": &"corrupcion", "fx": &"corrupcion", "fx_color": Color("#ff4fd8"), "fx_escala": 1.3, "luz_color": Color("#ff4fd8"), "luz_escala": 1.5, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"glitch", "tono": 0.7},
	&"jefe_borrar": {"particulas": &"muerte", "sonido": &"glitch", "tono": 0.6, "sacudida": 1.2, "sacudida_dur": 0.1},
	&"jefe_marca": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.4, "luz_energia": 1.1, "luz_dur": 0.18, "sonido": &"invocar", "tono": 0.8},
	&"jefe_sobrecarga": {"particulas": &"rayo", "luz_color": Color("#fff36b"), "luz_escala": 1.8, "luz_energia": 1.3, "luz_dur": 0.2, "sonido": &"rayo", "tono": 0.8},
	&"jefe_quemar": {"particulas": &"fuego", "fx": &"fuego", "fx_color": Color("#ff9a3c"), "fx_escala": 1.3, "luz_color": Color("#ff9a3c"), "luz_escala": 1.6, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"fuego", "tono": 0.85},
	&"jefe_copia_arma": {"particulas": &"corrupcion", "luz_color": Color("#ffb02e"), "luz_escala": 1.6, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"arma_equipar", "tono": 0.7, "pulso": Vector2(1.16, 0.86)},
	&"jefe_furia_cabeza": {"particulas": &"fuego", "luz_color": Color("#ff3b5c"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.2, "sonido": &"jefe_aviso", "tono": 1.2, "sacudida": 1.5, "sacudida_dur": 0.12},
}
