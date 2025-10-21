# Boeing 777 – Flyable Plane Mod

Overview

This mod turns the included Boeing 777 into a flyable aircraft with custom physics, autopilot, runtime passenger spawning, and basic damage effects. All key tuning parameters live in `scripts/777.lua` under `FLIGHT_CONFIG`.

Controls

 
- Up / Down arrows: Throttle up/down
- W / S: Pitch down/up
- A / D: Roll left/right
- Q / E: Yaw left/right
- K: Toggle Autopilot
- L: Set Autopilot Altitude-Hold to current altitude
- P: Spawn a passenger into the next empty seat
- O: Remove a random passenger

Autopilot

- Toggle: Press K
- Altitude hold: Press L while at desired altitude
- Waypoints: See `autopilot.waypoints` in `scripts/777.lua`. Add world positions (Vec) to follow.
- Quick add: In console, call `add_waypoint_here()` to add a waypoint at your current player position and enable AP.

Passengers

- Ragdolls are spawned from `main/Boeing 737/ragdolls/ragdoll.xml` into a predefined seat map.
- Adjust seat layout at the bottom of `scripts/777.lua` (search for `passengers.seats`).

Physics Tuning

`scripts/777.lua` -> `FLIGHT_CONFIG`:

- max_thrust, lift_coeff, drag_coeff, stall_aoa, stall_recovery
- pitch_gain, roll_gain, yaw_gain, throttle_rate
- ap_alt_p, ap_head_p (autopilot gains)
- fuel_weight_force, fuel_burn_rate

Damage (basic)

- Structural integrity reduces lift when low.
- Individual wing damage scales asymmetric lift.
- Engine health reduces thrust at each engine emit location.

Integration

- Entry scene: `main.xml` instantiates the prefab `hhb.xml` which attaches `scripts/777.lua` at the plane root.
- Thrust application uses any `<location tags="emit">` under the engine groups.

Console Helpers (optional)

- Call from console: `spawn_passenger()`, `remove_passenger()`, `toggle_autopilot()`, `set_altitude_hold(alt)`.

Troubleshooting

- If the plane doesn’t move: check that the vehicle root has tag `aircraft` and the script is attached (see `hhb.xml`).
- If no thrust: ensure engine groups contain `<location tags="emit">` (already present in this project).
- If passengers don’t spawn: verify the ragdoll prefab path and that seat layout matches cabin bounds.

Packaging

- This mod follows standard Teardown packaging for content mods. The entry point is `main.xml`. Make sure all referenced files stay under the mod’s `MOD/` path.

