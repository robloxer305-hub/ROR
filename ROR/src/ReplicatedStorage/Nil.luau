local GroupConfig = {
	-- Group ID = settings

	Groups = {
		{ Id = 34457631, Color = Color3.new(1, 1, 1) },       -- White
		{ Id = 34532977, Color = Color3.new(1, 0, 0) },       -- Red
		{ Id = 34533001, Color = Color3.new(0, 1, 0) },       -- Green
		{ Id = 34516675, Color = Color3.new(1, 1, 0) },       -- Yellow
		{ Id = 34532987, Color = Color3.new(0.666667, 0, 1) },-- Purple
		{ Id = 34532997, Color = Color3.new(0, 0, 0) },       -- Black
		{ Id = 34532992, Color = Color3.new(0.333333, 0.333333, 0.498039) }, -- Gray
		{ Id = 34516651, Color = Color3.new(0.647059, 0.647059, 0.647059) }, -- Light gray
		{ Id = 34532981, Color = Color3.new(0, 0.807843, 0.807843) }, -- Teal
	},

	Priority = { 34457631, 34532977, 34533001, 34516675, 34532987, 34532997, 34532992, 34516651, 34532981 },
	Set = {
		[34457631] = true,
		[34532977] = true,
		[34533001] = true,
		[34516675] = true,
		[34532987] = true,
		[34532997] = true,
		[34532992] = true,
		[34516651] = true,
		[34532981] = true,
	},
}

return GroupConfig
