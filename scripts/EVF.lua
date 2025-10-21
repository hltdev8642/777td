--script version 5.0.0     https://steamcommunity.com/sharedfiles/filedetails/?id=3009223120
doorvolume = 0.4
beep = GetBoolParam("chime")
trunklift = GetBoolParam("trunklift")
hoodlift = GetBoolParam("hoodlift")
sounddir = GetStringParam("sounddir")
chimevar = GetStringParam("chimevar")
function init()
    doors = FindShapes("door")
    hood = FindShape("hood")
    trunk = FindShape("trunk")
    trunk_down = FindShape("trunk_down")
    steer = FindShape("steer")
    spoiler = FindShape("spoiler")
    intlights = FindShapes("interiorlight")
    vehicle = FindVehicle("EVF")
    vehicle_body = GetVehicleBody(vehicle)
    vehicle_body_shape = GetBodyShapes(vehicle_body)[1]
    if sounddir == "" then
        sounddir = "MOD/EVF/snd"
    end
    if chimevar == "" then
        doorchime = LoadLoop(sounddir .. "/chime1.ogg")
    else
        doorchime = LoadLoop(sounddir .. "/chime" .. chimevar .. ".ogg")
    end
    door_o1 = LoadSound(sounddir .. "/door_o1.ogg")
    door_o2 = LoadSound(sounddir .. "/door_o2.ogg")
    door_c = LoadSound(sounddir .. "/door_c.ogg")
    hood_o = LoadSound(sounddir .. "/hood_o.ogg")
    hood_o1 = LoadSound(sounddir .. "/hood_o1.ogg")
    hood_c = LoadSound(sounddir .. "/hood_c.ogg")
    trunk_o1 = LoadSound(sounddir .. "/trunk_o1.ogg")
    trunk_o2 = LoadSound(sounddir .. "/trunk_o2.ogg")
    trunk_c = LoadSound(sounddir .. "/trunk_c.ogg")
    hood_lift_loop = LoadLoop(sounddir .. "/hood_lift_loop.ogg")
    doorjoint = {}
    playeddoor = {}
    playedhood = {}
    for i = 1, #doors do
        local index = 1
        doorjoint[i] = GetShapeJoints(doors[i])[index]
        while GetJointOtherShape(doorjoint[i], doors[i]) ~= vehicle_body_shape do
            index = index + 1
            doorjoint[i] = GetShapeJoints(doors[i])[index]
        end
        playeddoor[i] = {
            ["played1o"] = false,
            ["played2o"] = true,
            ["playedc"] = true,
            ["open"] = false
        }
    end
    if IsHandleValid(hood) then
        local index = 1
        hoodjoint = GetShapeJoints(hood)[index]
        while GetJointOtherShape(hoodjoint, hood) ~= vehicle_body_shape do
            index = index + 1
            hoodjoint = GetShapeJoints(hood)[index]
        end
        playedhood[1] = {
            ["played1o"] = false,
            ["played2o"] = true,
            ["played3o"] = true,
            ["playedc"] = true,
            ["open"] = false
        }
    end
    if IsHandleValid(trunk) then
        local index = 1
        trunkjoint = GetShapeJoints(trunk)[index]
        while GetJointOtherShape(trunkjoint, trunk) ~= vehicle_body_shape do
            index = index + 1
            trunkjoint = GetShapeJoints(trunk)[index]
        end
        playedhood[2] = {
            ["played1o"] = false,
            ["played2o"] = true,
            ["played3o"] = true,
            ["playedc"] = true,
            ["open"] = false
        }
    end
    if IsHandleValid(trunk_down) then
        local index = 1
        trunk_down_joint = GetShapeJoints(trunk_down)[index]
        while GetJointOtherShape(trunk_down_joint, trunk_down) ~= vehicle_body_shape do
            index = index + 1
            trunk_down_joint = GetShapeJoints(trunk_down)[index]
        end
        playedhood[3] = {
            ["played1o"] = false,
            ["played2o"] = true,
            ["played3o"] = true,
            ["playedc"] = true,
            ["open"] = false
        }
    end
    if IsHandleValid(spoiler) then
        local index = 1
        spoilerjoint = GetShapeJoints(spoiler)[index]
        while GetJointOtherShape(spoilerjoint, spoiler) ~= vehicle_body_shape do
            index = index + 1
            spoilerjoint = GetShapeJoints(spoiler)[index]
        end
        spmin, spmax = GetJointLimits(spoilerjoint)
    end
    if IsHandleValid(steer) then
        steerjoint = GetShapeJoints(steer)[1]
    end
    grabshape = GetPlayerGrabShape()
    grabbody = GetPlayerGrabBody()
end

function doorlatchsystem(shape, joint, ID)
    if not IsJointBroken(joint) then
        local jointmovement = GetJointMovement(joint)
        local body1 = GetShapeBody(shape)
        local pos = GetShapeWorldTransform(shape).pos
        if not IsJointBroken(joint) then
            if grabshape == shape or grabbody == body1 then
                SetJointMotor(joint, 0, 0)
                if not playeddoor[ID]["played1o"] and jointmovement >= 0.06 then
                    playeddoor[ID]["played1o"] = true
                    playeddoor[ID]["played2o"] = false
                    PlaySound(door_o1, pos, doorvolume)
                end
            else
                if not playeddoor[ID]["played2o"] then
                    playeddoor[ID]["played2o"] = true
                    playeddoor[ID]["playedc"] = false
                    PlaySound(door_o2, pos, doorvolume)
                end
                if jointmovement <= 0.18 then
                    SetJointMotorTarget(joint, 0)
                    if not playeddoor[ID]["playedc"] then
                        playeddoor[ID]["playedc"] = true
                        playeddoor[ID]["played1o"] = false
                        PlaySound(door_c, pos, doorvolume)
                    end
                end
            end
            if jointmovement >= 0.7 then
                playeddoor[ID]["open"] = true
            else
                playeddoor[ID]["open"] = false
            end
        end
    end
end

function hoodlatchsystem(shape, joint, ID, sound_o1, sound_c, lift, table, sound_o2)
    if not IsJointBroken(joint) then
        local jointmovement = GetJointMovement(joint)
        local body1 = GetShapeBody(shape)
        local pos = GetShapeWorldTransform(shape).pos
        local min, max = GetJointLimits(joint)
        local b = max / 2 - 15
        local c = max - 0.2
        if grabshape == shape or grabbody == body1 then
            SetJointMotor(joint, 0, 0)
            table[ID]["open"] = true
            if not table[ID]["played1o"] and jointmovement >= 0.06 then
                table[ID]["played1o"] = true
                table[ID]["playedc"] = false
                table[ID]["played3o"] = false
                table[ID]["played2o"] = false
                PlaySound(sound_o1, pos, doorvolume)
            end
        else
            if sound_o2 ~= nil then
                if not table[ID]["played2o"] then
                    table[ID]["played2o"] = true
                    PlaySound(sound_o2, pos, doorvolume)
                end
            end
            if table[ID]["open"] then
                if lift then
                    if jointmovement >= b then
                        SetJointMotorTarget(joint, max, 0.5)
                        if not table[ID]["played3o"] then
                            PlayLoop(hood_lift_loop, pos, doorvolume)
                        end
                    else
                        SetJointMotor(joint, 0, 0)
                    end
                else
                    if jointmovement >= c then
                        SetJointMotorTarget(joint, max, 0.5)
                    else
                        SetJointMotor(joint, 0, 0)
                    end
                end
            end
            if jointmovement <= 0.05 then
                SetJointMotorTarget(joint, 0)
                table[ID]["open"] = false
                if not table[ID]["playedc"] then
                    PlaySound(sound_c, pos, doorvolume)
                    table[ID]["playedc"] = true
                    table[ID]["played1o"] = false
                end
            end
            if jointmovement >= c then
                if not table[ID]["played3o"] then
                    table[ID]["played3o"] = true
                    PlaySound(hood_o1, pos, doorvolume)
                end
            else
                table[ID]["played3o"] = false
            end
        end
    end
end

function tick()
    grabshape = GetPlayerGrabShape()
    grabbody = GetPlayerGrabBody()
    for i = 1, #doors do
        if HasTag(doors[i], "doorlift") then
            hoodlatchsystem(doors[i], doorjoint[i], i, door_o1, door_c, true, playeddoor, trunk_o2)
        else
            doorlatchsystem(doors[i], doorjoint[i], i)
        end
    end
    if IsHandleValid(hood) then
        hoodlatchsystem(hood, hoodjoint, 1, hood_o, hood_c, hoodlift, playedhood)
    end
    if IsHandleValid(trunk) then
        hoodlatchsystem(trunk, trunkjoint, 2, trunk_o1, trunk_c, trunklift, playedhood, trunk_o2)
    end
    if IsHandleValid(trunk_down) then
        hoodlatchsystem(trunk_down, trunk_down_joint, 3, trunk_o1, trunk_c, false, playedhood, trunk_o2)
    end
    if GetPlayerVehicle() == vehicle then
        local t = GetVehicleTransform(vehicle)
        local vel = TransformToLocalVec(t, GetBodyVelocity(vehicle_body))
        local speed = -vel[3]
        local speedside = -vel[1]
        if InputDown("left") or InputDown("right") then
            if InputDown("left") then
                SetJointMotorTarget(steerjoint, 130  , 4.5)
            else
                SetJointMotorTarget(steerjoint, -130, 4.5)
            end
        else
            SetJointMotorTarget(steerjoint, 0, 4.5)
        end
        if beep and doorsopen then
            PlayLoop(doorchime, t.pos, doorvolume)
        end
        if speed >= 15 or speedside >= 8 then
            SetJointMotorTarget(spoilerjoint, spmax, 2)
        else
            SetJointMotorTarget(spoilerjoint, spmin, 2)
        end
    else
        SetJointMotorTarget(steerjoint, 0, 4.5)
        SetJointMotorTarget(spoilerjoint, spmin, 2)
    end
end

function update()
    for i = 1, #doors do
        if playeddoor[i]["open"] and not HasTag(doors[i], "nolight") then
            doorsopen = true
            break
        else
            doorsopen = false
        end
    end
    if doorsopen then
        for i = 1, #intlights do
            SetShapeEmissiveScale(intlights[i], 0.5)
        end
    else
        for i = 1, #intlights do
            SetShapeEmissiveScale(intlights[i], 0)
        end
    end
end