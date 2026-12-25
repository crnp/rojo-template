--!strict
-- Minimal pure-Luau signal. Handlers run in their own thread so one failure cannot break the others.

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal = {
	Connect: (self: Signal, handler: (...any) -> ()) -> Connection,
	Once: (self: Signal, handler: (...any) -> ()) -> Connection,
	Fire: (self: Signal, ...any) -> (),
	DisconnectAll: (self: Signal) -> (),
}

local SignalClass = {}
SignalClass.__index = SignalClass

local Signal = {}

function Signal.new(): Signal
	local self = setmetatable({ _handlers = {} :: { any } }, SignalClass)
	return (self :: any) :: Signal
end

function SignalClass.Connect(self: any, handler: (...any) -> ()): Connection
	local connection = { Connected = true, _handler = handler }
	function connection.Disconnect(conn: any)
		conn.Connected = false
		local index = table.find(self._handlers, conn)
		if index then
			table.remove(self._handlers, index)
		end
	end
	table.insert(self._handlers, connection)
	return connection :: any
end

function SignalClass.Once(self: any, handler: (...any) -> ()): Connection
	local connection: Connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		handler(...)
	end)
	return connection
end

function SignalClass.Fire(self: any, ...: any)
	-- Copy so handlers can disconnect while we iterate.
	local snapshot = table.clone(self._handlers)
	for _, connection in snapshot do
		if connection.Connected then
			task.spawn(connection._handler, ...)
		end
	end
end

function SignalClass.DisconnectAll(self: any)
	for _, connection in self._handlers do
		connection.Connected = false
	end
	table.clear(self._handlers)
end

return Signal
