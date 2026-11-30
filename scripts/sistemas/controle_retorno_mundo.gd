
extends Node

# ==========================================
# CONTROLE DO RETORNO À CIDADE
# ==========================================

func _ready() -> void:

	# Espera os outros nós da cidade terminarem
	# de carregar antes de verificar o estado do jogo.
	call_deferred("_restaurar_estado_mundo")


func _restaurar_estado_mundo() -> void:

	# Procura o jogador na cena da cidade.
	var jogador = get_parent().get_node_or_null("Jogador")

	# ==========================================
	# REMOVER INIMIGOS DERROTADOS
	# ==========================================

	# Obtém todos os inimigos registrados no grupo.
	var inimigos = get_tree().get_nodes_in_group(
        "inimigos_mapa"
	)

	for inimigo in inimigos:

		# Verifica se o inimigo ainda existe.
		if not is_instance_valid(inimigo):
			continue

		# Remove inimigos que já foram derrotados.
		if GerenciadorJogo.inimigo_ja_foi_derrotado(
			inimigo.id_inimigo
		):
			inimigo.queue_free()

	# ==========================================
	# RESTAURAR POSIÇÃO DO JOGADOR
	# ==========================================

	if GerenciadorJogo.batalha_iniciada_por_encontro:

		if jogador != null:

			# Devolve Forácio à posição anterior à batalha.
			jogador.global_position = (
				GerenciadorJogo.posicao_retorno_mundo
			)

			# Evita que ele continue andando ao retornar.
			if jogador is CharacterBody2D:
				jogador.velocity = Vector2.ZERO

			# Limpa os dados do encontro após restaurar.
			GerenciadorJogo.limpar_encontro()

		else:
			push_warning(
                "Não foi possível encontrar o nó Jogador."
			)
