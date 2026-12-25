-- Collect the places the player is being sent to. Both maps draw from this list.
local function tracked(job)
    return view.saved["track_"..job.key]~=false and (view.saved[job.key] or 0)<job.goal
end
function shared.lesson()
    return shared.lessons[view.saved.tutorial or 0]
end
function shared.goals()
    local goals={}
    local lesson=shared.lesson()
    local target=lesson and ecs.find(lesson.place or lesson.target or "")
    if target and target.Position then
        goals[1]={x=target.Position.x,z=target.Position.z,image="lesson",title=lesson.title}
    end
    for _,place in ipairs(shared.places) do
        for _,job in ipairs(shared.contracts) do
            -- The lesson's own marker already covers its place.
            if job.kind==place.kind and tracked(job) and not (lesson and lesson.place==place.id) then
                local at=ecs.find(place.id).Position
                goals[#goals+1]={x=at.x,z=at.z,place=place.id,image="quest_"..job.kind,title=job.title}
            end
        end
    end
    return goals
end
