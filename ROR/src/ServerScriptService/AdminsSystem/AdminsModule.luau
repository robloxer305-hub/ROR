-- AdminsModule

local Admins = {
	-- example:
	[3221466391] = "Owner",
	[0] = "Admin",
	[1897440195] = "Mod",
	[1725707155] = "Mod" 
}   

local module = {}

function module.GetRank(userId)
	local rank = Admins[userId]
	if rank then return rank end
	-- Private server owner gets Mod by default (not Admin, so they can't use reward commands)
	local psid = game.PrivateServerId
	local ownerId = game.PrivateServerOwnerId
	if typeof(psid) == "string" and psid ~= "" and typeof(ownerId) == "number" then
		if ownerId == userId then
			return "Mod"
		end
	end
	return nil
end

function module.IsAdmin(userId)
	-- Use GetRank to check if user has any rank (Owner, Admin, or Mod)
	local rank = module.GetRank(userId)
	return rank ~= nil
end

return module
