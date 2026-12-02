
extends Node2D

const TEXTURA_PINGUIM: Texture2D = preload("res://assets/personagens/inimigos/pinguim_combate.png")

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

# Sprite visual de cada inimigo.
var sprites_inimigos: Dictionary = {}

# Controle simples da animação de idle.
var tempo_animacao: float = 0.0
var quadro_idle: int = 0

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

	# Mantém os sprites dos inimigos acima da grade tática,
	# mas deixa a interface desenhada por este nó acima dos sprites.
	z_index = 6

	# Prepara a posição visual e o sprite de cada inimigo.
	for id in unidades:

		var dados: Dictionary = unidades[id]
		var casa: Vector2i = dados["casa"]

		posicoes_visuais[id] = centro_local(casa)
		criar_sprite_inimigo(id)

	queue_redraw()


func _process(delta: float) -> void:
	
	# Mantém os pinguins vivos com uma pequena animação de idle.
	tempo_animacao += delta
	if tempo_animacao < 0.22:
		return

	tempo_animacao = 0.0
	quadro_idle = (quadro_idle + 1) % 4

	for id in sprites_inimigos:
		if unidades.has(id) and int(unidades[id]["vida"]) > 0:
			var sprite: Sprite2D = sprites_inimigos[id]
			# Linha 0 do spritesheet: quatro frames de idle.
			sprite.frame = quadro_idle


func criar_sprite_inimigo(id: String) -> void:

	var sprite := Sprite2D.new()
	sprite.name = "Pinguim_%s" % id
	sprite.texture = TEXTURA_PINGUIM
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = 0
	sprite.scale = Vector2(0.20, 0.20)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = posicoes_visuais[id] + Vector2(0, -20)
	sprite.z_index = -1
	add_child(sprite)
	sprites_inimigos[id] = sprite


func atualizar_sprite_inimigo(id: String) -> void:

	if not sprites_inimigos.has(id):
		return

	var sprite: Sprite2D = sprites_inimigos[id]
	sprite.position = posicoes_visuais[id] + Vector2(0, -20)
	sprite.visible = int(unidades[id]["vida"]) > 0 or sprite.frame >= 12


func _atualizar_sprites() -> void:
	for id in sprites_inimigos:
		atualizar_sprite_inimigo(id)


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
	atualizar_sprite_inimigo(id)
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

	if int(dados["vida"]) <= 0:
		set_frame_inimigo(id, 12)
	else:
		set_frame_inimigo(id, 8)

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
# ANIMAÇÕES DO PINGUIM
# ==========================================

func set_frame_inimigo(id: String, frame: int) -> void:

	if not sprites_inimigos.has(id):
		return

	var sprite: Sprite2D = sprites_inimigos[id]
	sprite.frame = clampi(frame, 0, 15)
	sprite.visible = true


func animar_ataque(id: String) -> void:

	if not sprites_inimigos.has(id):
		return

	# Frames 4, 5, 6 e 7: ataque.
	for frame in [4, 5, 6, 7]:
		set_frame_inimigo(id, frame)
		await get_tree().create_timer(0.09).timeout

	set_frame_inimigo(id, 0)


func animar_dano(id: String) -> void:

	if not sprites_inimigos.has(id):
		return

	for frame in [8, 9]:
		set_frame_inimigo(id, frame)
		await get_tree().create_timer(0.10).timeout

	if unidades.has(id) and int(unidades[id]["vida"]) <= 0:
		for frame in [12, 13, 14]:
			set_frame_inimigo(id, frame)
			await get_tree().create_timer(0.10).timeout
	else:
		set_frame_inimigo(id, 0)


# ==========================================
# VERIFICAR VITÓRIA
# ==========================================

func todos_derrotados() -> bool:

	for id in unidades:

		if int(unidades[id]["vida"]) > 0:
			return false

	return true


# ==========================================
# DESENHAR A INTERFACE DO INIMIGO
# ==========================================

func _draw() -> void:

	for id in unidades:

		var dados: Dictionary = unidades[id]
		if int(dados["vida"]) <= 0:
			continue

		var centro: Vector2 = (
			posicoes_visuais[id]
			+ Vector2(0, -11)
		)

		# Rótulo pequeno do inimigo.
		draw_string(
			ThemeDB.fallback_font,
			centro + Vector2(-12, 8),
			str(dados.get("rotulo", "P")),
			HORIZONTAL_ALIGNMENT_CENTER,
			24.0,
			10,
			Color.WHITE
		)

		# Barra de vida acima do pinguim.
		var inicio_barra: Vector2 = (
			centro + Vector2(-14, -25)
		)

		draw_rect(
			Rect2(inicio_barra, Vector2(28, 4)),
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
