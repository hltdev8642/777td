function init()
	
	alarm0 = LoadLoop("MOD/main/Boeing 737/snd/alarms/0.ogg")
	alarm1 = LoadLoop("MOD/main/Boeing 737/snd/alarms/1.ogg")
	firealarm = LoadLoop("MOD/main/Boeing 737/snd/alarms/737_fire_alarm.ogg")
	firstalarms = FindShapes("alarm1",true)
	secondalarms = FindShapes("alarm2",true)
	alarmsActive = GetBoolParam("doAlarms",true)
	timer = 0
	local lightshapes = FindShapes("emergency",true)
	for s, shape in pairs(lightshapes) do
		SetShapeEmissiveScale(shape,0)
	end
	for s, shape in pairs(firstalarms) do
		SetShapeEmissiveScale(shape,0)
	end
	for s, shape in pairs(secondalarms) do
		SetShapeEmissiveScale(shape,0)
	end
end

function tick(dt)
	timer = timer + dt
	--[[if alarmsActive then
		PlayLoop(alarm0,GetShapeWorldTransform(firstalarms[1]).pos,0.2)
		for s, shape in pairs(firstalarms) do
			if IsShapeBroken(shape) then
				alarmsActive = false
			end
			if math.sin(timer*30) > 0 then
				SetShapeEmissiveScale(shape,1)
			else
				SetShapeEmissiveScale(shape,0)
			end
		end
		
	end --]]
	if GetInt("level.engines") < 2 and alarmsActive then
		PlayLoop(firealarm,GetShapeWorldTransform(secondalarms[1]).pos,0.6)
		if IsShapeBroken(secondalarms[1]) then
			alarmsActive = false
		end
	end
	if GetInt("level.engines") < 1 and alarmsActive then
		for s, shape in pairs(secondalarms) do
			PlayLoop(alarm1,GetShapeWorldTransform(secondalarms[1]).pos,0.4)
			SetShapeEmissiveScale(shape,(math.sin((timer+(s*0.2))*10)+0.7)*0.25)
			
			if IsShapeBroken(shape) then
				alarmsActive = false
			end
		end
	end

end

function round(v)
	return math.floor(v+0.5)
end