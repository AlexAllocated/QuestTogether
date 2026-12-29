-- SPDX-License-Identifier: GPL-3.0-only
-- Party owns the summary certificate. A detail can update summary fields,
-- but counter-only changes belong to the per-quest subscription.
local QT = _G.QuestTogether
function QT:SamePartyQuestSummary(a, b)
	return a == b or (a and b and (a.questTitle or "") == (b.questTitle or "")
		and (a.isComplete == true) == (b.isComplete == true) and a.isPushable == b.isPushable)
end

-- Publish a snapshot and its certificate together. Installed entry maps are not
-- mutated in place: refreshes stage privately and detail updates replace the map.
-- Passing nil retires all evidence owned by the previous snapshot.
function QT:SetPartyQuestMemberSnapshot(member, entries, revision, sampledAt)
	if not entries or member.isLocal or member.revision ~= revision then
		self:CancelPartyQuestCompletionRequest(member)
		member.questHistory = {}
		member.historyFailures = {}
		member.historyGeneration = (member.historyGeneration or 0) + 1
	end
	member.summaryRevision = (member.summaryRevision or 0) + 1
	member.entries, member.revision, member.sampledAt =
		entries or {}, entries and revision or nil, entries and sampledAt or nil
end

function QT:UpdatePartyQuestMemberEntry(member, questId, entry)
	local previous = member.entries[questId]
	if self:SamePartyQuestSummary(previous, entry) then return false end
	local entries = {}
	for id, value in pairs(member.entries) do
		entries[id] = value
	end
	entries[questId] = entry
	-- Objective progress alone does not change the certified log. Ownership,
	-- title, readiness or shareability changes require a new full certificate.
	self:SetPartyQuestMemberSnapshot(member, entries, nil, member.sampledAt)
	return true
end

function QT:AcceptPartyQuestDetail(member, id, detail)
	if detail.questId ~= id or member.retired then return false end
	member.objectiveDetails[id] = detail
	if member.stale or detail.stale or not detail.hasEntry then return false end
	if member.sampledAt and (not detail.updatedAt or detail.updatedAt < member.sampledAt) then return false end
	return self:UpdatePartyQuestMemberEntry(member, id, detail.entry)
end

-- The tracker has lightweight view members. Resolve freshness against the
-- actual owner even when only a per-quest subscription reached the view.
function QT:GetPartyQuestEvidence(member, id)
	local detail = member.objectiveDetails and member.objectiveDetails[id]
	local owner = detail and detail.partyOwner or member
	local entry = member.entries[id]
	local expired = member.stale or owner.retired or owner.stale
	if expired then return detail, entry, true, "Unknown" end
	if detail and detail.stale then
		local summary = detail.summaryEntry
		if owner.sampledAt then summary = owner.entries[id] end
		return detail, entry, true, summary and summary.isComplete and "Ready" or "Unknown"
	end
	return detail, entry, false
end

-- A view can still reference the old membership until the next roster paint.
-- Scrub the view synchronously even when it was never a background peer.
function QT:DiscardIgnoredQuestMember(member)
	local id = member.requestId
	member.requestId, member.requesting, member.refreshToken = nil, nil, nil
	if id then self:ClearPendingQuestCompare(id, self:GetPendingQuestCompare(id), "cancelled") end
	self:ReleasePartyQuestProgress(member)
	member.objectiveDetails = {}
	self:SetPartyQuestMemberSnapshot(member, nil)
	member.state, member.supportsShareRequests = "unavailable", nil
end
