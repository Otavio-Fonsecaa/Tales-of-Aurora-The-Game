
extends Node2D

# ==========================================
# TALES OF AURORA
# SISTEMA DE ALIADOS EM COMBATE
# Etapa 34 - Integração com inimigos
# Godot 4.5.1
# ==========================================


# ==========================================
# REFERÊNCIAS DA CENA
# ==========================================

# Grade oblíqua do combate.
@onready var grade = $"../Grade"

# Gerenciador dos inimigos.
@onready var inimigos = $"../Inimigos"

# Controlador principal da batalha.
@onready var combate = $"../.."

# Interface com os atributos do personagem.
@onready var info_unidade: Label = (
	$"../../InterfaceCombate/InfoUnidade"
)

# Sprites dos integrantes da equipe.
@onready var personagens: Dictionary = {
	"foracio": $Foracio,
	"lin_vin": $LinVin,
	"robersvaldo": $Robersvaldo,
	"ursula": $Ursula
}


# ==========================================
# POSIÇÕES DOS PERSONAGENS
# ==========================================

# Cada Vector2i representa:
# X = coluna
# Y = linha
#
# Essas posições são atualizadas quando
# um personagem termina seu movimento.

var casas: Dictionary = {
	"foracio": Vector2i(2, 4),
	"lin_vin": Vector2i(1, 5),
	"robersvaldo": Vector2i(3, 5),
	"ursula": Vector2i(2, 6)
}


# ==========================================
# AJUSTES VISUAIS INDIVIDUAIS
# ==========================================

# Corrigem o alinhamento dos sprites
# em relação ao centro de cada casa.
#
# X positivo = direita
# X negativo = esquerda
# Y positivo = baixo
# Y negativo = cima
#
# Esses ajustes não alteram a posição
# lógica dos personagens.

var ajustes_visuais: Dictionary = {
	"foracio": Vector2(6, 8),
	"lin_vin": Vector2(2, 8),
	"robersvaldo": Vector2(0, 8),
	"ursula": Vector2(0, 8)
}


# ==========================================
# ESTADO DOS ALIADOS
# ==========================================

# Personagem selecionado atualmente.
var selecionado: String = "foracio"

# Registra quem já se movimentou na rodada.
var movimentos_realizados: Dictionary = {}

# Casas disponíveis para movimento.
#
# Chave = casa
# Valor = quantidade de passos necessários
var alcancaveis: Dictionary = {}

# Guarda a casa anterior de cada destino.
# Utilizado para reconstruir o caminho.
var anteriores: Dictionary = {}

# Indica se algum aliado está se movimentando.
var em_movimento: bool = false


# ==========================================
# DIREÇÕES PERMITIDAS
# ==========================================

# A movimentação é limitada a uma única
# direção por ação.
#
# Não permitimos curvas no caminho.
#
# O MOV continua determinando quantas
# casas podem ser percorridas.

const DIRECOES = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1)
]


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready() -> void:

	# Mantém os aliados acima da grade.
	z_index = 3

	# Personagens mais abaixo aparecem
	# visualmente na frente dos demais.
	y_sort_enabled = true

	# O texto não deve bloquear cliques.
	info_unidade.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Posiciona os personagens nas casas.
	posicionar_personagens()

	# Libera a movimentação inicial.
	reiniciar_movimentos()


# ==========================================
# POSICIONAMENTO VISUAL
# ==========================================

func posicionar_personagens() -> void:

	for id in personagens:

		var sprite: Sprite2D = personagens[id]
		var celula: Vector2i = casas[id]

		# Obtém o centro lógico da casa.
		var centro: Vector2 = grade.centro_casa(
			celula.x,
			celula.y
		)

		# Converte coordenadas da Grade
		# para coordenadas locais de Aliados.
		sprite.position = to_local(
			grade.to_global(centro)
		)

		# Preserva a estética pixel art.
		sprite.texture_filter = (
			CanvasItem.TEXTURE_FILTER_NEAREST
		)

		sprite.centered = true

		# Ajusta a base da imagem do personagem.
		if sprite.texture != null:

			# Descobre a altura de um único frame
			# da folha de sprites.
			var altura_quadro: float = (
				sprite.texture.get_size().y
				/ float(maxi(sprite.vframes, 1))
			)

			# Posiciona a parte inferior do frame
			# sobre o ponto de referência da casa.
			sprite.offset = Vector2(
				0,
				-altura_quadro / 2.0
			)

		# Aplica o ajuste visual individual.
		# Utilizamos position para que a escala
		# do Sprite2D não reduza o deslocamento.
		sprite.position += ajustes_visuais.get(
			id,
			Vector2.ZERO
		)


# ==========================================
# VERIFICAR LIMITES DO TABULEIRO
# ==========================================

# Retorna true quando uma casa está
# dentro das dimensões da grade.

func casa_valida(celula: Vector2i) -> bool:

	return (
		celula.x >= 0
		and celula.y >= 0
		and celula.x < grade.colunas
		and celula.y < grade.linhas
	)


# ==========================================
# VERIFICAR OCUPAÇÃO POR ALIADOS
# ==========================================

# Retorna o ID do aliado que ocupa uma casa.
#
# Personagens derrotados não bloqueiam
# a movimentação.
#
# Se a casa estiver livre, retorna "".

func unidade_na_casa(
	celula: Vector2i
) -> String:

	for id in casas:

		# NOVO:
		# Ignora personagens derrotados.
		if not Party.membro_esta_vivo(id):
			continue

		if casas[id] == celula:
			return id

	return ""


# ==========================================
# CALCULAR ALCANCE DE MOVIMENTO
# ==========================================

# O alcance depende do MOV armazenado
# nos DadosPersonagem da Party.
#
# A movimentação deve seguir uma das
# quatro direções sem realizar curvas.
#
# O movimento termina ao encontrar:
# - limite de MOV;
# - borda da grade;
# - outro aliado vivo;
# - um inimigo vivo.

func calcular_alcance() -> void:

	# Limpa os destinos anteriores.
	alcancaveis.clear()
	anteriores.clear()

	# Personagens derrotados não podem andar.
	if not Party.membro_esta_vivo(selecionado):

		queue_redraw()
		return

	# Impede andar novamente nesta rodada.
	if movimentos_realizados.get(
		selecionado,
		false
	):

		queue_redraw()
		return

	# Obtém os atributos reais do personagem.
	var atributos: AtributosCombate = (
		Party.obter_atributos(selecionado)
	)

	if atributos == null or atributos.dados == null:

		queue_redraw()
		return

	# Quantidade máxima de casas.
	var limite: int = (
		atributos.dados.movimento_tatico
	)

	# Posição atual do personagem.
	var inicio: Vector2i = casas[selecionado]

	# Percorre as quatro direções da grade.
	for direcao in DIRECOES:

		# Avança uma casa por vez.
		for passo in range(1, limite + 1):

			var proxima: Vector2i = (
				inicio + direcao * passo
			)

			# Impede sair do tabuleiro.
			if not casa_valida(proxima):
				break

			# Verifica se existe outro aliado vivo.
			var ocupante: String = (
				unidade_na_casa(proxima)
			)

			if ocupante != "":
				break

			# Verifica se existe um inimigo vivo.
			# Inimigos também bloqueiam caminhos.
			if inimigos.inimigo_na_casa(proxima) != "":
				break

			# Registra a casa alcançável.
			alcancaveis[proxima] = passo

			# Guarda a casa anterior.
			# Isso permitirá reconstruir
			# a trajetória sem curvas.
			if passo == 1:

				anteriores[proxima] = inicio

			else:

				anteriores[proxima] = (
					inicio + direcao * (passo - 1)
				)

	# Atualiza os destaques da grade.
	queue_redraw()


# ==========================================
# FORMATO DE UMA CASA
# ==========================================

# Retorna os quatro vértices de uma casa
# da grade oblíqua.
#
# Utilizamos as configurações de tamanho
# e inclinação do nó Grade.

func poligono_casa(
	celula: Vector2i
) -> PackedVector2Array:

	var inicio: Vector2 = grade.posicao_casa(
		celula.x,
		celula.y
	)

	var largura: float = grade.largura_casa
	var altura: float = grade.altura_casa
	var inclinar: float = grade.inclinacao

	return PackedVector2Array([
		inicio,
		inicio + Vector2(largura, 0),
		inicio + Vector2(
			largura - inclinar,
			altura
		),
		inicio + Vector2(
			-inclinar,
			altura
		)
	])


# ==========================================
# DESENHAR DESTAQUES DAS CASAS
# ==========================================

func _draw() -> void:

	# Casas verdes indicam onde o
	# personagem pode se movimentar.
	for celula in alcancaveis:

		desenhar_destaque(
			celula,
			Color(0.12, 0.85, 0.35, 0.35),
			Color(0.3, 1.0, 0.5, 0.85)
		)

	# A casa do selecionado fica amarela.
	if casas.has(selecionado):

		# Não destaca personagens derrotados.
		if Party.membro_esta_vivo(selecionado):

			desenhar_destaque(
				casas[selecionado],
				Color(1.0, 0.8, 0.1, 0.4),
				Color("#ffdf64")
			)


# ==========================================
# DESENHAR UMA CASA DESTACADA
# ==========================================

func desenhar_destaque(
	celula: Vector2i,
	preenchimento: Color,
	borda: Color
) -> void:

	# Obtém os pontos do polígono na Grade.
	var pontos_grade: PackedVector2Array = (
		poligono_casa(celula)
	)

	# Converte os pontos para Aliados.
	var pontos := PackedVector2Array()

	for ponto in pontos_grade:

		pontos.append(
			to_local(grade.to_global(ponto))
		)

	# Preenche a casa com transparência.
	draw_colored_polygon(
		pontos,
		preenchimento
	)

	# Fecha o contorno do paralelogramo.
	var contorno := PackedVector2Array([
		pontos[0],
		pontos[1],
		pontos[2],
		pontos[3],
		pontos[0]
	])

	# Desenha o contorno da casa.
	draw_polyline(
		contorno,
		borda,
		1.5
	)


# ==========================================
# ENTRADAS DO JOGADOR
# ==========================================

func _unhandled_input(
	event: InputEvent
) -> void:

	# NOVO:
	# Bloqueia os controles durante:
	# - movimentação de um aliado;
	# - turno dos inimigos;
	# - vitória ou derrota.
	if (
		em_movimento
		or combate.turno_inimigos
		or combate.batalha_encerrada
	):
		return

	# Detecta o clique esquerdo.
	if event is InputEventMouseButton:

		if (
			event.button_index == MOUSE_BUTTON_LEFT
			and event.pressed
		):

			processar_clique()


# ==========================================
# PROCESSAR CLIQUE DO MOUSE
# ==========================================

func processar_clique() -> void:

	# ======================================
	# VERIFICAR MODO DE ATAQUE
	# ======================================

	# Se o jogador escolheu Atacar,
	# o clique será destinado à seleção
	# de um inimigo.
	#
	# Não permitimos selecionar aliados
	# ou movimentar durante essa escolha.
	if combate.modo_ataque:

		combate.tentar_atacar_no_clique(
			get_global_mouse_position()
		)

		get_viewport().set_input_as_handled()
		return

	# ======================================
	# VERIFICAR CLIQUE NOS SPRITES
	# ======================================

	# Obtém a posição do mouse relativa
	# ao nó Aliados.
	var mouse_local: Vector2 = (
		get_local_mouse_position()
	)

	var encontrado: String = ""
	var menor_distancia: float = 999999.0

	# Percorre os personagens da Party.
	for id in personagens:

		# NOVO:
		# Ignora personagens derrotados.
		if not Party.membro_esta_vivo(id):
			continue

		var sprite: Sprite2D = personagens[id]

		# Centro aproximado do corpo do sprite.
		var centro_visual: Vector2 = (
			sprite.position + Vector2(0, -14)
		)

		# Distância entre o clique e o sprite.
		var diferenca: Vector2 = (
			mouse_local - centro_visual
		)

		# Verifica se o clique está dentro
		# da área aproximada do personagem.
		if (
			absf(diferenca.x) <= 12.0
			and absf(diferenca.y) <= 17.0
		):

			var distancia: float = (
				diferenca.length_squared()
			)

			# Seleciona o sprite mais próximo
			# quando as áreas se sobrepõem.
			if distancia < menor_distancia:

				menor_distancia = distancia
				encontrado = id

	# Seleciona a unidade encontrada.
	if encontrado != "":

		selecionar_unidade(encontrado)
		return

	# ======================================
	# VERIFICAR CLIQUE NAS CASAS
	# ======================================

	# Converte a posição do mouse
	# para as coordenadas da Grade.
	var mouse_grade: Vector2 = (
		grade.get_local_mouse_position()
	)

	# Percorre todas as casas do tabuleiro.
	for linha in range(grade.linhas):

		for coluna in range(grade.colunas):

			var celula := Vector2i(
				coluna,
				linha
			)

			# Verifica se o clique aconteceu
			# dentro do paralelogramo da casa.
			if Geometry2D.is_point_in_polygon(
				mouse_grade,
				poligono_casa(celula)
			):

				# Verifica se a casa possui
				# um aliado vivo.
				var ocupante: String = (
					unidade_na_casa(celula)
				)

				# Seleciona o aliado encontrado.
				if ocupante != "":

					selecionar_unidade(ocupante)
					return

				# Se a casa estiver disponível,
				# inicia a movimentação.
				if alcancaveis.has(celula):

					iniciar_movimento(celula)
					return

				return


# ==========================================
# SELECIONAR PERSONAGEM
# ==========================================

func selecionar_unidade(id: String) -> void:

	# Verifica se o personagem existe.
	if not casas.has(id):
		return

	# NOVO:
	# Personagens derrotados não podem
	# voltar a ser selecionados.
	if not Party.membro_esta_vivo(id):
		return

	# Atualiza o selecionado.
	selecionado = id

	# Recalcula o alcance em linha reta.
	calcular_alcance()

	# Atualiza a interface de atributos.
	atualizar_informacoes()

	# Marca o clique como processado.
	get_viewport().set_input_as_handled()


# ==========================================
# RECONSTRUIR CAMINHO
# ==========================================

# Recupera todas as casas entre a posição
# inicial do personagem e seu destino.
#
# Como utilizamos movimento em linha reta,
# o caminho não realiza curvas.

func construir_caminho(
	destino: Vector2i
) -> Array[Vector2i]:

	var caminho: Array[Vector2i] = []

	# O destino precisa estar alcançável.
	if not alcancaveis.has(destino):
		return caminho

	var atual: Vector2i = destino
	var inicio: Vector2i = casas[selecionado]

	# Reconstrói as casas do caminho
	# seguindo os registros anteriores.
	while atual != inicio:

		# Adiciona a casa ao início da lista.
		caminho.push_front(atual)

		# Evita caminhos incompletos.
		if not anteriores.has(atual):

			caminho.clear()
			return caminho

		atual = anteriores[atual]

	return caminho


# ==========================================
# INICIAR MOVIMENTAÇÃO
# ==========================================

func iniciar_movimento(
	destino: Vector2i
) -> void:

	# Não movimenta durante a fase inimiga
	# nem após o encerramento da batalha.
	if combate.turno_inimigos:
		return

	if combate.batalha_encerrada:
		return

	# Não movimenta enquanto escolhemos
	# um alvo para atacar.
	if combate.modo_ataque:
		return

	# Não movimenta unidades derrotadas.
	if not Party.membro_esta_vivo(selecionado):
		return

	# Impede utilizar o MOV duas vezes.
	if movimentos_realizados.get(
		selecionado,
		false
	):
		return

	# Só permite casas disponíveis.
	if not alcancaveis.has(destino):
		return

	# Recupera o caminho até o destino.
	var caminho: Array[Vector2i] = (
		construir_caminho(destino)
	)

	if caminho.is_empty():
		return

	# Impede novos comandos durante a animação.
	em_movimento = true

	# Guarda quem está se movimentando.
	var id: String = selecionado
	var sprite: Sprite2D = personagens[id]

	# Remove os destaques verdes.
	alcancaveis.clear()
	queue_redraw()

	# Cria a animação de movimento.
	var tween: Tween = create_tween()

	tween.set_trans(Tween.TRANS_LINEAR)

	# Percorre cada casa sequencialmente.
	for passo in caminho:

		# Obtém o centro lógico da casa.
		var centro: Vector2 = grade.centro_casa(
			passo.x,
			passo.y
		)

		# Converte para a posição de Aliados.
		var destino_local: Vector2 = to_local(
			grade.to_global(centro)
		)

		# Preserva o ajuste visual do sprite.
		destino_local += ajustes_visuais.get(
			id,
			Vector2.ZERO
		)

		# Anima o deslocamento até a próxima casa.
		tween.tween_property(
			sprite,
			"position",
			destino_local,
			0.15
		)

	# Ao terminar a animação,
	# registra a nova posição lógica.
	tween.finished.connect(
		finalizar_movimento.bind(id, destino)
	)

	get_viewport().set_input_as_handled()


# ==========================================
# FINALIZAR MOVIMENTAÇÃO
# ==========================================

func finalizar_movimento(
	id: String,
	destino: Vector2i
) -> void:

	# Atualiza a posição lógica na grade.
	casas[id] = destino

	# Marca o movimento como utilizado.
	movimentos_realizados[id] = true

	# Libera os controles.
	em_movimento = false

	# Recalcula o alcance.
	calcular_alcance()

	# Atualiza as informações.
	atualizar_informacoes()

	# Atualiza o destaque visual.
	queue_redraw()

	print(
		id,
		" terminou na casa ",
		destino
	)


# ==========================================
# RESTAURAR MOVIMENTOS
# ==========================================

# Chamado pelo gerenciador do combate
# no início de uma nova rodada.
#
# Não altera a posição dos personagens.

func reiniciar_movimentos() -> void:

	# Limpa os movimentos da rodada anterior.
	movimentos_realizados.clear()

	# Libera o MOV de cada integrante.
	for id in personagens:

		movimentos_realizados[id] = false

	# Atualiza os destinos disponíveis.
	calcular_alcance()

	# Atualiza o painel inferior.
	atualizar_informacoes()

	queue_redraw()

	print("Movimentos dos aliados restaurados.")


# ==========================================
# ATUALIZAR INFORMAÇÕES DA UNIDADE
# ==========================================

func atualizar_informacoes() -> void:

	# Obtém os atributos reais do selecionado.
	var atributos: AtributosCombate = (
		Party.obter_atributos(selecionado)
	)

	if atributos == null or atributos.dados == null:

		info_unidade.text = "Sem atributos."
		return

	var dados: DadosPersonagem = atributos.dados

	# Estado do movimento atual.
	var estado: String = "Disponível"

	if movimentos_realizados.get(
		selecionado,
		false
	):

		estado = "Utilizado"

	# Exibe o estado caso esteja derrotado.
	if not atributos.esta_vivo():

		estado = "Derrotado"

	# Atualiza a interface.
	info_unidade.text = (
        "%s | PV %d/%d | MOV %d | Movimento: %s"
	) % [
		dados.nome,
		atributos.vida_atual,
		dados.vida_maxima,
		dados.movimento_tatico,
		estado
	]

	print(info_unidade.text)
