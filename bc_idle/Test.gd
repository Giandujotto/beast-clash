extends SceneTree
const Catalog = preload("res://bc_idle/Catalog.gd")

func _initialize() -> void:
    for id in Catalog.IDs:
        for large in [false,true]:
            if not large and Catalog.ANIMATED.has(id):
                continue
            var clip := Catalog.get_idle(id,large)
            if clip == null or not clip.has_animation(&"idle") or clip.get_frame_count(&"idle") != 16 or not clip.get_animation_loop(&"idle"):
                push_error("Idle mancante o incompleto per " + str(id))
                quit(1)
                return
            for i in range(16):
                var frame := clip.get_frame_texture(&"idle", i)
                if frame == null or frame.get_size() != Vector2(192,128):
                    push_error("Cella errata per " + str(id))
                    quit(1)
                    return
    print("OK 24 sequenze, 384 celle")
    quit(0)
