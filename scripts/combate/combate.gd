
extends Node2D

# ==========================================
# TALES OF AURORA
# GERENCIADOR DE COMBATE
# Etapa 36 - Animações de ataque
# Godot 4.5.1
# ==========================================


# ==========================================
# REFERÊNCIAS
# ==========================================

@onready var grade = $Campo/Grade
@onready var aliados = $Campo/Aliados
@onready var inimigos = $Campo/Inimigos

# Gerenciador dos efeitos visuais de dano.
@onready var efeitos = $Campo/EfeitosCombate

# Gerenciador das animações de ataque.
@onready var animacoes = $Campo/AnimacoesCombate

# Interface do combate.
@onready var interface = $InterfaceCombate

@onready var painel_superior: Panel = (
	$InterfaceCombate/PainelSuperior
)

@onready var painel_inferior: Panel = (
	$InterfaceCombate/PainelInferior
)

@onready var nome_turno: Label = (
	$InterfaceCombate/NomeTurno
)

@onready var info_unidade: Label = (
	$InterfaceCombate/InfoUnidade
)

@onready var botao_fim_turno: Button = (
	$InterfaceCombate/BotaoFimTurno
)


# ==========================================
# BOTÕES
# ==========================================

var botao_atacar: Button
var botao_defender: Button

# Botão exibido quando a equipe é derrotada.
var botao_voltar_mapa: Button

# ==========================================
# ESTADO DA BATALHA
# ==========================================

var rodada: int = 1

# Registra quais personagens já realizaram
# uma ação durante a rodada atual.
var acoes_realizadas: Dictionary = {}

# Registra quais personagens estão defendendo.
var defesas_ativas: Dictionary = {}

# Indica que o jogador está escolhendo
# um inimigo para atacar.
var modo_ataque: bool = false

# Controla a fase dos inimigos.
var turno_inimigos: bool = false

# Impede novas ações depois do fim da batalha.
var batalha_encerrada: bool = false

# Mensagem exibida na interface.
var mensagem: String = "Turno dos aliados"


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready() -> void:

	configurar_interface()
	configurar_botoes()
	atualizar_interface()

	print("Batalha iniciada!")
	print("Rodada ", rodada)


# ==========================================
# CONFIGURAR INTERFACE
# ==========================================

func configurar_interface() -> void:

	# Estilo do painel superior.
	var estilo_superior := StyleBoxFlat.new()

	estilo_superior.bg_color = Color(
		0.08, 0.11, 0.17, 0.93
	)

	painel_superior.add_theme_stylebox_override(
		"panel",
		estilo_superior
	)

	# Estilo do painel inferior.
	var estilo_inferior := StyleBoxFlat.new()

	estilo_inferior.bg_color = Color(
		0.08, 0.11, 0.17, 0.95
	)

	painel_inferior.add_theme_stylebox_override(
		"panel",
		estilo_inferior
	)

	# Os painéis não devem bloquear o mouse.
	painel_superior.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	painel_inferior.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Dimensões para a resolução 640 x 360.
	painel_superior.position = Vector2(0, 0)
	painel_superior.size = Vector2(640, 30)

	painel_inferior.position = Vector2(0, 296)
	painel_inferior.size = Vector2(640, 64)

	# Informações da rodada.
	nome_turno.position = Vector2(12, 5)
	nome_turno.size = Vector2(616, 22)

	nome_turno.add_theme_font_size_override(
		"font_size",
		14
	)

	nome_turno.add_theme_color_override(
		"font_color",
		Color.WHITE
	)

	# Informações do personagem selecionado.
	info_unidade.position = Vector2(12, 301)
	info_unidade.size = Vector2(616, 23)

	info_unidade.add_theme_font_size_override(
		"font_size",
		13
	)

	info_unidade.add_theme_color_override(
		"font_color",
		Color.WHITE
	)

	# Os textos também não bloqueiam o mouse.
	nome_turno.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	info_unidade.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)


# ==========================================
# CONFIGURAR BOTÕES
# ==========================================

func configurar_botoes() -> void:

	# ======================================
	# BOTÃO ATACAR
	# ======================================

	botao_atacar = Button.new()

	botao_atacar.name = "BotaoAtacar"
	botao_atacar.text = "Atacar"
	botao_atacar.position = Vector2(12, 328)
	botao_atacar.size = Vector2(90, 28)

	interface.add_child(botao_atacar)

	botao_atacar.pressed.connect(
		alternar_modo_ataque
	)

	# ======================================
	# BOTÃO DEFENDER
	# ======================================

	botao_defender = Button.new()

	botao_defender.name = "BotaoDefender"
	botao_defender.text = "Defender"
	botao_defender.position = Vector2(112, 328)
	botao_defender.size = Vector2(110, 28)

	interface.add_child(botao_defender)

	botao_defender.pressed.connect(
		executar_defesa
	)

	# ======================================
	# BOTÃO FIM DO TURNO
	# ======================================

	botao_fim_turno.text = "Fim do turno"

	botao_fim_turno.position = Vector2(484, 328)
	botao_fim_turno.size = Vector2(144, 28)

	botao_fim_turno.pressed.connect(
		encerrar_rodada
	)

	# ======================================
	# BOTÃO VOLTAR AO MAPA
	# ======================================

	botao_voltar_mapa = Button.new()

	botao_voltar_mapa.name = "BotaoVoltarMapa"
	botao_voltar_mapa.text = "Voltar ao mapa"
	botao_voltar_mapa.position = Vector2(340, 328)
	botao_voltar_mapa.size = Vector2(130, 28)

	interface.add_child(botao_voltar_mapa)

	# O botão começa escondido.
	botao_voltar_mapa.hide()

	botao_voltar_mapa.pressed.connect(
		voltar_ao_mapa
	)

# ==========================================
# ATIVAR OU CANCELAR ATAQUE
# ==========================================

func alternar_modo_ataque() -> void:

	if batalha_encerrada or turno_inimigos:
		return

	if aliados.em_movimento:
		return

	var id: String = aliados.selecionado

	# Uma ação por personagem em cada rodada.
	if acoes_realizadas.get(id, false):
		return

	if not Party.membro_esta_vivo(id):
		return

	# Alterna entre selecionar e cancelar o ataque.
	modo_ataque = not modo_ataque

	if modo_ataque:
		mensagem = "Clique no inimigo para atacar"
	else:
		mensagem = "Ataque cancelado"

	atualizar_interface()


# ==========================================
# ATACAR INIMIGO CLICADO
# ==========================================

func tentar_atacar_no_clique(
	ponto_global: Vector2
) -> void:

	# ======================================
	# VERIFICAÇÕES INICIAIS
	# ======================================

	if not modo_ataque or batalha_encerrada:
		return

	if turno_inimigos or aliados.em_movimento:
		return

	# Procura o inimigo diretamente sob o mouse.
	var alvo: String = inimigos.inimigo_no_ponto(
		ponto_global
	)

	# Se o clique não atingiu o marcador,
	# também verifica se atingiu a casa do inimigo.
	if alvo == "":

		var ponto_grade: Vector2 = grade.to_local(
			ponto_global
		)

		for linha in range(grade.linhas):

			for coluna in range(grade.colunas):

				var celula := Vector2i(
					coluna,
					linha
				)

				if Geometry2D.is_point_in_polygon(
					ponto_grade,
					aliados.poligono_casa(celula)
				):

					alvo = inimigos.inimigo_na_casa(
						celula
					)

					if alvo != "":
						break

			if alvo != "":
				break

	# Nenhum inimigo foi selecionado.
	if alvo == "":

		mensagem = "Selecione um inimigo"
		atualizar_interface()
		return

	# Confirma que o inimigo ainda existe.
	if not inimigos.unidades.has(alvo):
		return

	# ======================================
	# IDENTIFICAR ATACANTE
	# ======================================

	var id: String = aliados.selecionado

	# Verifica se já utilizou sua ação.
	if acoes_realizadas.get(id, false):
		return

	# Obtém os atributos do personagem.
	var atributos: AtributosCombate = (
		Party.obter_atributos(id)
	)

	if atributos == null or atributos.dados == null:
		return

	if not atributos.esta_vivo():
		return

	# ======================================
	# VERIFICAR ALCANCE
	# ======================================

	var casa_aliado: Vector2i = aliados.casas[id]

	var dados_inimigo: Dictionary = (
		inimigos.unidades[alvo]
	)

	var casa_inimigo: Vector2i = (
		dados_inimigo["casa"]
	)

	# Calcula a distância Manhattan entre as casas.
	var distancia: int = (
		absi(casa_aliado.x - casa_inimigo.x)
		+ absi(casa_aliado.y - casa_inimigo.y)
	)

	var alcance: int = (
		atributos.dados.alcance_ataque
	)

	# Impede ataques fora do alcance.
	if distancia > alcance:

		mensagem = (
			"Fora do alcance! Dist: %d | ALC: %d"
			% [distancia, alcance]
		)

		atualizar_interface()
		return

	# ======================================
	# PREPARAR ATAQUE
	# ======================================

	# Guarda o valor do ataque antes da animação.
	var ataque: int = atributos.dados.ataque

	# Encerra o modo de seleção de alvo.
	modo_ataque = false

	# Bloqueia os comandos enquanto o ataque
	# e sua animação estiverem acontecendo.
	aliados.em_movimento = true

	# Esconde temporariamente as casas verdes.
	aliados.alcancaveis.clear()
	aliados.queue_redraw()

	atualizar_interface()

	# ======================================
	# EXECUTAR ANIMAÇÃO
	# ======================================

	# Verifica se o controlador existe
	# e se possui os métodos necessários.
	if (
		is_instance_valid(animacoes)
		and animacoes.has_method("obter_folha")
		and animacoes.has_method("animar_ataque")
	):

		# Verifica se existe uma folha de animação
		# atribuída para este personagem.
		var folha: Texture2D = (
			animacoes.obter_folha(id)
		)

		# Só aguarda a animação quando existe
		# um spritesheet disponível.
		if folha != null:

			await animacoes.animar_ataque(
				id,
				casa_inimigo
			)

	# ======================================
	# APLICAR DANO
	# ======================================

	# O dano só acontece depois da animação.
	var dano: int = inimigos.receber_dano(
		alvo,
		ataque
	)

	# Reação visual do pinguim ao receber o golpe.
	if dano > 0:
		await inimigos.animar_dano(alvo)

	# ======================================
	# EFEITO VISUAL DO ATAQUE
	# ======================================

	if dano > 0:

		# Obtém a posição visual atual do inimigo.
		var posicao_local: Vector2 = (
			inimigos.posicoes_visuais[alvo]
		)

		# Converte a posição para coordenadas globais.
		var posicao_efeito: Vector2 = (
			inimigos.to_global(posicao_local)
			+ Vector2(0, -35)
		)

		# Exibe o número de dano amarelo.
		efeitos.mostrar_dano(
			posicao_efeito,
			dano,
			false
		)

		# Faz o marcador inimigo piscar.
		efeitos.piscar_impacto(inimigos)

	# ======================================
	# CONCLUIR ATAQUE
	# ======================================

	# Registra que o personagem já atacou.
	acoes_realizadas[id] = true

	# Atualiza os dados do inimigo.
	dados_inimigo = inimigos.unidades[alvo]

	# Prepara a mensagem do resultado.
	mensagem = (
		"%s causou %d de dano! Inimigo: %d PV"
	) % [
		atributos.dados.nome,
		dano,
		int(dados_inimigo["vida"])
	]

	print(mensagem)

	# Libera os comandos novamente.
	aliados.em_movimento = false

	# ======================================
	# VERIFICAR VITÓRIA
	# ======================================

	if inimigos.todos_derrotados():

		batalha_encerrada = true

		mensagem = "VITORIA! Todos os inimigos derrotados"

		aliados.alcancaveis.clear()
		aliados.queue_redraw()

		print("Vitoria!")

		atualizar_interface()

		# Só volta ao mapa se a batalha veio de um encontro.
		if GerenciadorJogo.batalha_iniciada_por_encontro:

			GerenciadorJogo.registrar_vitoria()

			await get_tree().create_timer(1.5).timeout

			# A equipe descansa antes de seguir.
			Party.restaurar_equipe()

			get_tree().change_scene_to_file(
				"res://cenas/exploracao/mundo.tscn"
			)

		return

	atualizar_interface()

# ==========================================
# DEFENDER
# ==========================================

func executar_defesa() -> void:

	if batalha_encerrada or turno_inimigos:
		return

	if aliados.em_movimento or modo_ataque:
		return

	var id: String = aliados.selecionado

	# Verifica se já utilizou a ação.
	if acoes_realizadas.get(id, false):
		return

	var atributos: AtributosCombate = (
		Party.obter_atributos(id)
	)

	if atributos == null or atributos.dados == null:
		return

	if not atributos.esta_vivo():
		return

	# Registra a postura defensiva.
	defesas_ativas[id] = true

	# Defender consome a ação da rodada.
	acoes_realizadas[id] = true

	# Também encerra o movimento do personagem.
	aliados.movimentos_realizados[id] = true

	aliados.calcular_alcance()
	aliados.atualizar_informacoes()

	mensagem = (
		"%s esta defendendo"
		% atributos.dados.nome
	)

	atualizar_interface()


# ==========================================
# ENCERRAR TURNO DOS ALIADOS
# ==========================================

func encerrar_rodada() -> void:

	if batalha_encerrada or turno_inimigos:
		return

	if aliados.em_movimento:
		return

	# Começa a fase dos inimigos.
	turno_inimigos = true
	modo_ataque = false

	# Esconde os destinos dos aliados.
	aliados.alcancaveis.clear()
	aliados.queue_redraw()

	mensagem = "Turno dos inimigos"

	atualizar_interface()

	# Aguarda todas as ações inimigas.
	await executar_turno_dos_inimigos()


# ==========================================
# VERIFICAR ALIADOS VIVOS
# ==========================================

func existem_aliados_vivos() -> bool:

	for id in aliados.casas:

		if Party.membro_esta_vivo(id):
			return true

	return false


# ==========================================
# ESCOLHER ALVO DO INIMIGO
# ==========================================

func escolher_alvo_em_alcance(
	casa_inimigo: Vector2i,
	alcance: int
) -> String:

	var melhor_alvo: String = ""
	var menor_distancia: int = 999999

	# Procura um aliado vivo próximo.
	for id in aliados.casas:

		if not Party.membro_esta_vivo(id):
			continue

		var casa_aliado: Vector2i = (
			aliados.casas[id]
		)

		# Calcula a distância Manhattan.
		var distancia: int = (
			absi(casa_inimigo.x - casa_aliado.x)
			+ absi(casa_inimigo.y - casa_aliado.y)
		)

		# Guarda o aliado mais próximo
		# que esteja dentro do alcance.
		if (
			distancia <= alcance
			and distancia < menor_distancia
		):

			menor_distancia = distancia
			melhor_alvo = id

	return melhor_alvo


# ==========================================
# TURNO AUTOMÁTICO DOS INIMIGOS
# ==========================================

func executar_turno_dos_inimigos() -> void:

	# Percorre todos os inimigos cadastrados.
	for chave in inimigos.unidades.keys():

		var id: String = str(chave)

		var dados: Dictionary = (
			inimigos.unidades[id]
		)

		# Inimigos derrotados não agem.
		if int(dados["vida"]) <= 0:
			continue

		# Verifica se ainda existem aliados vivos.
		if not existem_aliados_vivos():

			finalizar_derrota()
			return

		mensagem = (
			"%s esta escolhendo uma acao..."
			% dados["nome"]
		)

		atualizar_interface()

		await get_tree().create_timer(0.25).timeout

		var casa_atual: Vector2i = dados["casa"]
		var alcance: int = int(dados["alcance"])

		# Procura um aliado que já esteja ao alcance.
		var alvo: String = escolher_alvo_em_alcance(
			casa_atual,
			alcance
		)

		# ==================================
		# MOVIMENTAÇÃO INIMIGA
		# ==================================

		if alvo == "":

			# Escolhe uma posição melhor para atacar.
			var destino: Vector2i = (
				inimigos.escolher_destino(
					id,
					aliados.casas
				)
			)

			if destino != casa_atual:

				mensagem = (
					"%s esta se aproximando!"
					% dados["nome"]
				)

				atualizar_interface()

				# Aguarda a movimentação terminar.
				await inimigos.mover_ate(
					id,
					destino
				)

			# Atualiza os dados e a posição do inimigo.
			dados = inimigos.unidades[id]
			casa_atual = dados["casa"]

			# Verifica novamente se algum aliado
			# entrou no alcance depois do movimento.
			alvo = escolher_alvo_em_alcance(
				casa_atual,
				alcance
			)

		# ==================================
		# ATAQUE INIMIGO
		# ==================================

		if alvo != "":

			await atacar_aliado(id, alvo)

		else:

			mensagem = (
				"%s nao alcancou nenhum aliado"
				% dados["nome"]
			)

		atualizar_interface()

		# Permite visualizar o resultado da ação.
		await get_tree().create_timer(0.45).timeout

		# Verifica se a equipe foi derrotada.
		if not existem_aliados_vivos():

			finalizar_derrota()
			return

	# ======================================
	# PRÓXIMA RODADA
	# ======================================

	if batalha_encerrada:
		return

	rodada += 1

	# Encerra as posturas defensivas.
	defesas_ativas.clear()

	# Restaura as ações dos personagens.
	acoes_realizadas.clear()

	# Devolve o controle aos aliados.
	turno_inimigos = false

	# Libera novamente a movimentação.
	aliados.reiniciar_movimentos()

	mensagem = "Turno dos aliados"

	atualizar_interface()

	print("Inicio da rodada ", rodada)


# ==========================================
# INIMIGO ATACAR ALIADO
# ==========================================

func atacar_aliado(
	id_inimigo: String,
	id_aliado: String
) -> void:

	var dados_inimigo: Dictionary = (
		inimigos.unidades[id_inimigo]
	)

	var atributos: AtributosCombate = (
		Party.obter_atributos(id_aliado)
	)

	if atributos == null or atributos.dados == null:
		return

	if not atributos.esta_vivo():
		return

	# Ataque bruto do inimigo.
	var ataque_bruto: int = (
		int(dados_inimigo["ataque"])
	)

	# Verifica se o aliado está defendendo.
	var defendendo: bool = (
		defesas_ativas.get(id_aliado, false)
	)

	# Defender reduz o ataque bruto pela metade.
	if defendendo:

		ataque_bruto = maxi(
			1,
			ceili(float(ataque_bruto) * 0.5)
		)

	# Anima o pinguim antes de aplicar o dano.
	await inimigos.animar_ataque(id_inimigo)

	# Guarda a vida antes do ataque.
	var vida_anterior: int = (
		atributos.vida_atual
	)

	# Aplica o dano através do gerenciador Party.
	Party.causar_dano(
		id_aliado,
		ataque_bruto
	)

	# Calcula o dano efetivamente sofrido.
	var dano_real: int = (
		vida_anterior - atributos.vida_atual
	)

	# ======================================
	# EFEITO VISUAL DO ATAQUE INIMIGO
	# ======================================

	# Obtém o Sprite2D atingido.
	var sprite: Sprite2D = (
		aliados.personagens[id_aliado]
	)

	if dano_real > 0:

		# Posição do personagem na arena.
		var posicao_efeito: Vector2 = (
			sprite.global_position
			+ Vector2(0, -30)
		)

		# Exibe o dano vermelho flutuante.
		efeitos.mostrar_dano(
			posicao_efeito,
			dano_real,
			true
		)

		# Faz o personagem piscar.
		efeitos.piscar_impacto(sprite)

	# ======================================
	# MENSAGEM DO ATAQUE
	# ======================================

	mensagem = (
		"%s atacou %s! Dano: %d"
	) % [
		dados_inimigo["nome"],
		atributos.dados.nome,
		dano_real
	]

	if defendendo:
		mensagem += " (Defendendo)"

	print(mensagem)

	# ======================================
	# PERSONAGEM DERROTADO
	# ======================================

	if not atributos.esta_vivo():

		# Esconde o sprite derrotado.
		sprite.hide()

		print(
			atributos.dados.nome,
			" foi derrotado!"
		)

		# Se era o personagem selecionado,
		# procura outro aliado que ainda esteja vivo.
		if aliados.selecionado == id_aliado:

			for outro_id in aliados.casas:

				if Party.membro_esta_vivo(outro_id):

					aliados.selecionado = outro_id
					break

	# Atualiza as informações da equipe.
	aliados.atualizar_informacoes()


# ==========================================
# DERROTA DA EQUIPE
# ==========================================

func finalizar_derrota() -> void:

	batalha_encerrada = true
	turno_inimigos = false
	modo_ataque = false

	mensagem = "DERROTA! Toda a equipe foi derrotada"

	aliados.alcancaveis.clear()
	aliados.queue_redraw()

	atualizar_interface()

	botao_voltar_mapa.show()

	print("Derrota da equipe.")

# ==========================================
# VOLTAR AO MAPA APÓS A DERROTA
# ==========================================

func voltar_ao_mapa() -> void:

	# Impede o retorno caso a batalha ainda esteja ativa.
	if not batalha_encerrada:
		return

	# Equipe recuperada para não travar no mapa.
	Party.restaurar_equipe()

	get_tree().change_scene_to_file(
		"res://cenas/exploracao/mundo.tscn"
	)


# ==========================================
# ATUALIZAR HUD
# ==========================================

func atualizar_interface() -> void:

	# Texto superior da batalha.
	var texto: String = (
		"Rodada %d | %s"
		% [rodada, mensagem]
	)

	if nome_turno.text != texto:
		nome_turno.text = texto

	var id: String = aliados.selecionado

	# Verifica se o personagem já utilizou sua ação.
	var acao_usada: bool = (
		acoes_realizadas.get(id, false)
	)

	# Verifica se o personagem pode agir.
	var pode_agir: bool = (
		not batalha_encerrada
		and not turno_inimigos
		and not aliados.em_movimento
		and not acao_usada
		and Party.membro_esta_vivo(id)
	)

	# O botão Atacar também permite cancelar
	# o modo de seleção de alvo.
	if modo_ataque:
		botao_atacar.text = "Cancelar"
	else:
		botao_atacar.text = "Atacar"

	botao_atacar.disabled = not pode_agir

	botao_defender.disabled = (
		not pode_agir or modo_ataque
	)

	# Impede encerrar o turno durante
	# a fase inimiga ou uma animação.
	botao_fim_turno.disabled = (
		batalha_encerrada
		or turno_inimigos
		or aliados.em_movimento
	)


# ==========================================
# ATUALIZAÇÃO DA INTERFACE
# ==========================================

func _process(_delta: float) -> void:

	atualizar_interface()
