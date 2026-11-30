
extends Node

# ==========================================
# TALES OF AURORA
# GERENCIADOR GERAL DO JOGO
# ==========================================


# ==========================================
# DADOS DA TRANSIÇÃO ENTRE CENAS
# ==========================================

# Guarda a posição de Forácio antes de entrar
# em uma batalha.
var posicao_retorno_mundo: Vector2 = Vector2.ZERO

# Guarda o identificador do inimigo que iniciou
# o encontro.
var id_inimigo_encontro: String = ""

# Indica se a batalha foi iniciada por um encontro
# no mapa da cidade.
var batalha_iniciada_por_encontro: bool = false


# ==========================================
# INIMIGOS DERROTADOS
# ==========================================

# Guarda os identificadores dos inimigos
# derrotados durante a exploração.
var inimigos_derrotados: Array[String] = []


# ==========================================
# PREPARAR UM ENCONTRO
# ==========================================

func preparar_encontro(
	id_inimigo: String,
	posicao_jogador: Vector2
) -> void:

	# Registra qual inimigo foi encontrado.
	id_inimigo_encontro = id_inimigo

	# Guarda a posição atual de Forácio.
	posicao_retorno_mundo = posicao_jogador

	# Indica que a batalha veio de um encontro.
	batalha_iniciada_por_encontro = true

	print("Encontro iniciado: ", id_inimigo)
	print("Posição de retorno: ", posicao_jogador)


# ==========================================
# REGISTRAR INIMIGO DERROTADO
# ==========================================

func registrar_vitoria() -> void:

	# Não registra caso não exista um inimigo.
	if id_inimigo_encontro == "":
		return

	# Evita registrar o mesmo inimigo duas vezes.
	if not inimigos_derrotados.has(id_inimigo_encontro):

		inimigos_derrotados.append(
			id_inimigo_encontro
		)

		print(
			"Inimigo derrotado: ",
			id_inimigo_encontro
		)


# ==========================================
# CONSULTAR INIMIGOS DERROTADOS
# ==========================================

func inimigo_ja_foi_derrotado(
	id_inimigo: String
) -> bool:

	return inimigos_derrotados.has(id_inimigo)


# ==========================================
# LIMPAR DADOS DO ENCONTRO
# ==========================================

func limpar_encontro() -> void:

	id_inimigo_encontro = ""
	batalha_iniciada_por_encontro = false

	print("Dados do encontro limpos.")
