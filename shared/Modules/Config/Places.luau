--!strict
-- Every place (destination) in the experience. placeId = 0 means "not published yet" and is not travelable.
-- Fill in the real ids after publishing each place. playerCap documents the cap set in Studio place settings.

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
