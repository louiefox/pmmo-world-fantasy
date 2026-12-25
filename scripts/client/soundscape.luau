-- Each score is played live from a few instrument samples, so the music never loops exactly.
-- Roots are semitones from A. Chords are scale degrees, one per bar of eight steps.
local scores={
    town={bpm=88,root=5,scale={0,2,4,5,7,9,11},chords={0,4,5,3},harp=0.72,flute=0.3,pad=0.5},
    meadow={bpm=76,root=-2,scale={0,2,4,6,7,9,11},chords={0,1,4,0},harp=0.6,flute=0.36,pad=0.6},
    pines={bpm=62,root=-5,scale={0,2,3,5,7,9,10},chords={0,3,6,0},harp=0.3,flute=0.24,pad=1,drum={1}},
    ruins={bpm=48,root=0,scale={0,1,3,5,7,8,10},chords={0,1,0,5},bell=0.2,pad=1,drum={1}},
    quarry={bpm=54,root=-3,scale={0,2,4,6,7,9,11},chords={0,1,4,1},harp=0.16,bell=0.36,pad=0.9},
    ridge={bpm=96,root=-7,scale={0,2,3,5,7,8,10},chords={0,5,6,0},harp=0.4,pad=0.8,drum={1,4,7}},
    wild={bpm=66,root=3,scale={0,2,4,7,9},chords={0,2,3,1},harp=0.34,flute=0.14,pad=0.8},
}
local beds={
    town={amb_wind=0.07},meadow={amb_wind=0.2},pines={amb_forest=0.3},ruins={amb_barrow=0.34,amb_wind=0.06},
    quarry={amb_quarry=0.26,amb_wind=0.08},ridge={amb_wind=0.34},wild={amb_wind=0.18},
}
local calls={
    town={"bird_1","bird_3"},meadow={"bird_1","bird_2","bird_3"},pines={"owl","bird_2"},ruins={},
    quarry={"chime"},ridge={"bird_2"},wild={"bird_1","bird_2"},
}
local idle={wolf={"wolf_growl","wolf_howl"},boar={"boar_snort"},skeleton={"skeleton_rattle"},crystalback={"crystalback_idle"}}
local voiced={wolf=true,boar=true,skeleton=true,raider=true,crystalback=true}

local area,candidate,since="wild","wild",0
local function pick(list) return list[math.random(#list)] end
local function find()
    local now=view.data.place or "wild"
    if now~=candidate then candidate,since=now,world.time() end
    -- Wait a moment so walking along a border does not restart the music.
    if candidate~=area and world.time()-since>2 then
        area=candidate
        return true
    end
end

local step,due,melody=0,3,4
local phrase=64
local function note(clip,score,degree,volume,octave)
    local n=#score.scale
    local semitones=score.root+12*(math.floor(degree/n)+(octave or 0))+score.scale[degree%n+1]
    audio.playAt(clip,nil,{volume=volume,pitch=2^(semitones/12)})
end
local function play(score)
    local beat=step%8
    local chord=score.chords[step//8%#score.chords+1]
    if beat==0 and score.pad then
        -- The pad sounds for six seconds, so quicker scores refresh it every other bar.
        if score.bpm<70 or step%16==0 then
            note("inst_pad",score,chord,0.1*score.pad)
            note("inst_pad",score,chord+2,0.06*score.pad)
            note("inst_pad",score,chord+4,0.06*score.pad)
        end
    end
    if score.drum and table.find(score.drum,beat+1) then
        audio.playAt("inst_drum",nil,{volume=beat==0 and 0.24 or 0.14,pitch=beat==0 and 1 or 1.2})
    end
    if score.harp and (beat==0 or math.random()<score.harp) then
        local shape={0,2,4,7,4,2,4,2}
        note("inst_harp",score,chord+shape[beat+1],beat==0 and 0.2 or 0.13)
    end
    if score.bell and math.random()<score.bell then
        note("inst_bell",score,chord+2*math.random(0,3),0.07)
    end
    -- Move the melody by small steps and land on chord notes at the start of a bar.
    if score.flute and beat%2==0 and step>=16 and math.random()<score.flute then
        melody=math.clamp(melody+math.random(-2,2),0,9)
        if beat==0 then melody=chord+pick({0,2,4}) end
        note("inst_flute",score,melody,0.075,-1)
    end
end
local function music(changed)
    local now=world.time()
    if changed then step,due=0,now+1.5 end
    if view.saved.mute_music or now<due then return end
    local score=scores[area]
    if step>=phrase then
        step,due=0,now+math.random(8,18)
        return
    end
    play(score)
    step+=1
    due=math.max(due,now-0.1)+30/score.bpm
end

local levels={}
local fires
local function ambience(dt)
    local quiet=view.saved.mute_ambience
    for clip in pairs(beds[area]) do levels[clip]=levels[clip] or 0 end
    for clip,level in pairs(levels) do
        local goal=not quiet and beds[area][clip] or 0
        level+=math.clamp(goal-level,-0.12*dt,0.12*dt)
        if goal==0 and level<0.002 then
            levels[clip]=nil
            audio.stop(clip,0.2)
        else
            levels[clip]=level
            audio.playAt(clip,nil,{id=clip,loop=true,volume=level})
        end
    end
    if not fires then
        fires={}
        for _,e in ipairs(ecs.query({"Position","Object"})) do
            if e.Object.prefab=="campfire" or e.Object.prefab=="furnace" then
                fires[#fires+1]={id=e.id,at=e.Position}
            end
        end
    end
    for i,fire in ipairs(fires) do
        local near=not quiet and vec2.distanceXZ(fire.at,view.player)<16
        if near then
            audio.playAt("amb_fire",fire.at,{id="fire"..i,loop=true,volume=0.5,reach=16})
        elseif fire.on then
            audio.stop("fire"..i,0.3)
        end
        fire.on=near
    end
end

local function around(low,high)
    local angle,distance=math.random()*math.tau,low+math.random()*(high-low)
    return {x=view.player.x+distance*math.sin(angle),y=view.player.y+2,z=view.player.z+distance*math.cos(angle)}
end
local function wildlife()
    world.after("Sound.wildlife",4+math.random()*8,wildlife)
    if view.saved.mute_ambience or #calls[area]==0 then return end
    audio.playAt(pick(calls[area]),around(8,18),{volume=0.3,reach=34,pitch=0.92+math.random()*0.16})
end
local function creatures()
    world.after("Sound.creatures",3+math.random()*5,creatures)
    local near={}
    for _,actor in ipairs(ecs.nearby(view.player,24,{"Actor","Health"})) do
        if idle[actor.Actor.kind] then near[#near+1]=actor end
    end
    if #near==0 then return end
    local actor=pick(near)
    local clip=pick(idle[actor.Actor.kind])
    -- A howl only suits a wolf that has not reached the player.
    if clip=="wolf_howl" and vec2.distanceXZ(actor.Position,view.player)<12 then clip="wolf_growl" end
    audio.playAt(clip,actor.Position,{volume=0.42,reach=clip=="wolf_howl" and 60 or 26,pitch=0.93+math.random()*0.14})
end

local health={}
hook.Add("Snapshot","Sound.wounds",function()
    local seen={}
    for _,actor in ipairs(ecs.nearby(view.player,30,{"Actor","Health"})) do
        local kind,hp=actor.Actor.kind,actor.Health.current
        if voiced[kind] then
            seen[actor.id]=hp
            if health[actor.id] and hp<health[actor.id] then
                audio.playAt(kind.."_hurt",actor.Position,{volume=0.5,reach=30,pitch=0.94+math.random()*0.12})
            end
        end
    end
    health=seen
end)
hook.Add("EntityRemoved","Sound.deaths",function(e)
    if not e.Actor or not e.Health or not voiced[e.Actor.kind] then return end
    if vec2.distanceXZ(e.Position,view.player)<30 then
        audio.playAt(e.Actor.kind.."_death",e.Position,{volume=0.55,reach=36,pitch=0.95+math.random()*0.1})
    end
end)

hook.Add("Start","Sound.start",function()
    world.after("Sound.wildlife",3,wildlife)
    world.after("Sound.creatures",2,creatures)
end)
hook.Add("Update","Sound.mix",function(dt)
    music(find())
    ambience(dt)
end)
