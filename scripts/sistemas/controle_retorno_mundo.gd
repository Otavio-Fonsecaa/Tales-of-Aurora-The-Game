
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

	# Obtém todos os inimigos registrados no grupo.
	var inimigos = get_tree().get_nodes_in_group("inimigos_mapa")

	var voltando_de_batalha: bool = (
		GerenciadorJogo.batalha_iniciada_por_encontro
	)

	# ─── Inimigos ───
	for inimigo in inimigos:

		if not is_instance_valid(inimigo):
			continue

		# Remove inimigos que já foram derrotados.
		if GerenciadorJogo.inimigo_ja_foi_derrotado(inimigo.id_inimigo):
			inimigo.queue_free()

		# Os demais ficam parados por um instante, evitando
		# um novo encontro imediato ao voltar da batalha.
		elif voltando_de_batalha:
			inimigo.encontro_ativado = true

	if not voltando_de_batalha:
		return

	# ─── Jogador ───
	if jogador != null:

		# Devolve Forácio à posição anterior à batalha.
		jogador.global_position = GerenciadorJogo.posicao_retorno_mundo

		# Evita que ele continue andando ao retornar.
		if jogador is CharacterBody2D:
			jogador.velocity = Vector2.ZERO

		# Limpa os dados do encontro após restaurar.
		GerenciadorJogo.limpar_encontro()

	else:
		push_warning("Não foi possível encontrar o nó Jogador.")

	# ─── Fim do tempo de graça ───
	await get_tree().create_timer(2.0).timeout

	for inimigo in inimigos:
		if is_instance_valid(inimigo):
			inimigo.encontro_ativado = false
