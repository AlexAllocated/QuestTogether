-- SPDX-License-Identifier: GPL-3.0-only
-- Shared themed, scrollable pages for player-initiated reviews and troubleshooting.
local QT = _G.QuestTogether
function QT:CreateReviewPages(createWindow, close, present)
	local a = self
	return QT.LibChev.NewDiagnosticWizard({
		allowed = function(f) return not a:IsRuntimeRestricted() and (not f or a:CanMutateOwnedUI(f)) end,
		createWindow = createWindow,
		createFrame = function(kind, _, parent, template)
			return a:CreateOwnedUIFrame(a.CreateOwnedWindowFrame, kind, parent, template)
		end,
		guard = function(f, buttons) a:GuardGamepadWindowActions(f, buttons) end,
		scrollBar = function(f, scroll)
			f.scrollBar = a:CreateOwnedScrollBar(a.CreateOwnedWindowFrame, f, false, scroll)
			f.scrollBar:SetPoint("TOPLEFT", f.scroll, "TOPRIGHT", 8, 0)
		end,
		syncScroll = function(f, value)
			a:UpdateOwnedScrollBar(f.scrollBar, value, f.maximum, f.scroll:GetHeight(), 42)
		end,
		fit = function(f) a:FitScrollDialog(f) end,
		close = close,
		theme = function()
			local t = a:GetScrollWindowTheme()
			return {light=not t.dark, heading=t.heading, body=t.body, muted=t.muted, success=t.status.Ready,
				error=t.status.Unavailable, warning=t.status.Missing}
		end,
		present = present,
	})
end
