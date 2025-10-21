function init()
	joints = FindJoints("engine")
	for j, joint in pairs(joints) do
		SetJointMotor(joint, 20)
	end
	enginepos = GetLocationTransform(FindLocation("emit")).pos
end

function tick(dt)
	
	ParticleReset()
	ParticleColor(0.9,0.9,0.9)
	ParticleRadius(3,10)
	ParticleAlpha(0.3,0.0,"linear",0.03,0.9)
	ParticleCollide(0)
	ParticleGravity(0,-2)
	SpawnParticle(enginepos,Vec(math.random()-0.5,math.random()-0.5,30),20)
	
end

function VecMult(a,b)
	return Vec(a[1]*b[1],a[2]*b[2],a[3]*b[3])
end
