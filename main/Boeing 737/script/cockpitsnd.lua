--this script will play distorted music if the sound option has been enabled from the menu (on by default), and the map's easter egg layer has been loaded.

function init()
	cockpitLoop = LoadLoop("MOD/main/Boeing 737/snd/AMB_-_inside_the_cockpit_FLYING_-_room_tone_-_loopable")
	decompressLoop = LoadLoop("MOD/main/Boeing 737/snd/plane_depressurized")
	engineLoop = LoadLoop("MOD/main/Boeing 737/snd/depressurized_engines_cockpit")
	trigger = FindTrigger("cockpitsnd", true)
end

function draw()	
		if IsPointInTrigger(trigger, GetPlayerTransform().pos) then
			if GetBool("level.depressurized") then
				PlayLoop(decompressLoop, GetPlayerTransform().pos, 2)
				if GetInt("level.engines") > 0 then
					PlayLoop(engineLoop, GetPlayerTransform().pos, 1)
				end
			else
				PlayLoop(cockpitLoop, GetPlayerTransform().pos, 0.2)
			end
		end
	end