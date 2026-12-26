--!strict
-- The player's comfort settings. Kept for the session.

local Options = {}

Options.music = 0.7
Options.effects = 1
Options.snore = 0.6 -- on top of `effects`
Options.shake = true
Options.flashes = true

local listeners: { () -> () } = {}

function Options.onChange(listener: () -> ())
	table.insert(listeners, listener)
	listener()
end

function Options.set(name: string, value: any)
	(Options :: any)[name] = value
	for _, listener in listeners do
		listener()
	end
end

return Options
