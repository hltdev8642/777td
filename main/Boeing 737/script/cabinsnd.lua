--this script will play distorted music if the sound option has been enabled from the menu (on by default), and the map's easter egg layer has been loaded.

function init()
	cabinLoop = LoadLoop("MOD/main/Boeing 737/snd/AMB_-_Airplane_Tone-737-Floor-01-01-D100")
	decompressLoop = LoadLoop("MOD/main/Boeing 737/snd/plane_depressurized")
	engineLoop = LoadLoop("MOD/main/Boeing 737/snd/depressurized_engines")
	trigger = FindTrigger("cabinsnd", true)
end

function draw()	
		if IsPointInTrigger(trigger, GetPlayerTransform().pos) then
			if GetBool("level.depressurized") then
				if GetInt("level.engines") > 0 then
					PlayLoop(engineLoop, GetPlayerTransform().pos, 0.1)
				else
					PlayLoop(decompressLoop, GetPlayerTransform().pos, 2)
				end
			else
				PlayLoop(cabinLoop, GetPlayerTransform().pos, 2)
			end
		end
	end