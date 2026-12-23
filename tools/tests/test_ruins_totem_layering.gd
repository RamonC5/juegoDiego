extends "res://tools/tests/test_ruins_fauna.gd"
## Alcance del cambio decorativo: carga los 24 escenarios. Los tótems
## siguen siendo el mismo arte y marcador sin colisión. Sólo Ruinas
## los dibuja detrás del héroe y de las amenazas, sin añadir transparencia.
const MARKER_ART := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")


func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://ruins-totem-layers-%d"%OS.get_process_id()
	var progress:=LevelProgress.new(scratch)
	var counts:Dictionary={}
	for world in range(1,9):
		var id:="world_%02d"%world
		counts[id]=0
		for phase in [1,2,3]:
			var level:="%s_level_%02d"%[id,phase]
			main=(load(ForestAdventureCatalog.scene_for(level,progress)) as PackedScene).instantiate()
			main.collection_progress=CollectionProgress.new(scratch+".collection")
			root.add_child(main)
			current_scene=main
			stage=main.stage
			hero=stage.player
			await _step(6)
			for child in stage.find_children("*","",true,false):
				if not child is ForestSecretTotem: continue
				var marker:=child as ForestSecretTotem
				counts[id]+=1
				var original_art:AtlasTexture=MARKER_ART.texture_for(id,true)
				var actual_art:=marker.texture as AtlasTexture
				var expected:=not marker.z_as_relative and marker.z_index==-1 and _draw_z(marker)<_draw_z(hero) if world==3 else marker.z_as_relative and marker.z_index==4
				_check(marker.world_id==id and actual_art!=null and actual_art.atlas.resource_path==original_art.atlas.resource_path
					and actual_art.region==original_art.region and actual_art.filter_clip and marker.height>0.0 and marker.is_visible_in_tree()
					and marker.find_children("*","CollisionObject2D",true,false).is_empty() and expected,
					level+": mismo tótem/arte sin colisión; "+("capa detrás del héroe en Ruinas" if world==3 else "capa histórica intacta"))
			if stage is CampaignStage and is_instance_valid(stage.campaign_secret):
				var secret:CampaignSecret=stage.campaign_secret
				_check(secret._totem.position==Vector2(-66,600) and secret._totem.height==146.0 and not secret._rewards.is_empty()
					and secret._rewards.all(func(r): return not r.persistent_id.is_empty()),
					level+": marcador, tamaño y premios de secreto conservados")
			main.process_mode=Node.PROCESS_MODE_DISABLED
			await CLEAN.flush(self)
			current_scene=null
			main.queue_free()
			await _step(4)
	_check(counts.values().all(func(n): return int(n)>0) and counts["world_03"]==3,
		"ocho mundos con sus tótems reales; tres de Ruinas y ningún cambio de censo: "+str(counts))
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("TÓTEMS · CAPAS Y ALCANCE: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)


func _draw_z(item:CanvasItem)->int:
	var z:=item.z_index
	var child:=item
	while child.z_as_relative and child.get_parent() is CanvasItem:
		child=child.get_parent() as CanvasItem
		z+=child.z_index
	return z
