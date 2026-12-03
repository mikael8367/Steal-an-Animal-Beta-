-- PROTOTIPO INCOMPLETO: NAO USAR EM PRODUCAO. Veja README.md.
--!strict
-- GiftLedger: crash-recoverable, idempotent transfer protocol for Roblox profiles.
-- IMPORTANT: updateProfile must atomically mutate the latest persisted profile inside
-- UpdateAsync, validate the profile owner's active lease, and synchronize/refresh its
-- in-memory snapshot before any later save. On an ambiguous commit, block stale saves
-- until refreshed. Never pass client data directly to Start; read the item server-side.

local GiftLedger = {}
GiftLedger.__index = GiftLedger

local SCHEMA_VERSION = 1
local MAX_TX_ID = 47 -- keeps the `tx:`-prefixed key within Roblox's 50-char key limit
local MAX_NAME_LENGTH = 100
local MAX_ZONE_LENGTH = 80
local DEFAULT_CAPACITY = 5
local MAX_INDEX_ENTRIES = 128

local STATUS_RANK = {
	PREPARED = 1,
	SENDER_DEBITED = 2,
	COMPLETE = 3,
}

local function valueType(value: any): string
	if typeof then
		return typeof(value)
	end
	return type(value)
end

local function finiteNumber(value: any): boolean
	return valueType(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function positiveUserId(value: any): boolean
	return finiteNumber(value) and value >= 1 and value % 1 == 0 and value < 9007199254740992
end

local function cloneItem(item: any): {[string]: any}?
	if valueType(item) ~= "table"
		or valueType(item.id) ~= "string" or item.id == "" or #item.id > 64
		or valueType(item.name) ~= "string" or item.name == "" or #item.name > MAX_NAME_LENGTH
		or not finiteNumber(item.income) or item.income < 0
		or valueType(item.zoneId) ~= "string" or item.zoneId == "" or #item.zoneId > MAX_ZONE_LENGTH
		or (item.stored ~= nil and valueType(item.stored) ~= "boolean") then
		return nil
	end
	-- The supported MemeGame item record is intentionally explicit. This keeps
	-- DataStore serialization safe while preserving the game's identity fields.
	return {
		id = item.id,
		name = item.name,
		income = item.income,
		zoneId = item.zoneId,
		stored = item.stored == true,
	}
end

local function sameItem(a: any, b: any): boolean
	return valueType(a) == "table" and valueType(b) == "table"
		and a.id == b.id and a.name == b.name and a.income == b.income
		and a.zoneId == b.zoneId and (a.stored == true) == (b.stored == true)
end

local function validTxId(txId: any): boolean
	return valueType(txId) == "string" and #txId >= 1 and #txId <= MAX_TX_ID
end

-- Validate index arrays as a complete bounded set before any transform copies or
-- rewrites them. ipairs/# silently truncate sparse arrays, which could otherwise
-- drop a recovery transaction while leaving its profile mutation committed.
local function validateIndex(index: any): (boolean, string?)
	if valueType(index) ~= "table" or index.schemaVersion ~= SCHEMA_VERSION
		or valueType(index.txIds) ~= "table" then
		return false, "gift recovery index is malformed; refusing to overwrite"
	end
	local ids = index.txIds
	local count, maxIndex = 0, 0
	local seen = {}
	for key, txId in pairs(ids) do
		if not finiteNumber(key) then
			return false, "gift recovery index contains an invalid array key"
		end
		local numericKey = key :: number
		if numericKey < 1 or numericKey % 1 ~= 0 or numericKey > MAX_INDEX_ENTRIES then
			return false, "gift recovery index contains an invalid array key"
		end
		if not validTxId(txId) then
			return false, "gift recovery index contains an invalid transaction id"
		end
		if seen[txId] then
			return false, "gift recovery index contains duplicate transaction ids"
		end
		seen[txId] = true
		count += 1
		maxIndex = math.max(maxIndex, key)
	end
	if count ~= maxIndex then
		return false, "gift recovery index is sparse; refusing to lose entries"
	end
	return true, nil
end

local function validLedgerRecord(record: any): boolean
	return valueType(record) == "table"
		and record.schemaVersion == SCHEMA_VERSION
		and positiveUserId(record.senderUserId)
		and positiveUserId(record.recipientUserId)
		and record.senderUserId ~= record.recipientUserId
		and STATUS_RANK[record.status] ~= nil
		and cloneItem(record.item) ~= nil
end

local function transactionMatches(record: any, senderId: number, recipientId: number, item: {[string]: any}): boolean
	return validLedgerRecord(record)
		and record.senderUserId == senderId
		and record.recipientUserId == recipientId
		and sameItem(record.item, item)
end

local function cloneRecord(record: any): {[string]: any}
	return {
		schemaVersion = record.schemaVersion,
		senderUserId = record.senderUserId,
		recipientUserId = record.recipientUserId,
		status = record.status,
		item = cloneItem(record.item),
		createdAt = record.createdAt,
		updatedAt = record.updatedAt,
	}
end

local function pcallStoreCall(callback: () -> any): (boolean, any)
	local result = table.pack(pcall(callback))
	if not result[1] then
		return false, tostring(result[2])
	end
	return true, result[2]
end

function GiftLedger.new(options: {[string]: any})
	if valueType(options) ~= "table" then
		error("GiftLedger.new requires options")
	end
	local store = options.dataStore
	if store == nil then
		local dataStoreService = game:GetService("DataStoreService")
		store = dataStoreService:GetDataStore(options.storeName or "MemeGiftLedger_v1")
	end
	if store == nil or valueType(store.GetAsync) ~= "function" or valueType(store.UpdateAsync) ~= "function" then
		error("dataStore must provide GetAsync and UpdateAsync")
	end
	if valueType(options.updateProfile) ~= "function" then
		error("updateProfile(userId, mutateProfile) is required")
	end
	local http = options.httpService
	if http == nil and game then
		http = game:GetService("HttpService")
	end
	return setmetatable({
		_store = store,
		_updateProfile = options.updateProfile,
		_http = http,
		_generateId = options.idGenerator,
		_clock = options.clock or os.time,
		_getCapacity = options.getCapacity,
		}, GiftLedger)
end

function GiftLedger:_newId(): string
	if self._generateId then
		local id = self._generateId()
		if not validTxId(id) then error("idGenerator returned an invalid transaction id") end
		return id
	end
	if not self._http then error("HttpService or idGenerator is required") end
	return self._http:GenerateGUID(false)
end

function GiftLedger:_ledgerKey(txId: string): string
	return "tx:" .. txId
end

function GiftLedger:_indexKey(userId: number): string
	return "user:" .. tostring(userId) .. ":gift-index"
end

function GiftLedger:_readTransaction(txId: string): (any?, string?)
	local ok, value = pcallStoreCall(function()
		return self._store:GetAsync(self:_ledgerKey(txId))
	end)
	if not ok then return nil, value end
	if value == nil then return nil, "transaction does not exist" end
	if not validLedgerRecord(value) then return nil, "stored gift transaction is malformed; refusing to proceed" end
	return value, nil
end

function GiftLedger:_writePrepared(txId: string, senderId: number, recipientId: number, item: {[string]: any}): (boolean, string?)
	local callbackError: string? = nil
	local now = self._clock()
	local ok, result = pcallStoreCall(function()
		return self._store:UpdateAsync(self:_ledgerKey(txId), function(old: any)
			callbackError = nil
			if old == nil then
				return {
					schemaVersion = SCHEMA_VERSION,
					senderUserId = senderId,
					recipientUserId = recipientId,
					status = "PREPARED",
					item = item,
					createdAt = now,
					updatedAt = now,
				}
			end
			if not transactionMatches(old, senderId, recipientId, item) then
				callbackError = "transaction id was already used for different gift data"
				return old
			end
			return old
		end)
	end)
	if not ok then return false, result end
	if callbackError then return false, callbackError end
	if not transactionMatches(result, senderId, recipientId, item) then
		return false, "prepared transaction did not persist as expected"
	end
	return true, nil
end

function GiftLedger:_addToIndex(userId: number, txId: string): (boolean, string?)
	local callbackError: string? = nil
	local ok, result = pcallStoreCall(function()
		return self._store:UpdateAsync(self:_indexKey(userId), function(old: any)
			callbackError = nil
			local ids
			if old == nil then
				ids = {}
			else
				local valid, validationError = validateIndex(old)
				if not valid then
					callbackError = validationError
					return old
				end
				ids = table.clone(old.txIds)
			end
			for _, existing in ipairs(ids) do
				if existing == txId then
					return {schemaVersion = SCHEMA_VERSION, txIds = ids}
				end
			end
			if #ids >= MAX_INDEX_ENTRIES then
				callbackError = "too many unresolved gifts for this profile; recover pending gifts first"
				return old
			end
			table.insert(ids, txId)
			return {schemaVersion = SCHEMA_VERSION, txIds = ids}
		end)
	end)
	if not ok then return false, result end
	if callbackError then return false, callbackError end
	local validResult, resultError = validateIndex(result)
	if not validResult then
		return false, "gift recovery index write returned malformed data: " .. tostring(resultError)
	end
	for _, existing in ipairs(result.txIds) do
		if existing == txId then return true, nil end
	end
	return false, "gift recovery index entry was not persisted"
end

function GiftLedger:_removeFromIndex(userId: number, txId: string): (boolean, string?)
	local callbackError: string? = nil
	local ok, result = pcallStoreCall(function()
		return self._store:UpdateAsync(self:_indexKey(userId), function(old: any)
			callbackError = nil
			if old == nil then
				return {schemaVersion = SCHEMA_VERSION, txIds = {}}
			end
			local valid, validationError = validateIndex(old)
			if not valid then
				callbackError = validationError
				return old
			end
			local ids = {}
			for _, existing in ipairs(old.txIds) do
				if existing ~= txId then table.insert(ids, existing) end
			end
			return {schemaVersion = SCHEMA_VERSION, txIds = ids}
		end)
	end)
	if not ok then return false, result end
	if callbackError then return false, callbackError end
	local validResult, resultError = validateIndex(result)
	if not validResult then
		return false, "gift recovery index removal returned malformed data: " .. tostring(resultError)
	end
	for _, existing in ipairs(result.txIds) do
		if existing == txId then return false, "gift recovery index entry remains" end
	end
	return true, nil
end

function GiftLedger:_advance(txId: string, expected: string, nextStatus: string): (boolean, string?)
	local callbackError: string? = nil
	local now = self._clock()
	local ok, result = pcallStoreCall(function()
		return self._store:UpdateAsync(self:_ledgerKey(txId), function(old: any)
			callbackError = nil
			if not validLedgerRecord(old) then
				callbackError = "transaction record became malformed"
				return old
			end
			local rank = STATUS_RANK[old.status]
			if rank >= STATUS_RANK[nextStatus] then return old end
			if old.status ~= expected then
				callbackError = "transaction stage changed unexpectedly"
				return old
			end
			local updated = cloneRecord(old)
			updated.status = nextStatus
			updated.updatedAt = now
			return updated
		end)
	end)
	if not ok then return false, result end
	if callbackError then return false, callbackError end
	if not validLedgerRecord(result) or STATUS_RANK[result.status] < STATUS_RANK[nextStatus] then
		return false, "transaction stage did not advance"
	end
	return true, nil
end

function GiftLedger:_apply(userId: number, txId: string, role: string, item: {[string]: any}): (boolean, string?)
	local callbackError: string? = nil
	local ok, adapterOk, adapterErr = pcall(function()
		return self._updateProfile(userId, function(profile: any)
			callbackError = nil
			if valueType(profile) ~= "table" then
				callbackError = "profile is not a table"
				return
			end
			local ops = profile.giftLedgerOps
			if ops == nil then ops = {} profile.giftLedgerOps = ops end
			if valueType(ops) ~= "table" then
				callbackError = "profile giftLedgerOps field is malformed"
				return
			end
			local inventory = profile.memeInventory
			if inventory == nil then inventory = {} profile.memeInventory = inventory end
			if valueType(inventory) ~= "table" then
				callbackError = "profile memeInventory field is malformed"
				return
			end
			local matches = {}
			local identitySet = {}
			local itemCount, maxIndex = 0, 0
			for index, existing in pairs(inventory) do
				if not finiteNumber(index) or index < 1 or index % 1 ~= 0
					or valueType(existing) ~= "table" or not cloneItem(existing) then
					callbackError = "profile memeInventory has malformed entries"
					return
				end
				itemCount += 1
				maxIndex = math.max(maxIndex, index)
				if identitySet[existing.id] then
					callbackError = "profile memeInventory contains duplicate meme identities"
					return
				end
				identitySet[existing.id] = true
				if existing.id == item.id then table.insert(matches, index) end
			end
			if itemCount ~= maxIndex then
				callbackError = "profile memeInventory is not a dense array"
				return
			end
			local prior = ops[txId]
			if prior ~= nil then
				if prior ~= role then
					callbackError = "profile transaction marker conflicts"
					return
				end
				if role == "source" and #matches ~= 0 then
					callbackError = "source marker exists but source meme is still present"
				elseif role == "recipient" then
					local expected = cloneItem(item)
					expected.stored = true
					if #matches ~= 1 or not sameItem(inventory[matches[1]], expected) then
						callbackError = "recipient marker exists but delivered meme is inconsistent"
					end
				end
				return
			end
			if role == "source" then
				if #matches ~= 1 then
					callbackError = #matches == 0 and "source meme no longer exists" or "source profile has duplicate meme identities"
					return
				end
				if not sameItem(inventory[matches[1]], item) then
					callbackError = "source meme data changed since gift was prepared"
					return
				end
				table.remove(inventory, matches[1])
				ops[txId] = "source"
			elseif role == "recipient" then
				if #matches > 0 then
					callbackError = "recipient already has this meme identity without this transaction marker"
					return
				end
				local capacity = DEFAULT_CAPACITY
				if self._getCapacity then
					capacity = self._getCapacity(profile)
				elseif finiteNumber(profile.baseCapacity) then
					capacity = profile.baseCapacity
				end
				if not finiteNumber(capacity) or capacity < 0 or capacity % 1 ~= 0 then
					callbackError = "recipient capacity is invalid"
					return
				end
				local storedCount = 0
				for _, existing in ipairs(inventory) do
					if valueType(existing) == "table" and existing.stored == true then storedCount += 1 end
				end
				if storedCount >= capacity then
					callbackError = "recipient base has no stored meme capacity"
					return
				end
				local delivered = cloneItem(item)
				delivered.stored = true -- matches MemeGame's existing gift behavior
				table.insert(inventory, delivered)
				ops[txId] = "recipient"
			else
				callbackError = "unknown profile mutation role"
			end
		end)
	end)
	if not ok then return false, tostring(adapterOk) end
	if adapterOk ~= true then return false, tostring(adapterErr or "profile update was not committed") end
	if callbackError then return false, callbackError end
	return true, nil
end

function GiftLedger:_cleanupMarkers(record: any, txId: string): (boolean, string?)
	local errors = {}
	for _, participant in ipairs({
		{userId = record.senderUserId, role = "source"},
		{userId = record.recipientUserId, role = "recipient"},
	}) do
		local callbackError: string? = nil
		local ok, adapterOk, adapterErr = pcall(function()
			return self._updateProfile(participant.userId, function(profile: any)
				callbackError = nil
				if valueType(profile) ~= "table" then callbackError = "profile is not a table" return end
				local ops = profile.giftLedgerOps
				if ops == nil then return end
				if valueType(ops) ~= "table" then callbackError = "profile giftLedgerOps field is malformed" return end
				if ops[txId] == participant.role then ops[txId] = nil end
			end)
		end)
		if not ok or adapterOk ~= true or callbackError then
			table.insert(errors, tostring(callbackError or adapterErr or adapterOk))
		end
	end
	if #errors > 0 then return false, table.concat(errors, "; ") end
	return true, nil
end

function GiftLedger:_finish(record: any, txId: string): (boolean, string?)
	local cleaned, cleanupError = self:_cleanupMarkers(record, txId)
	if not cleaned then return false, "gift is committed; profile marker cleanup pending: " .. tostring(cleanupError) end
	local senderOk, senderErr = self:_removeFromIndex(record.senderUserId, txId)
	local recipientOk, recipientErr = self:_removeFromIndex(record.recipientUserId, txId)
	if not senderOk or not recipientOk then
		return false, "gift is committed; recovery-index cleanup pending: " .. tostring(senderErr or recipientErr)
	end
	return true, nil
end

-- Start is called only after server-side proximity, ownership, and item checks.
-- txId should be a stable server-side request id when retrying the same request.
function GiftLedger:Start(senderId: number, recipientId: number, sourceItem: any, txId: string?): (string?, string?, string?)
	if not positiveUserId(senderId) or not positiveUserId(recipientId) or senderId == recipientId then
		return nil, nil, "invalid sender or recipient UserId"
	end
	local item = cloneItem(sourceItem)
	if not item then return nil, nil, "invalid server-side meme item record" end
	local id = txId or self:_newId()
	if not validTxId(id) then return nil, nil, "invalid transaction id" end
	local stored, storeErr = self:_writePrepared(id, senderId, recipientId, item)
	if not stored then return id, nil, storeErr end
	local senderIndexed, senderIndexErr = self:_addToIndex(senderId, id)
	if not senderIndexed then return id, "PREPARED", senderIndexErr end
	local recipientIndexed, recipientIndexErr = self:_addToIndex(recipientId, id)
	if not recipientIndexed then return id, "PREPARED", recipientIndexErr end
	local _, status, err = self:Resume(id)
	return id, status, err
end

-- Resume is safe after timeouts/restarts. Each profile mutation is atomic and
-- carries a per-profile idempotency marker until its ledger stage is durable.
function GiftLedger:Resume(txId: string): (boolean, string?, string?)
	if not validTxId(txId) then return false, nil, "invalid transaction id" end
	local record, readErr = self:_readTransaction(txId)
	if not record then return false, nil, readErr end
	local senderIndexed, senderIndexErr = self:_addToIndex(record.senderUserId, txId)
	if not senderIndexed then return false, record.status, senderIndexErr end
	local recipientIndexed, recipientIndexErr = self:_addToIndex(record.recipientUserId, txId)
	if not recipientIndexed then return false, record.status, recipientIndexErr end

	if record.status == "PREPARED" then
		local applied, applyErr = self:_apply(record.senderUserId, txId, "source", record.item)
		if not applied then return false, record.status, applyErr end
		local advanced, advanceErr = self:_advance(txId, "PREPARED", "SENDER_DEBITED")
		if not advanced then return false, record.status, advanceErr end
		record.status = "SENDER_DEBITED"
	end
	if record.status == "SENDER_DEBITED" then
		local delivered, deliverErr = self:_apply(record.recipientUserId, txId, "recipient", record.item)
		if not delivered then return false, record.status, deliverErr end
		local advanced, advanceErr = self:_advance(txId, "SENDER_DEBITED", "COMPLETE")
		if not advanced then return false, record.status, advanceErr end
		record.status = "COMPLETE"
	end
	if record.status == "COMPLETE" then
		local finished, finishErr = self:_finish(record, txId)
		if not finished then return false, record.status, finishErr end
		return true, "COMPLETE", nil
	end
	return false, record.status, "unknown transaction state"
end

function GiftLedger:GetStatus(txId: string): (any?, string?)
	if not validTxId(txId) then return nil, "invalid transaction id" end
	return self:_readTransaction(txId)
end

-- Run at PlayerAdded and periodically for online players. The index is written
-- before either profile is changed, so every money/item-moving tx is discoverable.
function GiftLedger:RecoverUser(userId: number): ({[string]: any}?, string?)
	if not positiveUserId(userId) then return nil, "invalid UserId" end
	local ok, index = pcallStoreCall(function()
		return self._store:GetAsync(self:_indexKey(userId))
	end)
	if not ok then return nil, index end
	if index == nil then return {completed = 0, pending = 0, errors = {}}, nil end
	local valid, validationError = validateIndex(index)
	if not valid then return nil, validationError end
	local summary = {completed = 0, pending = 0, errors = {}}
	for _, txId in ipairs(index.txIds) do
		if not validTxId(txId) then
			table.insert(summary.errors, "invalid transaction id in recovery index")
		else
			local resumed, status, resumeErr = self:Resume(txId)
			if resumed then
				summary.completed += 1
			else
				summary.pending += 1
				table.insert(summary.errors, txId .. ": " .. tostring(resumeErr or status or "pending"))
			end
		end
	end
	return summary, nil
end

return GiftLedger
