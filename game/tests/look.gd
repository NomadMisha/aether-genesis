extends SceneTree
func _initialize():
    call_deferred("shoot")
func shoot():
    var g=load("res://main.tscn").instantiate()
    root.add_child(g)
    g.begin(1)
    g.intro=1
    await process_frame
    await process_frame
    for scene in ["game","pause","help","rules","third"]:
        if scene=="third":
            g.begin(3)
            g.intro=1
        elif scene!="game":g.modal=scene
        g.queue_redraw()
        await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+"/"+scene+".png")
    g.score.silence()
    await create_timer(.48).timeout
    quit()
