-- Edit mode: put the Studio camera above the room for an overview screenshot
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(Vector3.new(0, 15.2, 30), Vector3.new(0, 0, -6))
cam.FieldOfView = 80
return "overview"
