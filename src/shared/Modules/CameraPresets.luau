--!strict
export type CameraPreset = {
	Id: string,
	Label: string,
	AttachmentName: string,
	DefaultFov: number,
	MinFov: number,
	MaxFov: number,
	FallbackOffset: Vector3,
	FallbackTargetOffset: Vector3,
}

local CameraPresets = {}
CameraPresets.TweenTime = 0.5
CameraPresets.TweenStyle = Enum.EasingStyle.Quint
CameraPresets.TweenDirection = Enum.EasingDirection.Out
CameraPresets.ZoomStep = 5

CameraPresets.Order = { "FULL", "FACE", "EYES", "LIPS" }

CameraPresets.Presets = {
	FULL = {
		Id = "FULL",
		Label = "FULL",
		AttachmentName = "Cam_Full",
		DefaultFov = 46,
		MinFov = 28,
		MaxFov = 64,
		FallbackOffset = Vector3.new(0, -0.4, -6.2),
		FallbackTargetOffset = Vector3.new(0, -0.5, 0),
	},
	FACE = {
		Id = "FACE",
		Label = "FACE",
		AttachmentName = "Cam_Face",
		DefaultFov = 36,
		MinFov = 20,
		MaxFov = 48,
		FallbackOffset = Vector3.new(0, 0.05, -2.9),
		FallbackTargetOffset = Vector3.new(0, 0.02, 0),
	},
	EYES = {
		Id = "EYES",
		Label = "EYES",
		AttachmentName = "Cam_Eyes",
		DefaultFov = 28,
		MinFov = 16,
		MaxFov = 40,
		FallbackOffset = Vector3.new(0, 0.14, -2.05),
		FallbackTargetOffset = Vector3.new(0, 0.12, 0),
	},
	LIPS = {
		Id = "LIPS",
		Label = "LIPS",
		AttachmentName = "Cam_Lips",
		DefaultFov = 26,
		MinFov = 15,
		MaxFov = 38,
		FallbackOffset = Vector3.new(0, -0.22, -1.85),
		FallbackTargetOffset = Vector3.new(0, -0.24, 0),
	},
} :: { [string]: CameraPreset }

return CameraPresets
