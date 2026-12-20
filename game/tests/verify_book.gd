extends SceneTree
const Board = preload("res://scripts/board.gd")

func _init():
    var path = ProjectSettings.globalize_path("res://../qa/solutions.json")
    var book = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not book is Array or book.size() != 120:
        push_error("Could not read the replay book")
        quit(1)
        return
    var actions = 0
    for i in book.size():
        var row = book[i]
        var b = Board.new()
        b.generate(i + 1)
        if b.level_seed != int(row.seed) or b.stage != int(row.stage):
            quit(2)
            return
        for move in row.actions:
            var a = int(move[0])
            var target = int(move[1])
            var waves = b.play(a, target) if a >= 0 else b.cast(-a - 1, target)
            if waves <= 0 or waves >= b.LIMIT or not b.matches().is_empty():
                push_error("Invalid action at stage "+str(b.stage))
                quit(3)
                return
            actions += 1
        if not b.won() or b.turns != int(row.left):
            push_error("Different outcome at stage "+str(b.stage))
            quit(4)
            return
    print("Replay verified. ", book.size(), " levels completed in ", actions, " legal actions.")
    quit()
