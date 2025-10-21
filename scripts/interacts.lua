
speed = GetFloatParam("Speed", 2)


function init()
     switch = FindShape("DGDoor")
     joint1 = FindJoint("DG")
	 joint3 = FindJoint("DG2")
     joint2 = FindJoint("DG3")
	 
	 
SetJointMotor(joint1, 1.5)
SetJointMotor(joint3,  1.5)
SetJointMotor(joint2, 1.5)

		 
open = false
open2 = false

    SetTag(switch, "interact", "Open")

end


function tick()
    
	jointm = GetJointMovement(joint1)

    
if GetPlayerInteractShape() == switch and InputPressed("interact") then
        if open then
            open = false

         SetJointMotor(joint1, speed, 90000000)
		 SetJointMotor(joint3,  speed, 9000000)
		 SetJointMotor(joint2, speed, 90000000)
            SetTag(switch, "interact", "Open")

        else

            open = true
			
         SetJointMotor(joint1,  -speed, 9000000)
		 SetJointMotor(joint3,  -speed, 9000000)
		 SetJointMotor(joint2,  -speed, 9000000)
                SetTag(switch, "interact", "Close")
        end
		
    end
	
	
	
    end
