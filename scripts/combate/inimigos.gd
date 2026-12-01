
extends Node2D

# ==========================================
# TALES OF AURORA
# INIMIGOS E MOVIMENTAÇÃO AUTOMÁTICA
# Godot 4.5.1
# ==========================================


# ==========================================
# REFERÊNCIAS
# ==========================================

@onready var grade = $"../Grade"


# ==========================================
# DADOS DOS INIMIGOS
# ==========================================

# Seis inimigos por batalha: quatro bandidos e dois capangas.
# MOV indica quantas casas ele pode andar.
# "rotulo" e "cor" são usados apenas no desenho.
var unidades: Dictionary = {
	"bandido_1": {
		"nome": "Bandido 1",
		"rotulo": "B1",
		"cor": "#a94c42",
		"casa": Vector2i(7, 2),
		"vida": 12,
		"vida_maxima": 12,
		"ataque": 6,
		"defesa": 1,
		"movimento": 3,
		"alcance": 1
	},
	"bandido_2": {
		"nome": "Bandido 2",
		"rotulo": "B2",
		"cor": "#a94c42",
		"casa": Vector2i(7, 4),
		"vida": 12,
		"vida_maxima": 12,
		"ataque": 6,
		"defesa": 1,
		"movimento": 3,
		"alcance": 1
	},
	"bandido_3": {
		"nome": "Bandido 3",
		"rotulo": "B3",
		"cor": "#a94c42",
		"casa": Vector2i(7, 6),
		"vida": 12,
		"vida_maxima": 12,
		"ataque": 6,
		"defesa": 1,
		"movimento": 3,
		"alcance": 1
	},
	"bandido_4": {
		"nome": "Bandido 4",
		"rotulo": "B4",
		"cor": "#a94c42",
		"casa": Vector2i(8, 3),
		"vida": 12,
		"vida_maxima": 12,
		"ataque": 6,
		"defesa": 1,
		"movimento": 3,
		"alcance": 1
	},
	"capanga_1": {
		"nome": "Capanga 1",
		"rotulo": "C1",
		"cor": "#7a3d8f",
		"casa": Vector2i(8, 5),
		"vida": 16,
		"vida_maxima": 16,
		"ataque": 8,
		"defesa": 2,
		"movimento": 2,
		"alcance": 1
	},
	"capanga_2": {
		"nome": "Capanga 2",
		"rotulo": "C2",
		"cor": "#7a3d8f",
		"casa": Vector2i(9, 4),
		"vida": 16,
		"vida_maxima": 16,
		"ataque": 8,
		"defesa": 2,
		"movimento": 2,
		"alcance": 1
	}
}

# Guarda as posições VISUAIS.
# Elas serão animadas independentemente
# das posições lógicas das unidades.
var posicoes_visuais: Dictionary = {}

# Direções lógicas da grade oblíqua.
const DIRECOES = [
	Vector2i(-1, 0),
	Vector2i(1, 0),
	Vector2i(0, -1),
	Vector2i(0, 1)
]


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready() -> void:

	z_index = 4

	# Prepara a posição visual de cada inimigo.
	for id in unidades:

		var dados: Dictionary = unidades[id]
		var casa: Vector2i = dados["casa"]

		posicoes_visuais[id] = centro_local(casa)

	queue_redraw()


# ==========================================
# CONVERTER CASA PARA POSIÇÃO LOCAL
# ==========================================

func centro_local(casa: Vector2i) -> Vector2:

	var ponto_grade: Vector2 = grade.centro_casa(
		casa.x,
		casa.y
	)

	return to_local(
		grade.to_global(ponto_grade)
	)


# ==========================================
# LOCALIZAR INIMIGOS
# ==========================================

func inimigo_na_casa(casa: Vector2i) -> String:

	for id in unidades:

		var dados: Dictionary = unidades[id]

		if int(dados["vida"]) <= 0:
			continue

		if dados["casa"] == casa:
			return id

	return ""


# ==========================================
# DETECTAR CLIQUE NO INIMIGO
# ==========================================

func inimigo_no_ponto(
	ponto_global: Vector2
) -> String:

	var mouse_local: Vector2 = to_local(
		ponto_global
	)

	for id in unidades:

		var dados: Dictionary = unidades[id]

		if int(dados["vida"]) <= 0:
			continue

		var centro: Vector2 = (
			posicoes_visuais[id]
			+ Vector2(0, -11)
		)

		if mouse_local.distance_squared_to(
			centro
		) <= 18.0 * 18.0:
			return id

	return ""


# ==========================================
# VERIFICAR CASAS BLOQUEADAS
# ==========================================

# Uma casa é bloqueada quando:
# - está fora da grade;
# - contém um aliado vivo;
# - contém outro inimigo vivo.
func casa_bloqueada(
	casa: Vector2i,
	casas_aliados: Dictionary,
	ignorar_inimigo: String = ""
) -> bool:

	if (
		casa.x < 0
		or casa.y < 0
		or casa.x >= grade.colunas
		or casa.y >= grade.linhas
	):
		return true

	# Verifica os aliados.
	for id in casas_aliados:

		if not Party.membro_esta_vivo(id):
			continue

		if casas_aliados[id] == casa:
			return true

	# Verifica os outros inimigos.
	for id in unidades:

		if id == ignorar_inimigo:
			continue

		var dados: Dictionary = unidades[id]

		if int(dados["vida"]) <= 0:
			continue

		if dados["casa"] == casa:
			return true

	return false


# ==========================================
# DISTÂNCIA ATÉ O ALIADO MAIS PRÓXIMO
# ==========================================

# Utiliza distância Manhattan.
# A inclinação visual da grade não altera
# a distância lógica entre casas.
func distancia_aliado_mais_proximo(
	casa: Vector2i,
	casas_aliados: Dictionary
) -> int:

	var menor: int = 999999

	for id in casas_aliados:

		if not Party.membro_esta_vivo(id):
			continue

		var posicao: Vector2i = casas_aliados[id]

		var distancia: int = (
			absi(casa.x - posicao.x)
			+ absi(casa.y - posicao.y)
		)

		menor = mini(menor, distancia)

	return menor


# ==========================================
# INTELIGÊNCIA DE MOVIMENTAÇÃO
# ==========================================

# Procura uma casa que aproxime o inimigo
# do aliado vivo mais próximo.
#
# Mantemos a mesma regra dos aliados:
# movimentação em uma única direção,
# sem curvas, limitada pelo MOV.
func escolher_destino(
	id: String,
	casas_aliados: Dictionary
) -> Vector2i:

	var dados: Dictionary = unidades[id]

	var inicio: Vector2i = dados["casa"]
	var melhor_casa: Vector2i = inicio

	var melhor_distancia: int = (
		distancia_aliado_mais_proximo(
			inicio,
			casas_aliados
		)
	)

	var limite: int = int(dados["movimento"])

	# Analisa cada direção separadamente.
	for direcao in DIRECOES:

		for passo in range(1, limite + 1):

			var candidata: Vector2i = (
				inicio + direcao * passo
			)

			# Encontrou obstáculo:
			# não pode continuar nessa direção.
			if casa_bloqueada(
				candidata,
				casas_aliados,
				id
			):
				break

			var distancia: int = (
				distancia_aliado_mais_proximo(
					candidata,
					casas_aliados
				)
			)

			# Só aceita posições que aproximem
			# o inimigo de algum aliado vivo.
			if distancia < melhor_distancia:

				melhor_distancia = distancia
				melhor_casa = candidata

	return melhor_casa


# ==========================================
# MOVIMENTAR O INIMIGO
# ==========================================

# Anima o deslocamento pelas casas,
# sem alterar o formato da grade.
func mover_ate(
	id: String,
	destino: Vector2i
) -> void:

	var dados: Dictionary = unidades[id]

	var inicio: Vector2i = dados["casa"]
	var diferenca: Vector2i = destino - inicio

	if destino == inicio:
		return

	# Segurança: proíbe trajetos com curvas.
	if diferenca.x != 0 and diferenca.y != 0:
		return

	var direcao := Vector2i(
		signi(diferenca.x),
		signi(diferenca.y)
	)

	var passos: int = maxi(
		absi(diferenca.x),
		absi(diferenca.y)
	)

	if passos > int(dados["movimento"]):
		return

	# Tween anima a posição visual.
	var tween: Tween = create_tween()

	tween.set_trans(Tween.TRANS_LINEAR)

	var ponto_anterior: Vector2 = (
		posicoes_visuais[id]
	)

	# Percorre cada casa da linha reta.
	for passo in range(1, passos + 1):

		var proxima: Vector2i = (
			inicio + direcao * passo
		)

		var proximo_ponto: Vector2 = (
			centro_local(proxima)
		)

		# Interpola a posição visual.
		tween.tween_method(
			atualizar_posicao_visual.bind(id),
			ponto_anterior,
			proximo_ponto,
			0.18
		)

		ponto_anterior = proximo_ponto

	# Aguarda toda a animação terminar.
	await tween.finished

	# Atualiza a posição lógica somente
	# depois que o inimigo chegou ao destino.
	dados["casa"] = destino
	unidades[id] = dados

	posicoes_visuais[id] = centro_local(destino)

	queue_redraw()


# ==========================================
# ATUALIZAR POSIÇÃO DURANTE A ANIMAÇÃO
# ==========================================

func atualizar_posicao_visual(
	posicao: Vector2,
	id: String
) -> void:

	posicoes_visuais[id] = posicao

	# Como o inimigo é desenhado via _draw(),
	# precisamos atualizar seu desenho.
	queue_redraw()


# ==========================================
# RECEBER DANO
# ==========================================

func receber_dano(
	id: String,
	ataque_bruto: int
) -> int:

	if not unidades.has(id):
		return 0

	var dados: Dictionary = unidades[id]

	if int(dados["vida"]) <= 0:
		return 0

	var dano: int = maxi(
		1,
		ataque_bruto - int(dados["defesa"])
	)

	dados["vida"] = maxi(
		0,
		int(dados["vida"]) - dano
	)

	unidades[id] = dados

	queue_redraw()

	print(
		dados["nome"],
		" recebeu ",
		dano,
		" de dano. PV: ",
		dados["vida"]
	)

	return dano


# ==========================================
# VERIFICAR VITÓRIA
# ==========================================

func todos_derrotados() -> bool:

	for id in unidades:

		if int(unidades[id]["vida"]) > 0:
			return false

	return true


# ==========================================
# DESENHAR O INIMIGO
# ==========================================

func _draw() -> void:

	for id in unidades:

		var dados: Dictionary = unidades[id]

		if int(dados["vida"]) <= 0:
			continue

		# Usa a posição visual animada.
		var centro: Vector2 = (
			posicoes_visuais[id]
			+ Vector2(0, -11)
		)

		# Contorno escuro.
		draw_circle(
			centro,
			13.0,
			Color("#3a2529")
		)

		# Marcador colorido (cada tipo tem uma cor).
		draw_circle(
			centro,
			11.0,
			Color(dados.get("cor", "#a94c42"))
		)

		# Rótulo do inimigo (B1, C2...).
		draw_string(
			ThemeDB.fallback_font,
			centro + Vector2(-12, 5),
			str(dados.get("rotulo", "B")),
			HORIZONTAL_ALIGNMENT_CENTER,
			24.0,
			12,
			Color.WHITE
		)

		# Barra de vida.
		var inicio_barra: Vector2 = (
			centro + Vector2(-14, -21)
		)

		draw_rect(
			Rect2(
				inicio_barra,
				Vector2(28, 4)
			),
			Color("#352b30"),
			true
		)

		var proporcao: float = (
			float(dados["vida"])
			/ float(dados["vida_maxima"])
		)

		draw_rect(
			Rect2(
				inicio_barra,
				Vector2(28.0 * proporcao, 4)
			),
			Color("#65c46d"),
			true
		)
