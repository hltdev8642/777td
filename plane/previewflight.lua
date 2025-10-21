function init()
    a = GetPlayerCameraTransform()
    sb = FindBody("plane")
    maxheight = 8
    boc = 40
    absolute = false
    b = FindShape("bby")
end

function tick(dt)
    -- These need to be updated each tick for their new values/positions.
    strans = GetShapeWorldTransform(sc)
    spos = strans.pos
    flydirection = TransformToParentVec(strans, Vec(0, -1, 0))
    local sbt = GetBodyTransform(sb)
    local trVec = Vec(0,0, -boc)
    local trVel = TransformToParentPoint(sbt, trVec)
    local velSub = VecSub(trVel, sbt.pos)
    local bias = Vec(0, 0, 0)
    if not absolute then
        if (sbt.pos[2] < maxheight) then
            bias[2] = boc
            boc = boc
        end
        local currentVelocity = GetBodyVelocity(sb)
        SetBodyVelocity(sb, velSub)
    end
    if IsShapeBroken(b) then
    absolute = true
end
if boc > 40 then
	boc = 40
end
end