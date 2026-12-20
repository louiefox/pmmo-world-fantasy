ecs.prefab("mira", {
    Rig = {id = "human"},
    Appearance = {outfit = "mira", preset = "Wren", motion = "player"},
    Interactable = {range = 3},
    Dialogue = {id = "mira"},
    LookAtInteractor = {},
}, {persist = {"BodyShape"}})

ecs.prefab("rowan", {
    Rig = {id = "human"},
    Appearance = {outfit = "rowan", preset = "Rowan", motion = "player"},
    Interactable = {range = 3},
    Dialogue = {id = "rowan"},
    LookAtInteractor = {},
}, {persist = {"BodyShape"}})
