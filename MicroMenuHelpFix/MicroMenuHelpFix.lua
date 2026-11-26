-- MicroMenuHelpFix/MicroMenuHelpFix.lua
-- Moves the micro menu's help tips below the menu when it is in the top half of the screen, with an arrow of its
-- own pointing up. Only reads Blizzard's help tip tables and moves the tip frame: anything written into them, or
-- run in their scripts, would taint Blizzard code that shows a help tip and goes on to update the action bars.

local ADDON_NAME = ...

--------------------------------------------------
-- Configuration
--------------------------------------------------

local DEBUG = AlniDev and AlniDev.debug[ADDON_NAME] or false

local function DebugPrint(...)
    if DEBUG then print("|cff33ff99" .. ADDON_NAME .. ":|r", ...) end
end

-- HelpPlateArrowUp and HelpPlateArrow-GlowUp
local ARROW_FILE = "Interface\\TalentFrame\\TalentFrame-Parts"

--------------------------------------------------
-- Callouts
--------------------------------------------------

if not (HelpTip and HelpTip.Show and HelpTip.framePool and HelpTip.PointInfo and HelpTip.Rotations
    and HelpTip.DistanceOffsets and HelpTip.ArrowOffsets and HelpTip.ArrowGlowOffsets and HelpTip.ArrowRotation) then
    return
end

local arrow

---Offsets turned for an arrow direction, as HelpTip does it.
local function Turn(offsets, rotation)
    local x, y = offsets[1], offsets[2]
    if rotation.swapOffsets then
        x, y = y, x
    end
    return x * rotation.modOffsetX, y * rotation.modOffsetY
end

---Our arrow pointing up, built like HelpTip's own.
local function GetArrow()
    if arrow then
        return arrow
    end
    arrow = CreateFrame("Frame")
    arrow:SetSize(61, 61)
    local tex = arrow:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(ARROW_FILE)
    tex:SetTexCoord(0.78515625, 0.99218750, 0.58789063, 0.54687500)
    tex:SetSize(53, 21)
    tex:SetPoint("CENTER")
    local glow = arrow:CreateTexture(nil, "BORDER")
    glow:SetTexture(ARROW_FILE)
    glow:SetTexCoord(0.40625000, 0.66015625, 0.82812500, 0.77343750)
    glow:SetSize(65, 28)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(0.5)
    glow:SetPoint("CENTER", tex, "CENTER", Turn(HelpTip.ArrowGlowOffsets, HelpTip.Rotations[HelpTip.ArrowRotation.Up]))
    return arrow
end

---Puts a tip below its button when the button is in the top half of the screen.
---@return boolean flipped
local function Flip(tip)
    local info, region = tip.info, tip.relativeRegion
    if not (info and region and tip:IsShown()) then
        return false
    end
    local pointInfo = HelpTip.PointInfo[info.targetPoint or HelpTip.Point.BottomEdgeCenter]
    if not pointInfo or pointInfo.arrowRotation ~= HelpTip.ArrowRotation.Down then
        return false
    end
    local _, ry = region:GetCenter()
    local _, uy = UIParent:GetCenter()
    if not (ry and uy) or ry * region:GetEffectiveScale() <= uy * UIParent:GetEffectiveScale() then
        return false
    end

    local below = HelpTip.PointInfo[pointInfo.oppositePoint]
    local rotation = HelpTip.Rotations[below.arrowRotation]
    local alignment = tip.appliedAlignment or info.alignment or HelpTip.Alignment.Center
    local anchor = rotation.anchors[alignment]
    local x, y = Turn(HelpTip.DistanceOffsets[alignment], rotation)
    x, y = x + (info.offsetX or 0), y - (info.offsetY or 0)
    local point, relative, relativePoint, px, py = tip:GetPoint(1)
    if not (point == anchor and relative == region and relativePoint == below.relativeAnchor
        and math.abs((px or 0) - x) < 0.01 and math.abs((py or 0) - y) < 0.01) then
        tip:ClearAllPoints()
        tip:SetPoint(anchor, region, below.relativeAnchor, x, y)
        DebugPrint("micro menu callout moved below:", info.text)
    end

    if tip.Arrow and tip.Arrow:IsShown() then
        tip.Arrow:Hide()
    end
    local own = GetArrow()
    if info.hideArrow then
        own:Hide()
        return true
    end
    if own:GetParent() ~= tip then
        own:SetParent(tip)
    end
    own:SetFrameLevel(tip:GetFrameLevel() + 2)
    own:ClearAllPoints()
    own:SetPoint("CENTER", tip, anchor, Turn(HelpTip.ArrowOffsets[alignment], rotation))
    own:Show()
    return true
end

-- runs while a micro menu tip is up
local watcher = CreateFrame("Frame")
watcher:Hide()
watcher:SetScript("OnUpdate", function(self)
    local any, flipped = false, false
    for tip in HelpTip.framePool:EnumerateActive() do
        if tip.info and tip.info.system == "MicroButtons" then
            any = true
            flipped = Flip(tip) or flipped
        end
    end
    if arrow and not flipped then
        arrow:Hide()
    end
    if not any then
        self:Hide()
    end
end)

hooksecurefunc(HelpTip, "Show", function(_, _, info)
    if info and info.system == "MicroButtons" then
        watcher:Show()
    end
end)
