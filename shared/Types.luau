--!strict
export type Inventory = {
	items: { [string]: boolean },
}

export type ProfileData = {
	version: number,
	credits: number,
	inventory: Inventory,
	settings: { graphics: { [string]: number } },
	purchases: { receipts: { [string]: number }, passes: { [string]: boolean } },
}

return {}
