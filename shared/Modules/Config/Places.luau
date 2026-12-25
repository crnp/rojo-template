--!strict
-- Every place players can be teleported to. placeId = 0 means "not published yet".
-- Fill in the real ids after publishing each place.

export type PlaceEntry = {
	key: string,
	placeId: number,
	displayName: string,
	description: string,
}

local places: { [string]: PlaceEntry } = {
	main = {
		key = "main",
		placeId = 0,
		displayName = "main",
		description = "",
	},
}

return places
