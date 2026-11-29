
extends Node2D

# ==========================================
# TALES OF AURORA
# GERENCIADOR DE COMBATE
# Etapa 34: Turno automático dos inimigos
# Godot 4.5.1
# ==========================================


# ==========================================
# REFERÊNCIAS DA CENA
# ==========================================

@onready var grade = $Campo/Grade
@onready var aliados = $Campo/Aliados
@onready var inimigos = $Campo/Inimigos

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


# ==========================================
# ESTADO DA BATALHA
# ==========================================

var rodada: int = 1

# Personagens que já utilizaram uma ação.
var acoes_realizadas: Dictionary = {}

# Personagens que escolheram Defender.
var defesas_ativas: Dictionary = {}

# Indica se estamos selecionando
# um inimigo para atacar.
var modo_ataque: bool = false

# Bloqueia os comandos dos aliados
# durante a vez dos inimigos.
var turno_inimigos: bool = false

# Fica verdadeiro após vitória ou derrota.
var batalha_encerrada: bool = false

# Mensagem do painel superior.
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

	var estilo_superior := StyleBoxFlat.new()

	estilo_superior.bg_color = Color(
		0.08, 0.11, 0.17, 0.93
	)

	painel_superior.add_theme_stylebox_override(
		"panel",
		estilo_superior
	)

	var estilo_inferior := StyleBoxFlat.new()

	estilo_inferior.bg_color = Color(
		0.08, 0.11, 0.17, 0.95
	)

	painel_inferior.add_theme_stylebox_override(
		"panel",
		estilo_inferior
	)

	painel_superior.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	painel_inferior.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	painel_superior.position = Vector2(0, 0)
	painel_superior.size = Vector2(640, 30)

	painel_inferior.position = Vector2(0, 296)
	painel_inferior.size = Vector2(640, 64)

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

	# Botão Atacar.
	botao_atacar = Button.new()
	botao_atacar.name = "BotaoAtacar"
	botao_atacar.text = "Atacar"
	botao_atacar.position = Vector2(12, 328)
	botao_atacar.size = Vector2(90, 28)

	interface.add_child(botao_atacar)

	botao_atacar.pressed.connect(
		alternar_modo_ataque
	)

	# Botão Defender.
	botao_defender = Button.new()
	botao_defender.name = "BotaoDefender"
	botao_defender.text = "Defender"
	botao_defender.position = Vector2(112, 328)
	botao_defender.size = Vector2(110, 28)

	interface.add_child(botao_defender)

	botao_defender.pressed.connect(
		executar_defesa
	)

	# Botão que encerra o turno dos aliados.
	botao_fim_turno.text = "Fim do turno"
	botao_fim_turno.position = Vector2(484, 328)
	botao_fim_turno.size = Vector2(144, 28)

	botao_fim_turno.pressed.connect(
		encerrar_rodada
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

	if acoes_realizadas.get(id, false):
		return

	if not Party.membro_esta_vivo(id):
		return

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

	if not modo_ataque or batalha_encerrada:
		return

	if turno_inimigos or aliados.em_movimento:
		return

	# Procura primeiro o marcador inimigo.
	var alvo: String = inimigos.inimigo_no_ponto(
		ponto_global
	)

	# Caso necessário, procura a casa clicada.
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

	if alvo == "":
		mensagem = "Selecione um inimigo"
		atualizar_interface()
		return

	var id: String = aliados.selecionado

	if acoes_realizadas.get(id, false):
		return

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

	var casa_aliado: Vector2i = (
		aliados.casas[id]
	)

	var dados_inimigo: Dictionary = (
		inimigos.unidades[alvo]
	)

	var casa_inimigo: Vector2i = (
		dados_inimigo["casa"]
	)

	var distancia: int = (
		absi(casa_aliado.x - casa_inimigo.x)
		+ absi(casa_aliado.y - casa_inimigo.y)
	)

	var alcance: int = (
		atributos.dados.alcance_ataque
	)

	if distancia > alcance:

		mensagem = (
            "Fora do alcance! Dist: %d | ALC: %d"
			% [distancia, alcance]
		)

		atualizar_interface()
		return

	# ======================================
	# APLICAR DANO
	# ======================================

	var ataque: int = atributos.dados.ataque

	var dano: int = inimigos.receber_dano(
		alvo,
		ataque
	)

	# Registra a ação como utilizada.
	acoes_realizadas[id] = true

	modo_ataque = false

	dados_inimigo = inimigos.unidades[alvo]

	mensagem = (
        "%s causou %d de dano! Inimigo: %d PV"
	) % [
		atributos.dados.nome,
		dano,
		int(dados_inimigo["vida"])
	]

	print(mensagem)

	# Verifica se todos os inimigos morreram.
	if inimigos.todos_derrotados():

		batalha_encerrada = true
		mensagem = "VITORIA! Todos os inimigos derrotados"

		aliados.alcancaveis.clear()
		aliados.queue_redraw()

		print("Vitoria!")

	atualizar_interface()


# ==========================================
# AÇÃO DEFENDER
# ==========================================

func executar_defesa() -> void:

	if batalha_encerrada or turno_inimigos:
		return

	if aliados.em_movimento or modo_ataque:
		return

	var id: String = aliados.selecionado

	if acoes_realizadas.get(id, false):
		return

	var atributos: AtributosCombate = (
		Party.obter_atributos(id)
	)

	if atributos == null or atributos.dados == null:
		return

	if not atributos.esta_vivo():
		return

	# Defender consome a ação do personagem.
	defesas_ativas[id] = true
	acoes_realizadas[id] = true

	# Defender também encerra seu movimento.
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

	# Inicia a fase inimiga.
	turno_inimigos = true
	modo_ataque = false

	# Remove os destinos verdes dos aliados.
	aliados.alcancaveis.clear()
	aliados.queue_redraw()

	mensagem = "Turno dos inimigos"
	atualizar_interface()

	# Aguarda a inteligência artificial.
	await executar_turno_dos_inimigos()


# ==========================================
# VERIFICAR SE RESTAM ALIADOS VIVOS
# ==========================================

func existem_aliados_vivos() -> bool:

	for id in aliados.casas:

		if Party.membro_esta_vivo(id):
			return true

	return false


# ==========================================
# ESCOLHER ALVO PARA O INIMIGO
# ==========================================

# Procura um aliado vivo dentro do ALC.
#
# Se houver vários, escolhe o mais próximo.
func escolher_alvo_em_alcance(
	casa_inimigo: Vector2i,
	alcance: int
) -> String:

	var melhor_alvo: String = ""
	var menor_distancia: int = 999999

	for id in aliados.casas:

		if not Party.membro_esta_vivo(id):
			continue

		var casa_aliado: Vector2i = (
			aliados.casas[id]
		)

		var distancia: int = (
			absi(casa_inimigo.x - casa_aliado.x)
			+ absi(casa_inimigo.y - casa_aliado.y)
		)

		if (
			distancia <= alcance
			and distancia < menor_distancia
		):

			menor_distancia = distancia
			melhor_alvo = id

	return melhor_alvo


# ==========================================
# EXECUTAR TURNO DOS INIMIGOS
# ==========================================

func executar_turno_dos_inimigos() -> void:

	# Percorre todos os inimigos cadastrados.
	# A estrutura suporta mais de um inimigo
	# quando adicionarmos novas unidades.
	for chave in inimigos.unidades.keys():

		var id: String = str(chave)

		var dados: Dictionary = (
			inimigos.unidades[id]
		)

		# Inimigos derrotados não agem.
		if int(dados["vida"]) <= 0:
			continue

		if not existem_aliados_vivos():
			finalizar_derrota()
			return

		mensagem = (
            "%s esta escolhendo uma acao..."
			% dados["nome"]
		)
		atualizar_interface()

		await get_tree().create_timer(0.35).timeout

		var casa_atual: Vector2i = dados["casa"]
		var alcance: int = int(dados["alcance"])

		# Verifica se já existe alvo no alcance.
		var alvo: String = escolher_alvo_em_alcance(
			casa_atual,
			alcance
		)

		# ==================================
		# MOVIMENTAR SE NECESSÁRIO
		# ==================================

		if alvo == "":

			# A IA escolhe um destino em linha reta.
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

				# Aguarda a animação terminar.
				await inimigos.mover_ate(
					id,
					destino
				)

			# Atualiza a posição do inimigo.
			dados = inimigos.unidades[id]
			casa_atual = dados["casa"]

			# Verifica novamente o alcance.
			alvo = escolher_alvo_em_alcance(
				casa_atual,
				alcance
			)

		# ==================================
		# REALIZAR ATAQUE
		# ==================================

		if alvo != "":

			atacar_aliado(id, alvo)

		else:

			mensagem = (
                "%s nao alcancou nenhum aliado"
				% dados["nome"]
			)

		atualizar_interface()

		# Pequena pausa para leitura da ação.
		await get_tree().create_timer(0.65).timeout

		# Verifica derrota após o ataque.
		if not existem_aliados_vivos():
			finalizar_derrota()
			return

	# ======================================
	# INICIAR NOVA RODADA
	# ======================================

	if batalha_encerrada:
		return

	rodada += 1

	# Encerra as posturas de defesa.
	defesas_ativas.clear()

	# Restaura ações da equipe.
	acoes_realizadas.clear()

	# Libera o controle dos aliados.
	turno_inimigos = false

	# Restaura o movimento de todos.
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

	var ataque_bruto: int = (
		int(dados_inimigo["ataque"])
	)

	var defendendo: bool = (
		defesas_ativas.get(id_aliado, false)
	)

	# ======================================
	# APLICAR POSTURA DEFENSIVA
	# ======================================

	# Defender reduz o ataque bruto
	# pela metade antes do cálculo da DEF.
	if defendendo:

		ataque_bruto = maxi(
			1,
			ceili(float(ataque_bruto) * 0.5)
		)

	# Guarda a vida anterior para descobrir
	# quanto dano foi realmente causado.
	var vida_anterior: int = atributos.vida_atual

	# Usa o sistema de vida que já criamos.
	# Ele desconta DEF e respeita o dano mínimo.
	Party.causar_dano(
		id_aliado,
		ataque_bruto
	)

	var dano_real: int = (
		vida_anterior - atributos.vida_atual
	)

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

	# Se o personagem foi derrotado,
	# esconde seu sprite do campo.
	if not atributos.esta_vivo():

		aliados.personagens[id_aliado].hide()

		print(
			atributos.dados.nome,
            " foi derrotado!"
		)

		# Se era a unidade selecionada,
		# tenta selecionar outro aliado vivo.
		if aliados.selecionado == id_aliado:

			for outro_id in aliados.casas:

				if Party.membro_esta_vivo(outro_id):

					aliados.selecionado = outro_id
					break

	# Atualiza o painel da unidade.
	aliados.atualizar_informacoes()


# ==========================================
# ENCERRAR BATALHA POR DERROTA
# ==========================================

func finalizar_derrota() -> void:

	batalha_encerrada = true
	turno_inimigos = false
	modo_ataque = false

	mensagem = "DERROTA! Toda a equipe foi derrotada"

	aliados.alcancaveis.clear()
	aliados.queue_redraw()

	atualizar_interface()

	print("Derrota da equipe.")


# ==========================================
# ATUALIZAR A INTERFACE
# ==========================================

func atualizar_interface() -> void:

	var texto: String = (
        "Rodada %d | %s"
		% [rodada, mensagem]
	)

	if nome_turno.text != texto:
		nome_turno.text = texto

	var id: String = aliados.selecionado

	var acao_usada: bool = (
		acoes_realizadas.get(id, false)
	)

	var pode_agir: bool = (
		not batalha_encerrada
		and not turno_inimigos
		and not aliados.em_movimento
		and not acao_usada
		and Party.membro_esta_vivo(id)
	)

	# Atacar também pode cancelar
	# a escolha de um alvo.
	if modo_ataque:
		botao_atacar.text = "Cancelar"
	else:
		botao_atacar.text = "Atacar"

	botao_atacar.disabled = not pode_agir

	botao_defender.disabled = (
		not pode_agir or modo_ataque
	)

	# Bloqueia o botão durante a fase inimiga.
	botao_fim_turno.disabled = (
		batalha_encerrada
		or turno_inimigos
		or aliados.em_movimento
	)


# ==========================================
# ATUALIZAÇÃO DO HUD
# ==========================================

func _process(_delta: float) -> void:

	atualizar_interface()
