-- Pattern "eink_refresh". This file is copied unchanged
-- into every plugin, as <id>/refresh.lua: change the pattern first, then copy it again.
--
-- Chooses between an update without a flash ("ui") and a full one ("full"). KOReader only counts "partial"
-- refreshes towards its periodic flash, never "ui", so a plugin that uses "ui" has to count them itself.
local Refresh = {}
Refresh.__index = Refresh

-- limit: how many updates without a flash may follow each other before a full one clears the ghosting.
function Refresh.new(limit)
    return setmetatable({ limit = limit or 8, count = 0 }, Refresh)
end

-- A flash takes about a second on a Kindle, and an update without one sent while it runs collides with it and is lost, leaving its part of the screen white until something draws there again. So the first update without a flash in the seconds after one waits for the flash to end. settle takes the mode of every update the plugin sends, the ones from mode() included; called where KOReader reads the mode (a function passed to setDirty), the update sent last is the flash. On a computer, or without KOReader, it only returns the mode.
local SETTLE_SECONDS = 2
local FLASHES = { full = true, flashui = true, flashpartial = true }
local flashed_at

function Refresh.settle(mode)
    local ok, time = pcall(require, "ui/time")
    if not ok then
        return mode
    end
    local now = time.now()
    if FLASHES[mode] then
        flashed_at = now
    elseif flashed_at then
        if now - flashed_at < time.s(SETTLE_SECONDS) then
            require("device").screen:refreshWaitForLast()
        end
        flashed_at = nil
    end
    return mode
end

-- KOReader's "Avoid mandatory black flashes in UI" (Screen > E-ink settings). KOReader itself only turns
-- "flashui" and "flashpartial" into updates without a flash, never "full", so a plugin has to read it. Read at
-- each update, since it can change while the plugin is open.
function Refresh.avoid_flashing()
    local settings = rawget(_G, "G_reader_settings")
    return settings ~= nil and settings:isTrue("avoid_flashing_ui")
end

-- For an update that flashes because the screen changed whole (a window opening or closing): "full", or "ui"
-- when the reader asked KOReader to avoid those flashes.
function Refresh.flash()
    return Refresh.settle(Refresh.avoid_flashing() and "ui" or "full")
end

-- KOReader's "Flash buttons and menu items" (Screen > E-ink settings): whether a tap shows the button pressed,
-- in black, before what it does.
function Refresh.flash_taps()
    local settings = rawget(_G, "G_reader_settings")
    return settings == nil or settings:nilOrTrue("flash_ui")
end

-- kind names what is on the screen (a layout, a pane). The same kind again is a change inside it and gets
-- "ui"; a new kind, or the update after `limit` of them, gets "full". When the reader avoids flashes in the UI,
-- a new kind is one more update without a flash, and only the one after `limit` of them flashes, to clear the
-- ghosting, as KOReader keeps its own periodic flash of the reader with that setting.
function Refresh:mode(kind)
    local same = kind ~= nil and kind == self.kind
    if (same or Refresh.avoid_flashing()) and self.count < self.limit then
        self.kind, self.count = kind, self.count + 1
        return Refresh.settle("ui")
    end
    self.kind, self.count = kind, 0
    return Refresh.settle("full")
end

-- The next update is full, whatever its kind: for when something else covered the screen, such as a dialog
-- or the sleep screen. When the reader avoids flashes in the UI, it is only a new kind, and the count goes on.
function Refresh:reset()
    self.kind = nil
end

return Refresh
