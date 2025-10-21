-- Variables
local emitLights = {}         -- List of light sources tagged "emit"
local engineShapes = {}       -- List of shapes tagged "engine"
local brokenEngines = {}      -- Track broken engine shapes and time since they broke
local lightToEngine = {}      -- Map lights to their associated engines
local aircraftHandle = nil    -- Handle for the "aircraft" vehicle
local fireSound = nil         -- Fire loop sound

-- Particle customization variables for exhaust
local particleColor = Vec(0.15, 0.15, 0.15)
local particleAlpha = 0.005
local particleLifetime = 0.3
local particleSize = 0.8
local particleSpread = 0.3
local particleVelocity = 10
local particleType = "smoke"

local fireDuration = 30 -- Fire duration in seconds

-- Initialize the script
function init()
    -- Find the vehicle tagged "aircraft"
    aircraftHandle = FindVehicle("aircraft")

    -- Find all light sources tagged "emit" (for exhausts)
    emitLights = FindLights("emit") or {}
    DebugPrint("Found " .. #emitLights .. " light(s) tagged 'emit'.")

    -- Find all shapes tagged "engine" (for engine fire)
    engineShapes = FindShapes("engine") or {}
    for _, shape in ipairs(engineShapes) do
        brokenEngines[shape] = {broken = false, timeBroken = 0} -- Initially, no engine is broken
    end

    -- Map each light to the nearest engine
    for _, light in ipairs(emitLights) do
        local nearestEngine = findNearestEngine(GetLightTransform(light).pos)
        if nearestEngine then
            lightToEngine[light] = nearestEngine
        end
    end

    -- Load the fire sound
    fireSound = LoadLoop("MOD/sounds/fireloop.ogg")
end

-- Called every frame
function tick(dt)
    local playerVehicle = GetPlayerVehicle()

    -- Emit exhaust particles if the player is in the aircraft
    if playerVehicle == aircraftHandle then
        for _, light in ipairs(emitLights) do
            local associatedEngine = lightToEngine[light]
            if IsHandleValid(light) and associatedEngine then
                -- If the engine is not broken or still in fire duration, emit normal exhaust particles
                if not brokenEngines[associatedEngine].broken or brokenEngines[associatedEngine].timeBroken <= fireDuration then
                    emitExhaustParticles(light)
                else
                    -- Emit black smoke after fire duration ends
                    emitBlackSmoke(light)
                end
            end
        end
    end

    -- Check for broken engines and emit fire particles/sound
    for _, engine in ipairs(engineShapes) do
        if IsHandleValid(engine) then
            local engineState = brokenEngines[engine]

            -- Check if the engine is broken
            if IsShapeBroken(engine) and not engineState.broken then
                engineState.broken = true
                engineState.timeBroken = 0 -- Reset the time broken
            end

            -- Emit fire particles and sound for broken engines
            if engineState.broken then
                engineState.timeBroken = engineState.timeBroken + dt
                if engineState.timeBroken <= fireDuration then
                    emitFireFromEngine(engine)
                end
            end
        end
    end
end

-- Emit exhaust particles from the light's position
function emitExhaustParticles(light)
    -- Get the light's transform
    local lightTransform = GetLightTransform(light)

    -- Light position
    local lightPos = lightTransform.pos

    -- Forward direction of the light (Z-axis of the transform)
    local lightForward = TransformToParentVec(lightTransform, Vec(0, 0, -1))

    -- Adjust particle direction with spread
    local randomSpread = Vec(
        (math.random() - 0.5) * particleSpread,
        (math.random() - 0.5) * particleSpread,
        (math.random() - 0.5) * particleSpread
    )
    local particleDirection = VecNormalize(VecAdd(lightForward, randomSpread))

    -- Spawn particle
    SpawnParticle(
        particleType,                         -- Particle type
        lightPos,                             -- Position
        VecScale(particleDirection, particleVelocity), -- Velocity
        particleSize,                         -- Size
        particleLifetime,                     -- Lifetime
        adjustParticleColor()                 -- Color with transparency
    )
end

-- Emit black smoke particles from the light
function emitBlackSmoke(light)
    -- Get the light's transform
    local lightTransform = GetLightTransform(light)

    -- Light position
    local lightPos = lightTransform.pos

    -- Forward direction of the light (Z-axis of the transform)
    local lightForward = TransformToParentVec(lightTransform, Vec(0, 0, -1))

    -- Adjust particle direction with spread
    local randomSpread = Vec(
        (math.random() - 0.5) * particleSpread,
        (math.random() - 0.5) * particleSpread,
        (math.random() - 0.5) * particleSpread
    )
    local particleDirection = VecNormalize(VecAdd(lightForward, randomSpread))

    -- Spawn black smoke particle
    SpawnParticle(
        "smoke",
        lightPos,
        VecScale(particleDirection, particleVelocity),
        0.8,     -- Larger size for black smoke
        1,     -- Longer lifetime for black smoke
        Vec(0.01, 0.01, 0.01, 0.1) -- Black color with high opacity
    )
end

-- Emit fire particles and sound from the center of a broken engine
function emitFireFromEngine(engine)
    -- Get the engine's bounding box
    local mins, maxs = GetShapeBounds(engine)
    local center = VecLerp(mins, maxs, 0.5) -- Center of the bounding box

    -- Emit fire particles
    for i = 1, 2 do
        -- Smoke particles
        ParticleReset()
        ParticleType("smoke")
        ParticleCollide(0)
        ParticleRadius(0.3)
        ParticleDrag(0.5)
        ParticleEmissive(0, 0)
        ParticleColor(0.2, 0.2, 0.2)
        ParticleGravity(math.random(2, 6))
        ParticleAlpha(0.6, 0.9)
        SpawnParticle(
            VecAdd(center, Vec(rnd(-0.3, 0.3), rnd(-0.3, 0.2), rnd(-0.3, 0.3))),
            Vec(rnd(-2, 2), rnd(0, 1), rnd(-2, 2)),
            4
        )

        -- Fire particles
        ParticleReset()
        ParticleTile(5)
        ParticleType("smoke")
        ParticleCollide(0)
        ParticleRadius(0.15, 0.3)
        ParticleDrag(0.5)
        ParticleEmissive(2, 0)
        ParticleColor(0.9, 0.3, 0.15)
        ParticleGravity(math.random(4, 9))
        ParticleAlpha(1, 0.5)
        SpawnParticle(
            VecAdd(center, Vec(rnd(-0.3, 0.3), rnd(-0.3, 0.2), rnd(-0.3, 0.3))),
            Vec(rnd(-2, 2), rnd(0, 1), rnd(-2, 2)),
            1
        )
    end

    -- Emit light and play fire sound
    PointLight(center, 1, 0.2, 0.1, 5) -- Light color and range
    PlayLoop(fireSound, center, 5)      -- Fire sound loop
end

-- Adjust particle color to include transparency
function adjustParticleColor()
    local r, g, b = unpack(particleColor)
    return Vec(r, g, b, particleAlpha) -- Include alpha value
end

-- Utility function for random numbers in range
function rnd(min, max)
    return math.random() * (max - min) + min
end

-- Find the nearest engine to a given position
function findNearestEngine(pos)
    local nearestEngine = nil
    local nearestDist = math.huge
    for _, engine in ipairs(engineShapes) do
        if IsHandleValid(engine) then
            local enginePos = GetShapeWorldTransform(engine).pos
            local dist = VecLength(VecSub(pos, enginePos))
            if dist < nearestDist then
                nearestDist = dist
                nearestEngine = engine
            end
        end
    end
    return nearestEngine
end