
extends Node2D

# ==========================================
# TALES OF AURORA
# EFEITOS VISUAIS DO COMBATE
# Godot 4.5.1
# ==========================================


# ==========================================
# CONFIGURAÇÕES
# ==========================================

# Tempo que o número permanece na tela.
@export var duracao_dano: float = 0.7

# Quantos pixels o número sobe.
@export var altura_subida: float = 30.0


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready() -> void:

	# Mantém os efeitos acima dos personagens.
	z_index = 20

	# Usa pixels definidos para o estilo do jogo.
	texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)


# ==========================================
# EXIBIR NÚMERO DE DANO
# ==========================================

# posicao_global:
#   ponto do cenário onde o dano apareceu.
#
# quantidade:
#   valor efetivo do dano sofrido.
#
# dano_aliado:
#   true = dano sofrido por um aliado.
#   false = dano sofrido por um inimigo.

func mostrar_dano(
	posicao_global: Vector2,
	quantidade: int,
	dano_aliado: bool = false
) -> void:

	if quantidade <= 0:
		return

	# Cria o texto temporário.
	var numero := Label.new()

	# Exibe o valor como número negativo.
	numero.text = "-%d" % quantidade

	# Tamanho da área de texto.
	numero.size = Vector2(70, 28)

	# Centraliza o texto.
	numero.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	numero.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	# Evita bloquear cliques do jogador.
	numero.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Fonte adequada ao jogo em baixa resolução.
	numero.add_theme_font_size_override(
		"font_size",
		18
	)

	# Cor diferente conforme quem recebeu dano.
	var cor: Color = Color("#ffe27a")

	if dano_aliado:
		cor = Color("#ff6b65")

	numero.add_theme_color_override(
		"font_color",
		cor
	)

	# Adiciona contorno para facilitar
	# a leitura sobre o cenário.
	numero.add_theme_color_override(
		"font_outline_color",
		Color("#241a25")
	)

	numero.add_theme_constant_override(
		"outline_size",
		3
	)

	# Adiciona o Label à cena.
	add_child(numero)

	# Converte a posição global para
	# as coordenadas deste nó.
	numero.position = (
		to_local(posicao_global)
		- Vector2(35, 14)
	)

	# Guarda a posição inicial.
	var inicio: Vector2 = numero.position

	# Cria a animação do número.
	var animacao: Tween = create_tween()

	# Subida e desaparecimento acontecem
	# simultaneamente.
	animacao.set_parallel(true)

	# Faz o número subir suavemente.
	animacao.tween_property(
		numero,
		"position",
		inicio + Vector2(0, -altura_subida),
		duracao_dano
	).set_trans(
		Tween.TRANS_SINE
	).set_ease(
		Tween.EASE_OUT
	)

	# Faz a transparência chegar a zero.
	animacao.tween_property(
		numero,
		"modulate:a",
		0.0,
		duracao_dano
	)

	# Depois da animação, remove o Label.
	# Assim não acumulamos nós temporários.
	animacao.chain().tween_callback(
		numero.queue_free
	)


# ==========================================
# EFEITO DE IMPACTO
# ==========================================

# Recebe um CanvasItem.
#
# Pode ser um Sprite2D de aliado
# ou um Node2D que desenha um inimigo.
#
# O objeto pisca em vermelho e depois
# recupera sua cor original.

func piscar_impacto(
	alvo: CanvasItem
) -> void:

	if alvo == null:
		return

	# Preserva a cor original.
	var cor_original: Color = alvo.modulate

	# Aplica a cor do impacto.
	alvo.modulate = Color(
		1.0,
		0.45,
		0.45,
		cor_original.a
	)

	# Retorna gradualmente à cor original.
	var animacao: Tween = create_tween()

	animacao.tween_property(
		alvo,
		"modulate",
		cor_original,
		0.25
	)
