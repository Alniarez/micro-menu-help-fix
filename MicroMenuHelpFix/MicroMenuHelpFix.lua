local ADDON_NAME = ...

local DEBUG = AlniDev and AlniDev.debug[ADDON_NAME] or false

local MICRO_MENU_SYSTEM = "MicroButtons"
local ARROW_TEXTURE_FILE = "Interface\\TalentFrame\\TalentFrame-Parts"
local ARROW_UP_TEXCOORDS = { 0.78515625, 0.99218750, 0.58789063, 0.54687500 }
local ARROW_GLOW_UP_TEXCOORDS = { 0.40625000, 0.66015625, 0.82812500, 0.77343750 }

local function DebugPrint(...)
    if DEBUG then print("|cff33ff99" .. ADDON_NAME .. ":|r", ...) end
end

if not (HelpTip and HelpTip.Show and HelpTip.framePool and HelpTip.PointInfo and HelpTip.Rotations
    and HelpTip.DistanceOffsets and HelpTip.ArrowOffsets and HelpTip.ArrowGlowOffsets and HelpTip.ArrowRotation) then
    return
end

local upArrow

local function RotateOffsets(offsets, rotation)
    local x, y = offsets[1], offsets[2]
    if rotation.swapOffsets then
        x, y = y, x
    end
    return x * rotation.modOffsetX, y * rotation.modOffsetY
end

local function GetUpArrow()
    if upArrow then
        return upArrow
    end
    upArrow = CreateFrame("Frame")
    upArrow:SetSize(61, 61)

    local arrowTexture = upArrow:CreateTexture(nil, "ARTWORK")
    arrowTexture:SetTexture(ARROW_TEXTURE_FILE)
    arrowTexture:SetTexCoord(unpack(ARROW_UP_TEXCOORDS))
    arrowTexture:SetSize(53, 21)
    arrowTexture:SetPoint("CENTER")

    local glowTexture = upArrow:CreateTexture(nil, "BORDER")
    glowTexture:SetTexture(ARROW_TEXTURE_FILE)
    glowTexture:SetTexCoord(unpack(ARROW_GLOW_UP_TEXCOORDS))
    glowTexture:SetSize(65, 28)
    glowTexture:SetBlendMode("ADD")
    glowTexture:SetAlpha(0.5)
    local upRotation = HelpTip.Rotations[HelpTip.ArrowRotation.Up]
    glowTexture:SetPoint("CENTER", arrowTexture, "CENTER", RotateOffsets(HelpTip.ArrowGlowOffsets, upRotation))
    return upArrow
end

local function IsInTopHalfOfScreen(region)
    local _, regionY = region:GetCenter()
    local _, screenY = UIParent:GetCenter()
    return regionY and screenY and regionY * region:GetEffectiveScale() > screenY * UIParent:GetEffectiveScale()
end

local function GetPointInfoAbove(tip)
    local pointInfo = HelpTip.PointInfo[tip.info.targetPoint or HelpTip.Point.BottomEdgeCenter]
    if pointInfo and pointInfo.arrowRotation == HelpTip.ArrowRotation.Down then
        return pointInfo
    end
    return nil
end

local function AnchorTipBelowButton(tip, pointInfoBelow, rotation, alignment, anchorPoint)
    local info, button = tip.info, tip.relativeRegion
    local x, y = RotateOffsets(HelpTip.DistanceOffsets[alignment], rotation)
    x, y = x + (info.offsetX or 0), y - (info.offsetY or 0)
    local point, relativeTo, relativePoint, currentX, currentY = tip:GetPoint(1)
    local alreadyBelow = point == anchorPoint and relativeTo == button
        and relativePoint == pointInfoBelow.relativeAnchor
        and math.abs((currentX or 0) - x) < 0.01 and math.abs((currentY or 0) - y) < 0.01
    if not alreadyBelow then
        tip:ClearAllPoints()
        tip:SetPoint(anchorPoint, button, pointInfoBelow.relativeAnchor, x, y)
        DebugPrint("micro menu callout moved below:", info.text)
    end
end

local function ShowUpArrowOnTip(tip, rotation, alignment, anchorPoint)
    if tip.Arrow and tip.Arrow:IsShown() then
        tip.Arrow:Hide()
    end
    local arrow = GetUpArrow()
    if tip.info.hideArrow then
        arrow:Hide()
        return
    end
    if arrow:GetParent() ~= tip then
        arrow:SetParent(tip)
    end
    arrow:SetFrameLevel(tip:GetFrameLevel() + 2)
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER", tip, anchorPoint, RotateOffsets(HelpTip.ArrowOffsets[alignment], rotation))
    arrow:Show()
end

local function MoveTipBelowButtonInTopHalf(tip)
    if not (tip.info and tip.relativeRegion and tip:IsShown()) then
        return false
    end
    local pointInfoAbove = GetPointInfoAbove(tip)
    if not pointInfoAbove or not IsInTopHalfOfScreen(tip.relativeRegion) then
        return false
    end
    local pointInfoBelow = HelpTip.PointInfo[pointInfoAbove.oppositePoint]
    local rotation = HelpTip.Rotations[pointInfoBelow.arrowRotation]
    local alignment = tip.appliedAlignment or tip.info.alignment or HelpTip.Alignment.Center
    local anchorPoint = rotation.anchors[alignment]
    AnchorTipBelowButton(tip, pointInfoBelow, rotation, alignment, anchorPoint)
    ShowUpArrowOnTip(tip, rotation, alignment, anchorPoint)
    return true
end

local function IsMicroMenuTip(tip)
    return tip.info and tip.info.system == MICRO_MENU_SYSTEM
end

local microMenuTipWatcher = CreateFrame("Frame")
microMenuTipWatcher:Hide()
microMenuTipWatcher:SetScript("OnUpdate", function(self)
    local anyMicroMenuTip, anyMoved = false, false
    for tip in HelpTip.framePool:EnumerateActive() do
        if IsMicroMenuTip(tip) then
            anyMicroMenuTip = true
            anyMoved = MoveTipBelowButtonInTopHalf(tip) or anyMoved
        end
    end
    if upArrow and not anyMoved then
        upArrow:Hide()
    end
    if not anyMicroMenuTip then
        self:Hide()
    end
end)

hooksecurefunc(HelpTip, "Show", function(_, _, info)
    if info and info.system == MICRO_MENU_SYSTEM then
        microMenuTipWatcher:Show()
    end
end)
