extends Node

func play_sfx(path: String) -> void:
    var p := AudioStreamPlayer.new()
    add_child(p)
    p.stream = load(path)
    p.finished.connect(p.queue_free, CONNECT_ONE_SHOT)
    p.play()
