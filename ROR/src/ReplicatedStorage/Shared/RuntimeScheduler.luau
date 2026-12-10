local RunService = game:GetService("RunService")

local tasks = {}
local nextId = 0

local heartbeatConnection = RunService.Heartbeat:Connect(function(deltaTime)
	for id, taskData in pairs(tasks) do
		taskData.elapsed += deltaTime
		if taskData.elapsed >= taskData.interval then
			taskData.elapsed -= taskData.interval
			local keepAlive = taskData.callback(deltaTime)
			if keepAlive == false then
				tasks[id] = nil
			end
		end
	end
end)

local RuntimeScheduler = {}

function RuntimeScheduler.every(interval: number, callback: (number) -> boolean?): () -> ()
	assert(type(interval) == "number" and interval > 0, "interval must be greater than zero")
	assert(type(callback) == "function", "callback must be a function")

	nextId += 1
	local id = nextId
	tasks[id] = {
		interval = interval,
		elapsed = 0,
		callback = callback,
	}

	local subscribed = true
	return function()
		if subscribed then
			subscribed = false
			tasks[id] = nil
		end
	end
end

function RuntimeScheduler.destroy()
	heartbeatConnection:Disconnect()
	table.clear(tasks)
end

return table.freeze(RuntimeScheduler)
