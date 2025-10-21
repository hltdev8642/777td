function init()
	door = FindShape("door")
	
	loc = FindLocation("loc")
	
	pos = GetLocationTransform(loc)
	
	leverJoint = FindJoint("leverJoint")
	--lmin, lmax = GetJointLimits(leverJoint)
end

function tick(dt)
	local p = GetJointMovement(leverJoint)
	SetJointMotorTarget(leverJoint, 0, 0.03)
	
	if p >= 0.1 then
		doorBlast()
	end
	
	--DebugPrint(p)
end

function doorBlast()
	SetBodyVelocity(GetShapeBody(door), Vec(-3, 0, 0))
	
	--particle setup
	ParticleType("smoke")
	ParticleColor(1, 1, 1)
	ParticleRadius(0.33)
	ParticleTile(3)
	ParticleAlpha(0.4)
	ParticleDrag(0)
	ParticleSticky(0)
	ParticleCollide(1)
	ParticleRotation(0)
	ParticleGravity(0)
	--particle spawn
	SpawnParticle(pos.pos, Vec(-3,0,0), 3)
end