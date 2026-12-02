extends Node2D

# Garante que todos os tiles usados na camada "Objetos" tenham
# uma área física, inclusive os tiles que não possuem um polígono
# de colisão configurado no TileSet.
#
# Os tiles que já possuem uma colisão personalizada no TileSet
# continuam usando essa colisão. O fallback só é criado para os demais.

@onready var objetos: TileMapLayer = $Objetos


func _ready() -> void:
    _criar_colisoes_fallback()


func _criar_colisoes_fallback() -> void:
    var tile_size: Vector2 = objetos.tile_set.tile_size
    var usados: Array[Vector2i] = objetos.get_used_cells()

    for celula: Vector2i in usados:
        var dados: TileData = objetos.get_cell_tile_data(celula)

        # Se o tile já possui uma colisão no TileSet, não cria outra.
        if dados != null and dados.get_collision_polygons_count(0) > 0:
            continue

        var corpo := StaticBody2D.new()
        corpo.name = "ColisaoObjeto_%d_%d" % [celula.x, celula.y]
        corpo.collision_layer = 1
        corpo.collision_mask = 1

        var forma := CollisionShape2D.new()
        var retangulo := RectangleShape2D.new()
        retangulo.size = tile_size
        forma.shape = retangulo
        forma.position = objetos.map_to_local(celula)

        corpo.add_child(forma)
        objetos.add_child(corpo)
