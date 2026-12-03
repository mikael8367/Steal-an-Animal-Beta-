-- PROTOTIPO INCOMPLETO: NAO USAR EM PRODUCAO. Veja README.md.
--!strict
-- Server-only Roblox ModuleScript. This module stores a generic runtime-owned profile
-- and an offline-income balance. Never pass client-owned profile/rate data into this API.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local OfflineProfile = {}

local SCHEMA_VERSION = 1
local MAX_OFFLINE_SECONDS = 28800
local DEFAULT_LEASE_SECONDS = 120
local MIN_LEASE_SECONDS = 30
local MAX_LEASE_SECONDS = 600

local locks: {[string]: boolean} = {}

local function reportError(message: string)
	warn("[OfflineProfile] " .. message)
end

local function finiteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function validTimestamp(value: any, now: number): boolean
	return finiteNumber(value) and value > 0 and value <= now + 300
end

local function cloneTable(value: any, seen: {[any]: boolean}?, depth: number?): any
	if typeof(value) ~= "table" then
		return value
	end
	local visiting = seen or {}
	local level = depth or 0
	if level >= 64 then
		error("profile nesting exceeds 64 levels")
	end
	if visiting[value] then
		error("profile contains a cyclic table")
	end
	visiting[value] = true
	local copy = {}
	for key, child in pairs(value) do
		if typeof(key) == "table" or typeof(key) == "Instance" then
			error("profile has an unsupported table/Instance key")
		end
		copy[key] = cloneTable(child, visiting, level + 1)
	end
	visiting[value] = nil
	return copy
end

-- Serializes operations for a player within this server; DataStore UpdateAsync
-- provides the cross-server atomic lease check.
local function withLock(key: string, callback: () -> ...any): (boolean, ...any)
	while locks[key] do
		task.wait()
	end
	locks[key] = true
	local results = table.pack(pcall(callback))
	locks[key] = nil
	if not results[1] then
		return false, tostring(results[2])
	end
	return true, table.unpack(results, 2, results.n)
end

local function resolveStore(options: {[string]: any}): any
	if options.dataStore ~= nil then
		return options.dataStore
	end
	local storeName = options.storeName or "OfflineProfiles_v1"
	if typeof(storeName) ~= "string" or storeName == "" then
		error("storeName must be a non-empty string")
	end
	return DataStoreService:GetDataStore(storeName)
end

local function validateOptions(options: {[string]: any}): (number, number)
	local leaseSeconds = options.leaseSeconds or DEFAULT_LEASE_SECONDS
	if not finiteNumber(leaseSeconds) or leaseSeconds % 1 ~= 0
		or leaseSeconds < MIN_LEASE_SECONDS or leaseSeconds > MAX_LEASE_SECONDS then
		error("leaseSeconds must be an integer from 30 through 600")
	end
	local renewInterval = options.renewInterval or math.max(5, math.floor(leaseSeconds / 3))
	if not finiteNumber(renewInterval) or renewInterval <= 0 or renewInterval >= leaseSeconds then
		error("renewInterval must be positive and shorter than leaseSeconds")
	end
	return leaseSeconds, renewInterval
end

local function validRecord(record: any, now: number): boolean
	if typeof(record) ~= "table" or record.schemaVersion ~= SCHEMA_VERSION
		or typeof(record.profile) ~= "table"
		or not finiteNumber(record.pendingOffline) or record.pendingOffline < 0
		or not validTimestamp(record.lastSeen, now) then
		return false
	end
	if record.lease ~= nil then
		if typeof(record.lease) ~= "table" or typeof(record.lease.id) ~= "string"
			or record.lease.id == "" or not finiteNumber(record.lease.expiresAt)
			or record.lease.expiresAt <= 0 or record.lease.expiresAt > now + MAX_LEASE_SECONDS + 300 then
			return false
		end
	end
	return true
end

-- Pure calculation: clamps duration to the required 8-hour maximum.
function OfflineProfile.CalculateOfflineIncome(ratePerSecond: number, elapsedSeconds: number): (number?, number?)
	if not finiteNumber(ratePerSecond) or ratePerSecond < 0
		or not finiteNumber(elapsedSeconds) or elapsedSeconds < 0 then
		return nil, nil
	end
	local elapsed = math.min(elapsedSeconds, MAX_OFFLINE_SECONDS)
	local amount = ratePerSecond * elapsed
	if not finiteNumber(amount) or amount < 0 then
		return nil, nil
	end
	return amount, elapsed
end

local function rateForProfile(options: {[string]: any}, profile: any): number
	local rate = options.offlineRate or 0
	if options.getIncomeRate ~= nil then
		if typeof(options.getIncomeRate) ~= "function" then
			error("getIncomeRate must be a function")
		end
		-- This callback runs inside UpdateAsync and can be retried: it must be
		-- deterministic, non-yielding, server-only, and side-effect free.
		rate = options.getIncomeRate(profile)
	end
	if not finiteNumber(rate) or rate < 0 then
		error("server income rate must be a finite non-negative number")
	end
	return rate
end

local function keyForUser(userId: any): (string, string)
	if not finiteNumber(userId) or userId < 1 or userId % 1 ~= 0 then
		error("userId must be a positive integer Roblox UserId")
	end
	local userKey = tostring(userId)
	return "u:" .. userKey, userKey
end

local function updateOwned(session: any, profileSnapshot: any, operation: string, leaseSeconds: number, applyPendingCredit: (({[any]: any}, number) -> ())?): (boolean, any, string?, any?)
	local updateError: string? = nil
	local consumed: number? = nil
	local ok, result = pcall(function()
		return session.store:UpdateAsync(session.key, function(old: any)
			updateError = nil
			consumed = nil
			local callbackNow = os.time()
			if not validRecord(old, callbackNow) or typeof(old.lease) ~= "table"
				or old.lease.id ~= session.leaseId
				or old.lease.expiresAt <= callbackNow then
				updateError = "profile lease is missing, expired, or malformed"
				return old
			end
			local profileToSave = profileSnapshot
			if operation == "collect" then
				if typeof(applyPendingCredit) ~= "function" then
					updateError = "collect requires an atomic pending-credit callback"
					return old
				end
				profileToSave = cloneTable(profileSnapshot)
				-- UpdateAsync may retry this callback. The credit function must be
				-- deterministic, non-yielding, and free of external side effects.
				applyPendingCredit(profileToSave, old.pendingOffline)
				if typeof(profileToSave) ~= "table" then
					updateError = "pending-credit callback produced an invalid profile"
					return old
				end
				profileToSave = cloneTable(profileToSave)
			end
			local updated = {
				schemaVersion = SCHEMA_VERSION,
				profile = profileToSave,
				pendingOffline = old.pendingOffline,
				lastSeen = old.lastSeen,
				savedAt = callbackNow,
				lease = { id = session.leaseId, expiresAt = callbackNow + leaseSeconds },
			}
			if operation == "collect" then
				consumed = old.pendingOffline
				updated.pendingOffline = 0
			elseif operation == "release" then
				updated.lastSeen = callbackNow
				updated.lease = nil
			end
			return updated
		end)
	end)
	if not ok then
		return false, nil, tostring(result)
	end
	if updateError ~= nil then
		return false, nil, updateError
	end
	if typeof(result) ~= "table" then
		return false, nil, "UpdateAsync returned no profile record"
	end
	if operation ~= "release" then
		if typeof(result.lease) ~= "table" or result.lease.id ~= session.leaseId then
			return false, nil, "profile lease ownership was lost"
		end
		session.leaseExpiresAt = result.lease.expiresAt
	end
	return true, consumed, nil, result.profile
end

local function startRenewal(session: any)
	task.spawn(function()
		while not session.released and not session.lost do
			task.wait(session.renewInterval)
			if session.released or session.lost then
				break
			end
			local saved, err = OfflineProfile.Save(session)
			if not saved then
				session.lastError = tostring(err)
				reportError("lease renewal/save failed for " .. session.key .. ": " .. tostring(err))
				if os.time() >= session.leaseExpiresAt then
					session.lost = true
					reportError("lease expired; session must stop granting profile actions for " .. session.key)
				end
			else
				session.lastError = nil
			end
		end
	end)
end

-- Load(userId, defaultProfile, options?) -> session, nil | nil, error
-- options: dataStore (test injection), storeName, leaseSeconds, renewInterval,
-- offlineRate, getIncomeRate(savedProfile). The rate is server-derived only.
function OfflineProfile.Load(userId: number, defaultProfile: {[any]: any}, options: {[string]: any}?): (any?, string?)
	local opts = options or {}
	if typeof(defaultProfile) ~= "table" then
		return nil, "defaultProfile must be a table"
	end
	local keyOk, lockKey, userKey = pcall(keyForUser, userId)
	if not keyOk then
		return nil, tostring(lockKey)
	end
	local leaseSeconds, renewInterval
	local setupOk, setupError = pcall(function()
		leaseSeconds, renewInterval = validateOptions(opts)
	end)
	if not setupOk then
		return nil, tostring(setupError)
	end
	local storeOk, store = pcall(resolveStore, opts)
	if not storeOk then
		return nil, tostring(store)
	end
	local leaseId = HttpService:GenerateGUID(false)
	local updateError: string? = nil
	local lockOk, lockResult, lockErr = withLock(lockKey, function()
		local callOk, result = pcall(function()
			return store:UpdateAsync("u:" .. userKey, function(old: any)
				updateError = nil
				local now = os.time()
				if old == nil then
					local initial = cloneTable(defaultProfile)
					local fresh = {
						schemaVersion = SCHEMA_VERSION,
						profile = initial,
						pendingOffline = 0,
						lastSeen = now,
						savedAt = now,
						lease = { id = leaseId, expiresAt = now + leaseSeconds },
					}
					return fresh
				end
				if not validRecord(old, now) then
					updateError = "stored profile failed schema/timestamp validation; refusing to overwrite"
					return old
				end
				if old.lease ~= nil and old.lease.id == leaseId and old.lease.expiresAt > now then
					return old
				end
				if old.lease ~= nil and old.lease.expiresAt > now then
					updateError = "another live session holds this profile lease"
					return old
				end
				local offlineStart = old.lastSeen
				if old.lease ~= nil then
					offlineStart = math.max(offlineStart, old.lease.expiresAt)
				end
				local elapsed = math.max(0, now - offlineStart)
				local rate = rateForProfile(opts, old.profile)
				local offlineAmount = OfflineProfile.CalculateOfflineIncome(rate, elapsed)
				if offlineAmount == nil then
					updateError = "offline income calculation failed; refusing to acquire lease"
					return old
				end
				local nextPending = old.pendingOffline + offlineAmount
				if not finiteNumber(nextPending) then
					updateError = "pending offline amount overflowed"
					return old
				end
				local acquired = {
					schemaVersion = SCHEMA_VERSION,
					profile = old.profile,
					pendingOffline = nextPending,
					lastSeen = now,
					savedAt = now,
					lease = { id = leaseId, expiresAt = now + leaseSeconds },
				}
				return acquired
			end)
		end)
		if not callOk then
			return nil, tostring(result)
		end
		if updateError ~= nil then
			return nil, updateError
		end
		if typeof(result) ~= "table" or typeof(result.lease) ~= "table" or result.lease.id ~= leaseId then
			return nil, "profile lease was not acquired"
		end
		return result
	end)
	if not lockOk then
		return nil, tostring(lockResult)
	end
	if lockResult == nil then
		return nil, tostring(lockErr or "profile load failed")
	end
	local record = lockResult
	local session = {
		store = store,
		key = "u:" .. userKey,
		userId = userId,
		leaseId = leaseId,
		leaseSeconds = leaseSeconds,
		renewInterval = renewInterval,
		leaseExpiresAt = record.lease.expiresAt,
		profile = record.profile,
		pendingOffline = record.pendingOffline,
		released = false,
		lost = false,
		lastError = nil,
	}
	startRenewal(session)
	return session, nil
end

-- Save(session, optionalProfile) -> true | false, error
function OfflineProfile.Save(session: any, profile: {[any]: any}?): (boolean, string?)
	if typeof(session) ~= "table" or session.released or session.lost then
		return false, "session is not active"
	end
	local lockOk, result, lockErr = withLock(session.key, function()
		local cloneOk, snapshot = pcall(cloneTable, profile or session.profile)
		if not cloneOk then
			return false, tostring(snapshot)
		end
		local saved, _, err = updateOwned(session, snapshot, "save", session.leaseSeconds)
		if saved then
			session.profile = snapshot
			return true
		end
		return false, err
	end)
	if not lockOk then
		return false, tostring(result)
	end
	if result ~= true then
		return false, tostring(lockErr or "profile save failed")
	end
	return true, nil
end

-- CollectPending commits the credited profile and clears pendingOffline in the
-- same UpdateAsync write. The callback is retried with UpdateAsync and therefore
-- must be deterministic, non-yielding, and free of side effects outside profile.
function OfflineProfile.CollectPending(
	session: any,
	profile: {[any]: any}?,
	applyPendingCredit: (({[any]: any}, number) -> ())?
): (number?, string?)
	if typeof(session) ~= "table" or session.released or session.lost then
		return nil, "session is not active"
	end
	if typeof(applyPendingCredit) ~= "function" then
		return nil, "an atomic pending-credit callback is required"
	end
	local lockOk, amount, lockErr = withLock(session.key, function()
		local cloneOk, snapshot = pcall(cloneTable, profile or session.profile)
		if not cloneOk then
			return nil, tostring(snapshot)
		end
		local saved, consumed, err, committedProfile = updateOwned(
			session, snapshot, "collect", session.leaseSeconds, applyPendingCredit
		)
		if not saved then
			return nil, err
		end
		session.profile = committedProfile
		session.pendingOffline = 0
		return consumed
	end)
	if not lockOk then
		return nil, tostring(amount)
	end
	if not finiteNumber(amount) then
		return nil, tostring(lockErr or "pending collection failed")
	end
	return amount, nil
end

-- Release(session, optionalProfile) -> true | false, error
function OfflineProfile.Release(session: any, profile: {[any]: any}?): (boolean, string?)
	if typeof(session) ~= "table" or session.released then
		return false, "session is not active"
	end
	local lockOk, result, lockErr = withLock(session.key, function()
		local cloneOk, snapshot = pcall(cloneTable, profile or session.profile)
		if not cloneOk then
			return false, tostring(snapshot)
		end
		local saved, _, err = updateOwned(session, snapshot, "release", session.leaseSeconds)
		if not saved then
			return false, err
		end
		session.profile = snapshot
		session.released = true
		return true
	end)
	if not lockOk then
		return false, tostring(result)
	end
	if result ~= true then
		return false, tostring(lockErr or "profile release failed")
	end
	return true, nil
end

function OfflineProfile.GetStatus(session: any): {[string]: any}
	if typeof(session) ~= "table" then
		return { active = false, error = "invalid session" }
	end
	return {
		active = not session.released and not session.lost,
		leaseExpiresAt = session.leaseExpiresAt,
		pendingOffline = session.pendingOffline,
		lastError = session.lastError,
	}
end

return OfflineProfile
