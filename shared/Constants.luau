--!strict

export type ConstantsType = {
	FUTURE_START: number,
	TIER_GOOD: number,
	TIER_MID: number,
	MAX_REROLLS: number,
	LOBBY_PLACE_ID: number,
	GAME_PLACE_ID: number,
	TELEPORT_DATA_VERSION: number,
	TELEPORT_RETRIES: number,
	ENABLED_PROVINCES: { string },
	ENABLED_JOBS: { string },
}

local ENABLED_PROVINCES: { string } = table.freeze({
	"Bangkok",
})

local ENABLED_JOBS: { string } = table.freeze({
	"Rider",
	"Journalist",
	"Conservationist",
})

local Constants: ConstantsType = table.freeze({
	FUTURE_START = 50,
	TIER_GOOD = 65,
	TIER_MID = 40,
	MAX_REROLLS = 1,
	LOBBY_PLACE_ID = 136461124024021,
	GAME_PLACE_ID = 78305770491279,
	TELEPORT_DATA_VERSION = 1,
	TELEPORT_RETRIES = 1,
	ENABLED_PROVINCES = ENABLED_PROVINCES,
	ENABLED_JOBS = ENABLED_JOBS,
})

return Constants
