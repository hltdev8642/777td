---@diagnostic disable: undefined-global
-- Boeing 777 Flight Physics Script
-- Version 2.0 - Modular flight, autopilot, passengers, damage

-- Notes
-- - This script is self-contained and tuned for the prefab in MOD/hhb.xml
-- - Engine thrust is applied at <location tags="emit"> found in the engine groups
-- - No dependency on control surface joints; uses torque-based control for pitch/roll/yaw
-- - All tuning lives in FLIGHT_CONFIG for quick iteration

-- Configuration constants (easily modifiable)
local FLIGHT_CONFIG = {
    -- Physics tuning
    max_thrust = 60000,          -- N, total
    lift_coeff = 0.9,            -- Coefficient scaling for lift
    drag_coeff = 0.025,          -- Quadratic drag coefficient
    stall_aoa = 15,              -- deg
    stall_recovery = 0.5,        -- lift scaling while stalled
    fuel_weight_force = 20000,   -- N extra downward force at full fuel
    fuel_burn_rate = 0.02,       -- fuel per second at full throttle

    -- Control sensitivity (torque via offset forces)
    pitch_gain = 18000,          -- nose up/down torque
    roll_gain = 14000,           -- roll torque
    yaw_gain = 9000,             -- yaw torque
    throttle_rate = 35000,       -- N/s change

    -- Autopilot PID (simple P-only for now)
    ap_alt_p = 0.015,
    ap_head_p = 0.6,             -- deg error to yaw input

    -- Damage
    max_integrity = 100,
    engine_failure_threshold = 20,

    -- Geometry reference (relative to body COM, meters)
    ref = {
        nose = Vec(0, 0, 18),
        tail = Vec(0, 0, -18),
        leftWing = Vec(-14, 0, 0),
        rightWing = Vec(14, 0, 0),
        liftHeight = 1.5,
    },
}

-- Compatibility helper for atan2 across Lua versions / linters
local function atan2(y, x)
    local builtin = rawget(math, "atan2")
    if builtin then return builtin(y, x) end
    if x == 0 then return (y >= 0) and (math.pi/2) or (-math.pi/2) end
    local a = math.atan(y/x)
    if x < 0 then a = a + math.pi end
    return a
end

-- Global variables
local vehicle
local vehicle_body
local engine_emit_locs = {}

local throttle = 0               -- N
local pitch_input = 0
local yaw_input = 0
local roll_input = 0

local autopilot = {
    enabled = false,
    altitude_hold = false,
    target_altitude = 0,
    heading_hold = false,
    target_heading = 0,
    waypoint_follow = false,
    waypoints = {},
}

local damage = {
    structural_integrity = FLIGHT_CONFIG.max_integrity,
    left_engine_health = 100,
    right_engine_health = 100,
    left_wing_damage = 0,
    right_wing_damage = 0,
}

local passengers = {
    seats = {},
    occupants = {},
    max_passengers = 50,
}

function init()
    -- Vehicle
    vehicle = FindVehicle("aircraft")
    if IsHandleValid(vehicle) then
        vehicle_body = GetVehicleBody(vehicle)
    else
        DebugPrint("[777] ERROR: Vehicle with tag 'aircraft' not found")
    end

    -- Thrust locations
    engine_emit_locs = FindLocations("emit") or {}

    -- Initialize passenger seats
    initialize_passenger_system()

    -- Debug output
    DebugPrint("[777] Flight System Initialized")
    DebugPrint("[777] Engine emit locations: " .. tostring(#engine_emit_locs))
end

function initialize_passenger_system()
    -- Seats are defined later in a top-level block. Here we only reset occupancy.
    passengers.max_passengers = #passengers.seats
    for i = 1, passengers.max_passengers do
        passengers.occupants[i] = nil
    end
end

function tick(dt)
    -- Update inputs
    update_inputs()

    -- Apply flight physics
    apply_thrust(dt)
    apply_aero(dt)
    apply_control_torques(dt)

    -- Fuel burn (scaled by throttle)
    fuel = math.max(0, fuel - (throttle / FLIGHT_CONFIG.max_thrust) * FLIGHT_CONFIG.fuel_burn_rate * dt)

    -- Handle autopilot
    if autopilot.enabled then
        update_autopilot()
    end

    -- Update damage effects
    apply_damage_effects()

    -- Update passengers
    update_passengers()

    -- Quick helpers
    if InputPressed("k") then toggle_autopilot() end
    if InputPressed("l") then set_altitude_hold(GetBodyTransform(vehicle_body).pos[2]) end
    if InputPressed("p") then spawn_passenger() end
    if InputPressed("o") then remove_passenger() end
end

function update_inputs()
    -- Throttle control (arrow up/down)
    local rate = FLIGHT_CONFIG.throttle_rate * GetTimeStep()
    if InputDown("up") then
        throttle = math.min(throttle + rate, FLIGHT_CONFIG.max_thrust)
    elseif InputDown("down") then
        throttle = math.max(throttle - rate, 0)
    end

    -- Flight controls
    pitch_input = 0
    yaw_input = 0
    roll_input = 0

    if InputDown("w") then pitch_input = pitch_input - 1 end
    if InputDown("s") then pitch_input = pitch_input + 1 end
    if InputDown("a") then roll_input = roll_input - 1 end
    if InputDown("d") then roll_input = roll_input + 1 end
    if InputDown("q") then yaw_input = yaw_input - 1 end
    if InputDown("e") then yaw_input = yaw_input + 1 end
end

function apply_thrust(dt)
    if not IsHandleValid(vehicle_body) then return end
    local t = GetBodyTransform(vehicle_body)
    local forward = TransformToParentVec(t, Vec(0,0,-1))
    local thrust_vec = VecScale(VecNormalize(forward), throttle)

    if #engine_emit_locs > 0 then
        for i, loc in ipairs(engine_emit_locs) do
            local engine_health = (i % 2 == 1) and damage.left_engine_health or damage.right_engine_health
            local pos = GetLocationTransform(loc).pos
            ApplyBodyImpulse(vehicle_body, pos, VecScale(thrust_vec, engine_health/100))
        end
    else
        ApplyBodyImpulse(vehicle_body, t.pos, thrust_vec)
    end
end

function apply_aero(dt)
    if not IsHandleValid(vehicle_body) then return end
    local t = GetBodyTransform(vehicle_body)
    local vel = GetBodyVelocity(vehicle_body)
    local speed = VecLength(vel)
    if speed < 0.1 then return end

    local forward = TransformToParentVec(t, Vec(0,0,-1))
    local up = TransformToParentVec(t, Vec(0,1,0))

    local velN = VecNormalize(vel)
    local fwdN = VecNormalize(forward)
    local aoa = math.deg(math.acos(math.max(-1, math.min(1, VecDot(velN, fwdN)))))

    -- Lift and stall
    local lift_mag
    if aoa < FLIGHT_CONFIG.stall_aoa then
        lift_mag = FLIGHT_CONFIG.lift_coeff * speed * speed * math.sin(math.rad(aoa))
    else
        lift_mag = FLIGHT_CONFIG.lift_coeff * speed * speed * FLIGHT_CONFIG.stall_recovery
    end

    -- Split lift between wings to allow roll effects during damage
    local left_lift = lift_mag * (1 - damage.left_wing_damage/100)
    local right_lift = lift_mag * (1 - damage.right_wing_damage/100)

    local leftWingPos = TransformToParentPoint(t, Vec(FLIGHT_CONFIG.ref.leftWing[1], FLIGHT_CONFIG.ref.liftHeight, FLIGHT_CONFIG.ref.leftWing[3]))
    local rightWingPos = TransformToParentPoint(t, Vec(FLIGHT_CONFIG.ref.rightWing[1], FLIGHT_CONFIG.ref.liftHeight, FLIGHT_CONFIG.ref.rightWing[3]))

    ApplyBodyImpulse(vehicle_body, leftWingPos, VecScale(up, left_lift*dt))
    ApplyBodyImpulse(vehicle_body, rightWingPos, VecScale(up, right_lift*dt))

    -- Drag
    local drag = FLIGHT_CONFIG.drag_coeff * speed * speed
    ApplyBodyImpulse(vehicle_body, t.pos, VecScale(velN, -drag*dt))

    -- Fuel weight (downward force)
    if fuel > 0 then
        ApplyBodyImpulse(vehicle_body, t.pos, VecScale(Vec(0,-1,0), FLIGHT_CONFIG.fuel_weight_force * fuel * dt))
    end
end

function apply_control_torques(dt)
    if not IsHandleValid(vehicle_body) then return end
    local t = GetBodyTransform(vehicle_body)
    local up = TransformToParentVec(t, Vec(0,1,0))
    local right = TransformToParentVec(t, Vec(1,0,0))
    local forward = TransformToParentVec(t, Vec(0,0,-1))

    -- Pitch: apply opposite vertical forces at nose and tail
    if math.abs(pitch_input) > 0 then
        local nose = TransformToParentPoint(t, FLIGHT_CONFIG.ref.nose)
        local tail = TransformToParentPoint(t, FLIGHT_CONFIG.ref.tail)
        local f = FLIGHT_CONFIG.pitch_gain * pitch_input * dt
        ApplyBodyImpulse(vehicle_body, nose, VecScale(up, -f))
        ApplyBodyImpulse(vehicle_body, tail, VecScale(up, f))
    end

    -- Roll: apply vertical forces at wings
    if math.abs(roll_input) > 0 then
        local lw = TransformToParentPoint(t, FLIGHT_CONFIG.ref.leftWing)
        local rw = TransformToParentPoint(t, FLIGHT_CONFIG.ref.rightWing)
        local f = FLIGHT_CONFIG.roll_gain * roll_input * dt
        ApplyBodyImpulse(vehicle_body, lw, VecScale(up, f))
        ApplyBodyImpulse(vehicle_body, rw, VecScale(up, -f))
    end

    -- Yaw: apply lateral forces at nose and tail to twist
    if math.abs(yaw_input) > 0 then
        local nose = TransformToParentPoint(t, FLIGHT_CONFIG.ref.nose)
        local tail = TransformToParentPoint(t, FLIGHT_CONFIG.ref.tail)
        local f = FLIGHT_CONFIG.yaw_gain * yaw_input * dt
        ApplyBodyImpulse(vehicle_body, nose, VecScale(right, f))
        ApplyBodyImpulse(vehicle_body, tail, VecScale(right, -f))
    end
end

function update_autopilot()
    local body_transform = GetBodyTransform(vehicle_body)

    if autopilot.altitude_hold then
        local current_altitude = body_transform.pos[2]
        local error = autopilot.target_altitude - current_altitude
        pitch_input = pitch_input + error * FLIGHT_CONFIG.ap_alt_p
    end

    if autopilot.heading_hold then
        local fwd = TransformToParentVec(body_transform, Vec(0,0,-1))
        local current_heading = math.deg(atan2(fwd[1], fwd[3]))
        local error = autopilot.target_heading - current_heading
        error = ((error + 180) % 360) - 180
        yaw_input = yaw_input + error * FLIGHT_CONFIG.ap_head_p
    end

    if autopilot.waypoint_follow and #autopilot.waypoints > 0 then
        local t = body_transform
        local wp = autopilot.waypoints[1]
        local to = VecSub(wp, t.pos)
        local dist = VecLength(to)
        local desired_heading = math.deg(atan2(to[1], to[3]))
        autopilot.heading_hold = true
        autopilot.target_heading = desired_heading
        if dist < 15 then
            table.remove(autopilot.waypoints, 1)
        end
    end
end

function apply_damage_effects()
    -- Reduce performance based on damage
    if damage.structural_integrity < 50 then
        -- degrade lift mildly
        FLIGHT_CONFIG.lift_coeff = math.max(0.4, FLIGHT_CONFIG.lift_coeff * 0.99)
    end

    -- Engine failures
    if damage.left_engine_health < FLIGHT_CONFIG.engine_failure_threshold then
        -- Add smoke effect or something
        DebugPrint("Left engine failure!")
    end
end

function update_passengers()
    -- Cull invalid
    for i, h in ipairs(passengers.occupants) do
        if h and not IsHandleValid(h) then
            passengers.occupants[i] = nil
        end
    end
end

function show_debug_info()
    local body_transform = GetBodyTransform(vehicle_body)
    local velocity = GetBodyVelocity(vehicle_body)
    local speed = VecLength(velocity)

    DebugPrint("=== Boeing 777 Debug Info ===")
    DebugPrint("Position: " .. body_transform.pos[1] .. ", " .. body_transform.pos[2] .. ", " .. body_transform.pos[3])
    DebugPrint("Speed: " .. speed .. " m/s")
    DebugPrint("Throttle: " .. math.floor(throttle / FLIGHT_CONFIG.max_thrust * 100) .. "%")
    DebugPrint("Altitude: " .. body_transform.pos[2] .. " m")
    DebugPrint("Structural Integrity: " .. damage.structural_integrity .. "%")
    DebugPrint("Passengers: " .. #passengers.occupants .. "/" .. #passengers.seats)
end

-- Console commands for testing
fuel = 1.0 -- 0..1

function spawn_passenger()
    if #passengers.occupants < passengers.max_passengers then
        -- Find empty seat
        local seat_index = nil
        for i = 1, passengers.max_passengers do
            if not passengers.occupants[i] then
                seat_index = i
                break
            end
        end
        if seat_index then
            local t = GetBodyTransform(vehicle_body)
            local seat_local = passengers.seats[seat_index]
            local seat_pos = TransformToParentPoint(t, seat_local.pos)
            local seat_rot = TransformToParentTransform(t, Transform(seat_local.pos, seat_local.rot)).rot
            -- Spawn ragdoll prefab included in repo
            local spawned = Spawn("MOD/main/Boeing 737/ragdolls/ragdoll.xml", Transform(seat_pos, seat_rot))
            local rag = spawned and (spawned[1] or spawned) or nil
            if rag and IsHandleValid(rag) then
                passengers.occupants[seat_index] = rag
                DebugPrint("Passenger spawned in seat " .. seat_index)
            else
                DebugPrint("Failed to spawn passenger")
            end
        end
    end
end

function remove_passenger()
    -- Find occupied seat
    local occupied_seats = {}
    for i = 1, passengers.max_passengers do
        if passengers.occupants[i] then
            table.insert(occupied_seats, i)
        end
    end
    if #occupied_seats > 0 then
        local index = occupied_seats[math.random(#occupied_seats)]
        Delete(passengers.occupants[index])
        passengers.occupants[index] = nil
        DebugPrint("Passenger removed from seat " .. index)
    end
end

function toggle_autopilot()
    autopilot.enabled = not autopilot.enabled
    DebugPrint("Autopilot " .. (autopilot.enabled and "enabled" or "disabled"))
end

function set_altitude_hold(altitude)
    autopilot.altitude_hold = true
    autopilot.target_altitude = altitude
    DebugPrint("Altitude hold set to " .. altitude .. "m")
end

-- Console commands for testing (call these functions directly in console or via other means)
-- spawn_passenger()
-- remove_passenger()
-- toggle_autopilot()
-- set_altitude_hold(altitude)

function add_waypoint_here()
    local pt = GetPlayerTransform()
    autopilot.enabled = true
    autopilot.waypoint_follow = true
    autopilot.heading_hold = true
    autopilot.altitude_hold = true
    autopilot.target_altitude = pt.pos[2]
    table.insert(autopilot.waypoints, VecCopy(pt.pos))
    DebugPrint("Waypoint added at current player position")
end

-- Define seat layout (relative to aircraft body transform)
-- You can easily tweak rows/spacing here.
passengers.seats = {}
do
    local rows = 10
    local cols = { -2, 0, 2 }   -- simple 3-abreast
    local startZ = 12
    local dz = -2.4
    local y = 4.9
    local idx = 1
    for r=1,rows do
        local z = startZ + (r-1)*dz
        for _,x in ipairs(cols) do
            passengers.seats[idx] = { pos = Vec(x, y, z), rot = QuatEuler(0, 0, 0) }
            idx = idx + 1
        end
    end
    passengers.max_passengers = #passengers.seats
    for i=1, passengers.max_passengers do passengers.occupants[i] = nil end
end

function draw()
    UiPush()
    UiAlign("left top")
    UiTranslate(20, 20)
    UiFont("bold.ttf", 18)
    UiText("Boeing 777 Controls")
    UiFont("regular.ttf", 14)
    UiText("W/S: Pitch   A/D: Roll   Q/E: Yaw   Up/Down: Throttle")
    UiText("K: Toggle Autopilot   L: Set Altitude Hold   P: Spawn Pax   O: Remove Pax")
    UiPop()
end