-- The saved "tutorial" value is an index into this list, or 0 once finished.
-- Touch screens show the touch text where a lesson has one.
-- A lesson points at a trigger with place, or at an entity with target.
shared.lessons = {
    {key = "walk", title = "Find your feet", text = "Walk with W A S D and look around with the mouse. Space jumps.",
        touch = "Drag on the left to walk and on the right to look around. Push further to run."},
    {key = "talk", title = "Meet the innkeeper", text = "Mira stands outside the inn. Face her and press F to talk.",
        touch = "Mira stands outside the inn. Face her and tap Use to talk.", target = "mira"},
    {key = "map", title = "Read the map", text = "Press M to open the world map. Quests are marked on it.",
        touch = "Tap Map to open the world map. Quests are marked on it."},
    {key = "travel", title = "Head west", text = "Follow the west road from the square to Briar Meadow.", place = "meadow"},
    {key = "hunt", title = "Hunt a boar", text = "Left click swings your sword and right click thrusts. Aim for the head.",
        touch = "Attack swings your sword and Thrust stabs. Aim for the head.", place = "meadow"},
    {key = "loot", title = "Take the meat", text = "Face the fallen boar and press F. Take its meat.",
        touch = "Face the fallen boar and tap Use. Take its meat.", place = "meadow"},
    {key = "cook", title = "Cook your catch", text = "Return to the inn, face the kettle and press F to make jerky.",
        touch = "Return to the inn, face the kettle and tap Use to make jerky.", place = "inn"},
}
shared.lessonReward = 50
