shared.forge = {
    {id = "travel_jacket", label = "Travel jacket  +1 armour", material = "hide", amount = 1},
    {id = "travel_belt", label = "Travel belt", material = "hide", amount = 1},
    {id = "travel_boots", label = "Travel boots", material = "hide", amount = 1},
    {id = "travel_gloves", label = "Travel gloves", material = "hide", amount = 1},
    {id = "warden_jacket", label = "Warden jacket  +3 armour", material = "crystal", amount = 2, secondary = "scrap", extra = 4},
    {id = "warden_belt", label = "Warden belt  +1 armour", material = "bone", amount = 3, secondary = "scrap", extra = 2},
    {id = "warden_boots", label = "Warden boots  +2 armour", material = "fang", amount = 2, secondary = "scrap", extra = 2},
    {id = "warden_gloves", label = "Warden gloves  +1 armour", material = "hide", amount = 2, secondary = "scrap", extra = 1},
    {id = "trail_pack", label = "Trail pack  48 cells", material = "hide", amount = 3, secondary = "bone", extra = 1},
    {id = "sword", label = "Sword  20 damage", material = "scrap", amount = 2, secondary = "bone", extra = 1},
    {id = "shield", label = "Shield  +2 armour", material = "hide", amount = 2, secondary = "scrap", extra = 1},
}
shared.kitchen = {
    {id = "jerky", label = "Jerky  +35 HP", material = "meat", amount = 1},
}

-- Only stowed equipment can be dismantled.
shared.salvage = {
    {id = "travel_jacket", label = "Travel jacket", yieldKind = "hide", slot = "chestplate"},
    {id = "travel_belt", label = "Travel belt", yieldKind = "hide", slot = "leggings"},
    {id = "travel_boots", label = "Travel boots", yieldKind = "hide", slot = "boots"},
    {id = "travel_gloves", label = "Travel gloves", yieldKind = "hide", slot = "gloves"},
    {id = "warden_jacket", label = "Warden jacket", yieldKind = "crystal", slot = "chestplate"},
    {id = "warden_belt", label = "Warden belt", yieldKind = "bone", slot = "leggings"},
    {id = "warden_boots", label = "Warden boots", yieldKind = "fang", slot = "boots"},
    {id = "warden_gloves", label = "Warden gloves", yieldKind = "hide", slot = "gloves"},
    {id = "sword", label = "Sword", yieldKind = "scrap", slot = "main"},
    {id = "shield", label = "Shield", yieldKind = "scrap", slot = "shield"},
    {id = "field_pack", label = "Field pack", yieldKind = "hide", slot = "backpack"},
    {id = "trail_pack", label = "Trail pack", yieldKind = "hide", slot = "backpack"},
}
