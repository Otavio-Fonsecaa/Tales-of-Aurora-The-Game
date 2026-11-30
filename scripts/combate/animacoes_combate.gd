
extends Node2D

# ==========================================
# TALES OF AURORA
# ANIMAÇÕES DE ATAQUE DOS ALIADOS
# Godot 4.5.1
# ==========================================


# ==========================================
# SPRITESHEETS
# ==========================================

# Arraste os PNGs no Inspetor.
# Cada folha deve possuir:
# 3 colunas e 4 linhas.

@export var folha_foracio: Texture2D

@export var folha_lin_vin: Texture2D


# ==========================================
# TAMANHO VISUAL
# ==========================================

# Permite corrigir o tamanho da animação
# sem alterar o Sprite2D original.
#
# 1.0 = tamanho calculado pelo original
# 1.2 = vinte por cento maior
# 0.8 = vinte por cento menor

@export_range(0.5, 2.5, 0.05)
var escala_foracio: float = 1.0

@export_range(0.5, 2.5, 0.05)
var escala_lin_vin: float = 1.0


# ==========================================
# VELOCIDADE
# ==========================================

# Quadros reproduzidos por segundo.
@export_range(1.0, 20.0, 1.0)
var fps_ataque: float = 9.0


# ==========================================
# REFERÊNCIAS
# ==========================================

@onready var aliados = $"../Aliados"
@onready var grade = $"../Grade"


# ==========================================
# ORGANIZAÇÃO DAS LINHAS
# ==========================================

# Deve corresponder à ordem do PNG.
const DIRECOES = [
	"baixo",
	"esquerda",
	"direita",
    "cima"
]


# ==========================================
# ESCOLHER SPRITESHEET
# ==========================================

func obter_folha(id: String) -> Texture2D:

	match id:

		"foracio":
			return folha_foracio

		"lin_vin":
			return folha_lin_vin

	# Os outros aliados ainda não possuem
	# animações específicas nesta etapa.
	return null


# ==========================================
# IDENTIFICAR DIREÇÃO DO ALVO
# ==========================================

func obter_direcao(
	id: String,
	casa_alvo: Vector2i
) -> String:

	# Posição real do aliado na tela.
	var sprite: Sprite2D = (
		aliados.personagens[id]
	)

	var posicao_aliado: Vector2 = (
		sprite.global_position
	)

	# Posição real do alvo na grade.
	var posicao_alvo: Vector2 = (
		grade.to_global(
			grade.centro_casa(
				casa_alvo.x,
				casa_alvo.y
			)
		)
	)

	# Calcula em qual direção visual
	# o alvo está em relação ao aliado.
	var diferenca: Vector2 = (
		posicao_alvo - posicao_aliado
	)

	# Prioriza o eixo de maior diferença.
	if absf(diferenca.x) >= absf(diferenca.y):

		if diferenca.x >= 0:
			return "direita"

		return "esquerda"

	if diferenca.y >= 0:
		return "baixo"

	return "cima"


# ==========================================
# CRIAR AS ANIMAÇÕES
# ==========================================

# Divide automaticamente o PNG
# em três quadros por direção.
#
# Não precisamos recortar os arquivos
# manualmente no editor.

func criar_sprite_frames(
	folha: Texture2D
) -> SpriteFrames:

	var quadros := SpriteFrames.new()

	# Calcula o tamanho de cada quadro.
	var largura: int = folha.get_width() / 3
	var altura: int = folha.get_height() / 4

	# Cada linha representa uma direção.
	for linha in range(4):

		var nome: StringName = StringName(
			"atacar_" + DIRECOES[linha]
		)

		# Cria a animação.
		quadros.add_animation(nome)

		# O ataque deve executar uma vez.
		quadros.set_animation_loop(
			nome,
			false
		)

		quadros.set_animation_speed(
			nome,
			fps_ataque
		)

		# Percorre as três colunas.
		for coluna in range(3):

			# Cria um recorte da folha.
			var recorte := AtlasTexture.new()

			recorte.atlas = folha

			recorte.region = Rect2(
				coluna * largura,
				linha * altura,
				largura,
				altura
			)

			# Adiciona o recorte à animação.
			quadros.add_frame(
				nome,
				recorte
			)

	return quadros


# ==========================================
# EXECUTAR ATAQUE
# ==========================================

# id: personagem que está atacando
# casa_alvo: posição do inimigo na grade

func animar_ataque(
	id: String,
	casa_alvo: Vector2i
) -> void:

	var folha: Texture2D = obter_folha(id)

	# Se ainda não existir uma folha,
	# permite que o ataque funcione
	# normalmente sem animação.
	if folha == null:
		return

	if not aliados.personagens.has(id):
		return

	# A folha deve ter dimensões que
	# permitam um recorte exato 3 x 4.
	if (
		folha.get_width() % 3 != 0
		or folha.get_height() % 4 != 0
	):

		push_warning(
            "Spritesheet de %s não está em grade 3x4."
			% id
		)
		return

	# Sprite original, que continua sendo
	# responsável pela movimentação.
	var original: Sprite2D = (
		aliados.personagens[id]
	)

	# Cria um AnimatedSprite2D temporário.
	var animado := AnimatedSprite2D.new()

	# Monta as animações a partir do PNG.
	animado.sprite_frames = criar_sprite_frames(
		folha
	)

	# Escolhe a direção do inimigo.
	var direcao: String = obter_direcao(
		id,
		casa_alvo
	)

	var nome_animacao: String = (
		"atacar_" + direcao
	)

	# Mantém o pixel art sem suavização.
	animado.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	# Coloca a animação sobre a grade.
	animado.z_index = 10

	animado.centered = true

	# Obtém a altura de um quadro.
	var altura_quadro: float = (
		float(folha.get_height()) / 4.0
	)

	# Usa a altura visual do sprite original
	# para preservar a proporção do projeto.
	var altura_original: float = (
		original.get_rect().size.y
		* absf(original.global_scale.y)
	)

	# Ajuste individual de escala.
	var ajuste: float = 1.0

	if id == "foracio":
		ajuste = escala_foracio

	elif id == "lin_vin":
		ajuste = escala_lin_vin

	var escala_final: float = (
		altura_original
		/ altura_quadro
		* ajuste
	)

	animado.scale = Vector2(
		escala_final,
		escala_final
	)

	# Posiciona a base do quadro na casa.
	animado.offset = Vector2(
		0,
		-altura_quadro / 2.0
	)

	# Adiciona a animação à cena.
	add_child(animado)

	# Copia a posição do personagem,
	# incluindo seus ajustes visuais.
	animado.global_position = (
		original.global_position
	)

	# Esconde somente a imagem original.
	original.hide()

	# Inicia o ataque na direção correta.
	animado.play(nome_animacao)

	# Aguarda os três quadros terminarem.
	await animado.animation_finished

	# Restaura a aparência original.
	if is_instance_valid(original):
		original.show()

	# Remove a animação temporária.
	animado.queue_free()
