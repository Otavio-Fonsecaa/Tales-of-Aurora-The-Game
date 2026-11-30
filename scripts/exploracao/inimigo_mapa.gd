
extends CharacterBody2D

# ==========================================
# CONFIGURAÇÕES DA PATRULHA
# ==========================================

@export var velocidade: float = 25.0
@export var distancia_patrulha: float = 32.0

# Identificador exclusivo deste inimigo.
@export var id_inimigo: String = "inimigo_01"

# Caminho da cena de combate, configurado no Inspetor.
@export_file("*.tscn") var caminho_cena_combate: String


# ==========================================
# VARIÁVEIS INTERNAS
# ==========================================

var posicao_inicial: Vector2
var direcao: int = 1

# Impede que o mesmo inimigo inicie vários encontros.
var encontro_ativado: bool = false


# Referências aos nós da cena.
@onready var sprite: Sprite2D = $Sprite2D
@onready var area_contato: Area2D = $AreaContato


func _ready() -> void:

	# Registra o inimigo para que o mapa possa encontrá-lo depois.
	add_to_group("inimigos_mapa")

	# Guarda a posição inicial para a patrulha.
	posicao_inicial = global_position

	# Conecta a detecção de contato ao código.
	area_contato.body_entered.connect(
		_ao_detectar_corpo
	)


func _physics_process(_delta: float) -> void:

	# Não movimenta o inimigo durante a transição.
	if encontro_ativado:
		return

	# Verifica o limite direito da patrulha.
	if global_position.x >= posicao_inicial.x + distancia_patrulha:
		direcao = -1

	# Verifica o limite esquerdo da patrulha.
	elif global_position.x <= posicao_inicial.x - distancia_patrulha:
		direcao = 1

	# Define a movimentação horizontal.
	velocity = Vector2(velocidade * direcao, 0)

	# Move respeitando as colisões físicas.
	move_and_slide()

	# Vira o sprite conforme a direção.
	sprite.flip_h = direcao < 0


# ==========================================
# DETECÇÃO DE CONTATO
# ==========================================

func _ao_detectar_corpo(corpo: Node2D) -> void:

	# Ignora contatos depois que um encontro começou.
	if encontro_ativado:
		return

	# Só inicia o combate quando o jogador encostar.
	if corpo.name != "Jogador":
		return

	# Verifica se a cena de combate foi configurada.
	if caminho_cena_combate.is_empty():
		push_error("Configure a cena de combate no Inspetor.")
		return

	# Verifica se o arquivo da cena realmente existe.
	if not ResourceLoader.exists(caminho_cena_combate):
		push_error("A cena de combate selecionada não existe.")
		return

	encontro_ativado = true
	velocity = Vector2.ZERO

	# Impede que o inimigo continue patrulhando.
	set_physics_process(false)

	# Guarda o inimigo encontrado e a posição de Forácio.
	GerenciadorJogo.preparar_encontro(
		id_inimigo,
		corpo.global_position
	)

	# Troca de cena depois que a detecção de colisão terminar.
	get_tree().call_deferred(
		"change_scene_to_file",
		caminho_cena_combate
	)
