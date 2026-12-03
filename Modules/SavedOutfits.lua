local addonName, addon = ...
addon = LibStub("AceAddon-3.0"):GetAddon(addonName)

local L = LibStub("AceLocale-3.0"):GetLocale(addonName)


local MAX_DEFAULT_OUTFITS = C_TransmogCollection.GetNumMaxCustomSets()
local SET_OFFSET = addon.Globals.SET_OFFSET
--Coresponds to wardrobeOutfits



local function GetTableIndex(index)
	local numOutfits = #C_TransmogCollection.GetCustomSets()
	return index - numOutfits + 1
end


local function IsDefaultSet(outfitID)
	return addon.IsDefaultSet(outfitID)
	--return outfitID < MAX_DEFAULT_OUTFITS  -- #C_TransmogCollection.GetOutfits()--MAX_DEFAULT_OUTFITS 
end


function LookupOutfitIDFromName(name)
	local outfits = addon.GetOutfits(true)
	for i, data in ipairs(outfits) do
		if data.name == name then
			return data.outfitID
		end
	end
	return nil
end

function LookupIndexFromID(outfitID)
	 local outfits = addon.GetOutfits(true)
	for i, data in ipairs(outfits) do

		if data.index == outfitID then
			return data.index
		end
	end
	return nil
end

local function GetOutfitName(outfitID)
	local savedSets = addon.GetSavedList()
	for i, data in ipairs(savedSets) do
		if data.setID == outfitID then 
			return data.name
		end
	end
end
addon.GetOutfitName = GetOutfitName

StaticPopupDialogs["BW_NAME_TRANSMOG_OUTFIT"] = {
	preferredIndex = 3,
	text = TRANSMOG_OUTFIT_NAME,
	button1 = SAVE,
	button2 = CANCEL,
	OnAccept = function(dialog, data)
		BetterWardrobeOutfitManager:NameOutfit(dialog:GetEditBox():GetText(), data)
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	hasEditBox = 1,
	maxLetters = 31,
	OnShow = function(dialog, data)
		dialog:GetButton1():Disable();
		dialog:GetButton2():Enable();
		dialog:GetEditBox():SetFocus();
	end,
	OnHide = function(dialog, data)
		dialog:GetEditBox():SetText("")
	end,
	EditBoxOnEnterPressed = function(editBox, data)
		if (editBox:GetParent():GetButton1():IsEnabled()) then
			StaticPopup_OnClick(editBox:GetParent(), 1)
		end
	end,
	EditBoxOnTextChanged = function (editBox, data)
		local parent = editBox:GetParent()
		if (parent:GetEditBox():GetText() ~= "") then
			parent:GetButton1():Enable()
		else
			parent:GetButton1():Disable()
		end
	end,
	EditBoxOnEscapePressed = function(editBox, data)
		editBox:GetParent():Hide()
	end
}

StaticPopupDialogs["BW_CONFIRM_DELETE_TRANSMOG_OUTFIT"] = {
	preferredIndex = 3,
	text = TRANSMOG_OUTFIT_CONFIRM_DELETE,
	button1 = YES,
	button2 = NO,
	OnAccept = function (dialog, data) BetterWardrobeOutfitManager:DeleteOutfit(data) end,
	OnCancel = function (dialog, data) end,
	hideOnEscape = 1,
	timeout = 0,
	whileDead = 1,
}

StaticPopupDialogs["BW_CONFIRM_DELETE_TRANSMOG_CUSTOM_SET"] = {
	text = TRANSMOG_CUSTOM_SET_CONFIRM_DELETE,
	button1 = YES,
	button2 = NO,
	OnAccept = function (self) BetterWardrobeOutfitManager:DeleteOutfit(self.data) end,
	OnCancel = function(dialog, data) end,
	hideOnEscape = 1,
	timeout = 0,
	whileDead = 1,
};


StaticPopupDialogs["BW_TRANSMOG_OUTFIT_SOME_INVALID_APPEARANCES"] = {
	preferredIndex = 3,
	text = TRANSMOG_OUTFIT_SOME_INVALID_APPEARANCES,
	button1 = OKAY,
	button2 = CANCEL,
	OnShow = function(dialog, data)
		if (BetterWardrobeOutfitManager.name) then
			dialog:GetButton1():SetText(SAVE)
		else
			dialog:GetButton1():SetText(CONTINUE)
		end
	end,
	OnAccept = function(dialog, data)
		BetterWardrobeOutfitManager:ContinueWithSave()
	end,
	hideOnEscape = 1,
	timeout = 0,
	whileDead = 1,
}

local overwriteID
StaticPopupDialogs["BW_CONFIRM_OVERWRITE_TRANSMOG_OUTFIT"] = {
	preferredIndex = 3,
	text = TRANSMOG_OUTFIT_CONFIRM_OVERWRITE,
	button1 = YES,
	button2 = NO,
	OnAccept = function (dialog, data) 
		local name = data
		BetterWardrobeOutfitManager:DeleteOutfit(overwriteID)
		overwriteID = nil
		BetterWardrobeOutfitManager:NewOutfit(data)
		--BetterWardrobeOutfitManager:SaveOutfit(self.data)
		--if DressUpFrame:IsShown() then --todo fix
			--BW_DressingRoomOutfitFrameMixin:SaveOutfit(self.data)
		--else
			--BetterWardrobeOutfitManager:NewOutfit(self.data)
		--end
	end,
	OnCancel = function (dialog, data)
		local name = data
		dialog:Hide()
		local tmpDialog = StaticPopup_Show("BW_NAME_TRANSMOG_OUTFIT")
		if (tmpDialog) then
			dialog:GetEditBox():SetText(name)
		end
	end,
	hideOnEscape = 1,
	timeout = 0,
	whileDead = 1,
	noCancelOnEscape = 1,
}


--===================================================================================================================================

BetterWardrobeOutfitDropdownMixin = { }

function BetterWardrobeOutfitDropdownMixin:OnLoad()
	WowStyle1DropdownMixin.OnLoad(self);
	self:SetWidth(self.width or 200);
	self:SetDefaultText(GRAY_FONT_COLOR:WrapTextInColorCode(TRANSMOG_OUTFIT_NONE));

	self.SaveButton:SetScript("OnClick", function()	
		BetterWardrobeOutfitManager:StartOutfitSave(self, self:GetSelectedOutfitID());
	end);
end

function BetterWardrobeOutfitDropdownMixin:SetSelectedOutfitID(outfitID)
	self.selectedOutfitID = outfitID;
end

function BetterWardrobeOutfitDropdownMixin:GetSelectedOutfitID()
	return self.selectedOutfitID;
end

function BetterWardrobeOutfitDropdownMixin:OnShow()
	self:RegisterEvent("TRANSMOG_OUTFITS_CHANGED");
	self:RegisterEvent("TRANSMOGRIFY_UPDATE");

	self:SelectOutfit(self:GetLastOutfitID());
	self:InitOutfitDropdown();
end

function BetterWardrobeOutfitDropdownMixin:SelectOutfit(outfitID)
	if not outfitID then return end;
	self:SetSelectedOutfitID(outfitID);
	self:LoadOutfit(outfitID);
	self:UpdateSaveButton();

	self.selectedOutfitID = outfitID;
	if BetterWardrobeCollectionFrame then 
		BetterWardrobeCollectionFrame.SetsCollectionFrame.selectedSetID = outfitID;
	end
end

function BetterWardrobeOutfitDropdownMixin:OnHide()
	self:UnregisterEvent("TRANSMOG_OUTFITS_CHANGED");
	self:UnregisterEvent("TRANSMOGRIFY_UPDATE");
	BetterWardrobeOutfitManager:ClosePopups(self);
end

function BetterWardrobeOutfitDropdownMixin:OnEvent(event)
	if event == "TRANSMOG_OUTFITS_CHANGED" then
		-- Outfits may have been deleted, or their names changed, so we need to
		-- rebuild the menu state.
		self:GenerateMenu();
		self:UpdateSaveButton();
	elseif event == "TRANSMOGRIFY_UPDATE" then
		self:UpdateSaveButton();
	end
end

function BetterWardrobeOutfitDropdownMixin:UpdateSaveButton()
	if self:GetSelectedOutfitID() then
		self.SaveButton:SetEnabled(not self:IsOutfitDressed());
	else
		self.SaveButton:SetEnabled(false);
	end
end

function BetterWardrobeOutfitDropdownMixin:OnOutfitSaved(outfitID)
	if self:ShouldReplaceInvalidSources() then
		self:LoadOutfit(outfitID);
	end
end

function BetterWardrobeOutfitDropdownMixin:OnOutfitModified(outfitID)
	if self:ShouldReplaceInvalidSources() then
		self:LoadOutfit(outfitID);
	end
end

function BetterWardrobeOutfitDropdownMixin:InitOutfitDropdown()
	local function IsOutfitSelected(outfitID)
		return self:GetSelectedOutfitID() == outfitID;
	end
	
	local function SetOutfitSelected(outfitID)
		self:SelectOutfit(outfitID);
	end

	self:SetupMenu(function(dropdown, rootDescription)
		rootDescription:SetTag("BW_MENU_WARDROBE_OUTFITS");

		local extent = 20;
		local maxCharacters = 8;
		local maxScrollExtent = extent * maxCharacters;
		rootDescription:SetScrollMode(maxScrollExtent);

		local text = GREEN_FONT_COLOR:WrapTextInColorCode(TRANSMOG_OUTFIT_NEW);
		local button = rootDescription:CreateButton(text, function()
			if WardrobeTransmogFrame and HelpTip:IsShowing(WardrobeTransmogFrame, TRANSMOG_OUTFIT_DROPDOWN_TUTORIAL) then
				HelpTip:Hide(WardrobeTransmogFrame, TRANSMOG_OUTFIT_DROPDOWN_TUTORIAL);
				SetCVarBitfield("closedInfoFrames", LE_FRAME_TUTORIAL_TRANSMOG_OUTFIT_DROPDOWN, true);
			end
			BetterWardrobeOutfitManager:StartOutfitSave(self);
		end);

		button:AddInitializer(function(button, description, menu)
			local texture = button:AttachTexture();
			texture:SetSize(19,19);
			texture:SetPoint("LEFT");
			texture:SetTexture([[Interface\PaperDollInfoFrame\Character-Plus]]);

			local fontString = button.fontString;
			fontString:SetPoint("LEFT", texture, "RIGHT", 3, 0);
		end);

		local outfits = addon.GetOutfits(true)
		for i = 1, #outfits do
			local outfit = outfits[i]

			local name = NORMAL_FONT_COLOR_CODE..outfits[i].name..FONT_COLOR_CODE_CLOSE
			local icon = outfit.icon;
			local text = NORMAL_FONT_COLOR:WrapTextInColorCode(outfits[i].name);

			local radio = rootDescription:CreateButton(text, SetOutfitSelected, outfit.outfitID);
			radio:SetIsSelected(IsOutfitSelected);
			radio:AddInitializer(function(button, description, menu)
				local texture = button:AttachTexture();
				texture:SetSize(19,19);
				texture:SetPoint("LEFT");
				texture:SetTexture(icon);

				local fontString = button.fontString;
				fontString:SetPoint("LEFT", texture, "RIGHT", 3, 0);

				if outfit.outfitID == self:GetSelectedOutfitID() then
					local fontString2 = button:AttachFontString();
					fontString2:SetPoint("LEFT", button.fontString, "RIGHT");
					fontString2:SetHeight(16);

					local size = 20;
					fontString2:SetTextToFit(CreateSimpleTextureMarkup([[Interface\Buttons\UI-CheckBox-Check]], size, size));
				end

				local gearButton = MenuTemplates.AttachAutoHideGearButton(button);
				gearButton:SetPoint("RIGHT");

				MenuUtil.HookTooltipScripts(gearButton, function(tooltip)
					GameTooltip_SetTitle(tooltip, TRANSMOG_OUTFIT_EDIT);
				end);

				gearButton:SetScript("OnClick", function()
					BetterWardrobeOutfitEditFrame:ShowForOutfit(outfit.outfitID)
					menu:Close();
				end);
			end);
		end


	end);
end

function BetterWardrobeOutfitDropdownMixin:NewOutfit(outfitID)
	self:SetSelectedOutfitID(outfitID);
	self:InitOutfitDropdown();
	self:UpdateSaveButton();

	self:OnOutfitSaved(outfitID);
end

function BetterWardrobeOutfitDropdownMixin:GetLastOutfitID()
	-- Expected to return nil for the dropdown in DressUpModelFrame. See WardrobeOutfitMixin:GetLastOutfitID()
	-- for the regular implementation.
	return nil;
end

local function IsSourceArtifact(sourceID)
	--GetAppearanceSourceInfo takes a visualID (not sourceID) and returns a single info table now, not
	--positional values; GetSourceInfo already carries quality for a sourceID directly.
	local sourceInfo = C_TransmogCollection.GetSourceInfo(sourceID);
	return sourceInfo and sourceInfo.quality == Enum.ItemQuality.Artifact;
end

local function isHiddenAppearance(appearanceID, set_appearanceID, slotID)
	if set_appearanceID == 0 then return true end;
	local sourceInfo = C_TransmogCollection.GetSourceInfo(set_appearanceID);

	if sourceInfo then
		local isCollected = sourceInfo.isCollected;

		local isemptyslot = (appearanceID == 0);
		if not isCollected and isemptyslot then
			return true;
		end
	end
	return false;
end

function BetterWardrobeOutfitDropdownMixin:IsOutfitDressed()
	if not self.selectedOutfitID or self.selectedOutfitID == "" then
		return true
	end

	--if addon.GetSetType(self.selectedOutfitID) == "SavedBlizzard" then 

	if self.selectedOutfitID >= SET_OFFSET and self.selectedOutfitID <= SET_OFFSET+25 then 
		local selectedOutfitID = addon:GetBlizzID(self.selectedOutfitID);
		local outfitItemTransmogInfoList = C_TransmogCollection.GetCustomSetItemTransmogInfoList(selectedOutfitID);
		if not outfitItemTransmogInfoList then
			return true
		end

		local currentItemTransmogInfoList = self:GetItemTransmogInfoList();
		if not currentItemTransmogInfoList then
			return true;
		end

		for slotID, itemTransmogInfo in ipairs(currentItemTransmogInfoList) do
			if not itemTransmogInfo:IsEqual(outfitItemTransmogInfoList[slotID]) then
				if itemTransmogInfo.appearanceID ~= Constants.Transmog.NoTransmogID then
					return false;
				end
			end
		end
		return true;

	else
		local outfit = addon.GetSetInfo(self.selectedOutfitID); --addon.OutfitDB.char.outfits[LookupIndexFromID(self.selectedOutfitID)]
		if not outfit then
			return true;
		end

		local outfitItemTransmogInfoList = C_TransmogCollection.GetCustomSetItemTransmogInfoList(self.selectedOutfitID);
		local currentItemTransmogInfoList = self:GetItemTransmogInfoList();
		if not currentItemTransmogInfoList then
			return true;
		end

		for slotID, itemTransmogInfo in ipairs(currentItemTransmogInfoList) do
			if not itemTransmogInfo:IsEqual(outfitItemTransmogInfoList[slotID]) then
				if itemTransmogInfo.appearanceID ~= Constants.Transmog.NoTransmogID or outfitItemTransmogInfoList[slotID].appearanceID ~= Constants.Transmog.NoTransmogID then
					if not isHiddenAppearance(itemTransmogInfo.appearanceID, outfitItemTransmogInfoList[slotID].appearanceID, slotID) then
						return false;
					end
				end
				
			end
		end

		return true
	end
end

function BetterWardrobeOutfitDropdownMixin:IsDefaultSet(outfitID)
		return addon.IsDefaultSet(outfitID);
end

function BetterWardrobeOutfitDropdownMixin:ShouldReplaceInvalidSources()
	return self.replaceInvalidSources;
end

--===================================================================================================================================
BetterWardrobeOutfitManager = { }

BetterWardrobeOutfitManager.popups = {
	"BW_NAME_TRANSMOG_OUTFIT",
	"BW_CONFIRM_DELETE_TRANSMOG_OUTFIT",
	"CONFIRM_SAVE_TRANSMOG_OUTFIT",
	"BW_CONFIRM_OVERWRITE_TRANSMOG_OUTFIT",
	"TRANSMOG_OUTFIT_CHECKING_APPEARANCES",
	"BW_TRANSMOG_OUTFIT_SOME_INVALID_APPEARANCES",
	"TRANSMOG_OUTFIT_ALL_INVALID_APPEARANCES",
	"BETTER_WARDROBE_IMPORT_ITEM_POPUP",
	"BETTER_WARDROBE_IMPORT_SET_POPUP",
	"BW_TRANSMOG_CUSTOM_SET_CONFIRM_OVERWRITE",
	"BW_TRANSMOG_CUSTOM_SET_NAME",
	"BW_CONFIRM_DELETE_TRANSMOG_CUSTOM_SET"

}

local OUTFIT_FRAME_MIN_STRING_WIDTH = 152;
local OUTFIT_FRAME_MAX_STRING_WIDTH = 216;
local OUTFIT_FRAME_ADDED_PIXELS = 90;	-- pixels added to string width

function BetterWardrobeOutfitManager:NewOutfit(name)
	local outfitID = LookupOutfitIDFromName(name); --or  ((#C_TransmogCollection.GetOutfits() <= MAX_DEFAULT_OUTFITS) and #C_TransmogCollection.GetOutfits() -1 ) -- or #GetOutfits()-1
	local icon = QUESTION_MARK_ICON;
	local outfit;

	for slotID, itemTransmogInfo in ipairs(self.itemTransmogInfoList) do
		local appearanceID = itemTransmogInfo.appearanceID;
		if appearanceID ~= Constants.Transmog.NoTransmogID then
			local sourceInfo = C_TransmogCollection.GetAppearanceSourceInfo(appearanceID);
			icon = sourceInfo and sourceInfo.icon;
			if icon then
				break;
			end
		end
	end

	--[[local sources = {}
			for i, data in pairs(self.itemTransmogInfoList) do
				sources[i] = data.appearanceID
			end]]

	if (outfitID and IsDefaultSet(outfitID)) or (#C_TransmogCollection.GetCustomSets() < MAX_DEFAULT_OUTFITS)  then 
		outfitID = C_TransmogCollection.NewCustomSet(name, icon, self.itemTransmogInfoList);
	else
		if outfitID then 
			addon.OutfitDB.char.outfits[LookupIndexFromID(outfitID)]  = addon.OutfitDB.char.outfits[LookupIndexFromID(outfitID)] or {};
			outfit = addon.OutfitDB.char.outfits[LookupIndexFromID(outfitID)];
		else
			tinsert(addon.OutfitDB.char.outfits, {});
			outfit = addon.OutfitDB.char.outfits[#addon.OutfitDB.char.outfits];
		end
		outfit["name"] = name;
		----local icon = select(4, C_TransmogCollection.GetAppearanceSourceInfo(outfit[1]))
		outfit["icon"] = icon;
		--outfit.itemData = itemData

		local itemData = {};
		for i, data in pairs(self.itemTransmogInfoList) do
			outfit[i] = data.appearanceID;
			if i == 3 then
				outfit["offShoulder"] = data.secondaryAppearanceID or 0;
			elseif i == 16 then 
				outfit["mainHandEnchant"] = data.illusionID or 0;
			elseif i == 17 then 
				outfit["offHandEnchant"] = data.illusionID or 0;
			end
		end

		--outfit.sources = sources
		--outfit.itemTransmogInfoList =  self.itemTransmogInfoList or {}
		--outfitID = index
	end
	if outfitID then
		self:SaveLastOutfit(outfitID);
	end
	if ( self.dropdown ) then
		self.dropdown:NewOutfit(outfitID);
	end

	--addon.setdb.global.sets[addon.setdb:GetCurrentProfile()] = addon.GetSavedList()
	addon.setdb.global.sets[addon.setdb:GetCurrentProfile()] = addon.StoreBlizzardSets();
	addon.GetSavedList()
end

function BetterWardrobeOutfitManager:DeleteOutfit(outfitID)
	--if IsDefaultSet(outfitID) then
	--	C_TransmogCollection.DeleteOutfit(addon:GetBlizzID(outfitID))
	--else
		tremove(addon.OutfitDB.char.outfits, LookupIndexFromID(outfitID))
	--end

	--addon.setdb.global.sets[addon.setdb:GetCurrentProfile()] = addon.GetSavedList()
	-----addon.setdb.global.sets[addon.setdb:GetCurrentProfile()] = addon.StoreBlizzardSets();
	TransmogFrame.WardrobeCollection.TabContent.BW_ExtraSetsFrame:RefreshCollectionEntries()
	-- The custom-sets collection (vendor's own outfit cards) caches each card's customSetID as a
	-- raw index into addon.OutfitDB.char.outfits. The tremove above shifts every later outfit's
	-- position down by one, so without this refresh a still-displayed card can hold a now-stale
	-- index and crash (ipairs on nil) the next time something re-renders it, e.g. a tab switch.
	TransmogFrame.WardrobeCollection.TabContent.CustomSetsFrame2:RefreshCollectionEntries()

	addon:SendMessage("BW_TRANSMOG_COLLECTION_UPDATED");
end

function BetterWardrobeOutfitManager:NameOutfit(newName, outfitID)
	local outfits = addon.GetOutfits(true);
	for i = 1, #outfits do
		if (outfits[i].name == newName) then
			if (outfitID) then
				UIErrorsFrame:AddMessage(TRANSMOG_OUTFIT_ALREADY_EXISTS, 1.0, 0.1, 0.1, 1.0);
			else
				overwriteID = outfits[i].outfitID;
				BetterWardrobeOutfitManager:ShowPopup("BW_CONFIRM_OVERWRITE_TRANSMOG_OUTFIT", newName, nil, newName);
			end
			return
		end
	end

	if outfitID and IsDefaultSet(outfitID) then
		local blizzardID = addon:GetBlizzID(outfitID);
	-- this is a rename
		C_TransmogCollection.RenameCustomSet(blizzardID, newName);
	elseif outfitID then 
		local index = LookupIndexFromID(outfitID);
		addon.OutfitDB.char.outfits[index].name = newName;
	else
		-- this is a new outfit
		self:NewOutfit(newName);
	end
end

function BetterWardrobeOutfitManager:ShowPopup(popup, ...)
	-- close all other popups
	for _, listPopup in pairs(self.popups) do
		if ( listPopup ~= popup ) then
			StaticPopup_Hide(listPopup);
		end
	end
	if ( popup ~= BetterWardrobeOutfitEditFrame ) then
		StaticPopupSpecial_Hide(BetterWardrobeOutfitEditFrame);
	end

	if ( popup == BetterWardrobeOutfitEditFrame ) then
		StaticPopupSpecial_Show(BetterWardrobeOutfitEditFrame);
	else
		StaticPopup_Show(popup, ...);
	end
end

function BetterWardrobeOutfitManager:ClosePopups(requestingDropDown)
	if ( requestingDropDown and requestingDropDown ~= self.popupDropdown ) then
		return;
	end
	for _, popup in pairs(self.popups) do
		StaticPopup_Hide(popup);
	end
	StaticPopupSpecial_Hide(BetterWardrobeOutfitEditFrame)

	-- clean up
	self.itemTransmogInfoList = nil;
	self.hasAnyPendingAppearances = nil;
	self.hasAnyValidAppearances = nil;
	self.hasAnyInvalidAppearances = nil;
	self.outfitID = nil;
	self.dropdown = nil;
	self.name = nil;
	self.sources = nil;
end


function BetterWardrobeOutfitManager:StartOutfitSave(popupDropDown, outfitID)
	self.dropdown = popupDropDown;
	self.outfitID = outfitID;
	self:EvaluateAppearances();
end


function BetterWardrobeOutfitManager:EvaluateAppearance(appearanceID, category, transmogLocation)
	local preferredAppearanceID, hasAllData, canCollect;
	if self.dropdown:ShouldReplaceInvalidSources() then
		preferredAppearanceID, hasAllData, canCollect = CollectionWardrobeUtil.GetPreferredSourceID(appearanceID, nil, category, transmogLocation);
	else
		preferredAppearanceID = appearanceID;
		hasAllData, canCollect = C_TransmogCollection.PlayerCanCollectSource(appearanceID);
	end

	if canCollect then
		self.hasAnyValidAppearances = true;
	else
		if hasAllData then
			self.hasAnyInvalidAppearances = true;
		else
			self.hasAnyPendingAppearances = true;
		end
	end
	local isInvalidAppearance = hasAllData and not canCollect;
	return preferredAppearanceID, isInvalidAppearance;
end

function BetterWardrobeOutfitManager:EvaluateAppearances()
	self.hasAnyInvalidAppearances = false;
	self.hasAnyValidAppearances = false;
	self.hasAnyPendingAppearances = false;
	self.itemTransmogInfoList = self.dropdown:GetItemTransmogInfoList();
	-- all illusions are collectible
	for slotID, itemTransmogInfo in ipairs(self.itemTransmogInfoList) do
		local isValidAppearance = false;
		if TransmogUtil.IsValidTransmogSlotID(slotID) then
			local appearanceID = itemTransmogInfo.appearanceID;
			isValidAppearance = appearanceID ~= Constants.Transmog.NoTransmogID;
			-- skip offhand if mainhand is an appeance from Legion Artifacts category and the offhand matches the paired appearance
			if isValidAppearance and slotID == INVSLOT_OFFHAND then
				local mhInfo = self.itemTransmogInfoList[INVSLOT_MAINHAND];
				if mhInfo:IsMainHandPairedWeapon() then
					isValidAppearance = appearanceID ~= C_TransmogCollection.GetPairedArtifactAppearance(mhInfo.appearanceID);
				end
			end
			if isValidAppearance then
				local transmogLocation = TransmogUtil.CreateTransmogLocation(slotID, Enum.TransmogType.Appearance, false);
				local category = C_TransmogCollection.GetCategoryForItem(appearanceID);
				local preferredAppearanceID, isInvalidAppearance = self:EvaluateAppearance(appearanceID, category, transmogLocation);
				if isInvalidAppearance then
					isValidAppearance = false;
				else
					itemTransmogInfo.appearanceID = preferredAppearanceID;
				end
				-- secondary check
				if itemTransmogInfo.secondaryAppearanceID ~= Constants.Transmog.NoTransmogID and C_Transmog.CanHaveSecondaryAppearanceForSlotID(slotID) then
					local secondaryTransmogLocation = TransmogUtil.CreateTransmogLocation(slotID, Enum.TransmogType.Appearance, true);
					local secondaryCategory = C_TransmogCollection.GetCategoryForItem(itemTransmogInfo.secondaryAppearanceID);
					local secondaryPreferredAppearanceID, secondaryIsInvalidAppearance = self:EvaluateAppearance(itemTransmogInfo.secondaryAppearanceID, secondaryCategory, secondaryTransmogLocation);
					if secondaryIsInvalidAppearance then
						-- secondary is invalid, clear it
						itemTransmogInfo.secondaryAppearanceID = Constants.Transmog.NoTransmogID;
					else
						if isInvalidAppearance then
							-- secondary is valid but primary is invalid, make the secondary the primary
							isValidAppearance = true;
							itemTransmogInfo.appearanceID = secondaryPreferredAppearanceID;
							itemTransmogInfo.secondaryAppearanceID = Constants.Transmog.NoTransmogID;
						else
							-- both primary and secondary are valid
							itemTransmogInfo.secondaryAppearanceID = secondaryPreferredAppearanceID;
						end
					end
				end
			end
		end
		if not isValidAppearance then
			itemTransmogInfo:Clear();
		end
	end
	
	self:EvaluateSaveState();
end

function BetterWardrobeOutfitManager:EvaluateSaveState()
	--if self.hasAnyPendingAppearances then
		-- wait
		--if ( not StaticPopup_Visible("TRANSMOG_OUTFIT_CHECKING_APPEARANCES") ) then
			--BetterWardrobeOutfitManager:ShowPopup("TRANSMOG_OUTFIT_CHECKING_APPEARANCES", nil, nil, nil, WardrobeOutfitCheckAppearancesFrame);
			--print(1)
		--end
	--else
		StaticPopup_Hide("TRANSMOG_OUTFIT_CHECKING_APPEARANCES");
		if not self.hasAnyValidAppearances then
			-- stop
			BetterWardrobeOutfitManager:ShowPopup("TRANSMOG_OUTFIT_ALL_INVALID_APPEARANCES");
		elseif self.hasAnyInvalidAppearances then
			-- warn
			BetterWardrobeOutfitManager:ShowPopup("TRANSMOG_OUTFIT_SOME_INVALID_APPEARANCES");
		else
			BetterWardrobeOutfitManager:ContinueWithSave();
		end
	--end
end

function BetterWardrobeOutfitManager:ContinueWithSave()
	if self.outfitID and IsDefaultSet(self.outfitID) then
	-- this is a rename
		C_TransmogCollection.ModifyCustomSet(addon:GetBlizzID(self.outfitID), self.itemTransmogInfoList)
		self:SaveLastOutfit(self.outfitID);
		if ( self.dropdown ) then
			self.dropdown:OnOutfitModified(self.outfitID);
		end
		BetterWardrobeOutfitManager:ClosePopups()
	elseif self.outfitID then
			addon.OutfitDB.char.outfits[LookupIndexFromID(self.outfitID)]  = addon.OutfitDB.char.outfits[LookupIndexFromID(self.outfitID)] or {}
			outfit = addon.OutfitDB.char.outfits[LookupIndexFromID(self.outfitID)]
			--outfit.itemTransmogInfoList =  self.itemTransmogInfoList or {}
			local itemData = {}
			for i, data in pairs(self.itemTransmogInfoList) do
				local sourceInfo = C_TransmogCollection.GetSourceInfo(data.appearanceID)
				if sourceInfo then
					local appearanceID = sourceInfo.visualID
					local itemID = sourceInfo.itemID
					local itemMod = sourceInfo.itemModID
					local sourceID = sourceInfo.sourceID
					itemData[i] = {"'"..itemID..":"..itemMod.."'", sourceID, appearanceID}
				end
			end

			outfit.itemData = itemData
			BetterWardrobeOutfitManager:ClosePopups()
			addon.GetSavedList()

	else
		-- this is a new outfit
		BetterWardrobeOutfitFrame:ShowPopup("BW_NAME_TRANSMOG_OUTFIT")
	end
end

function BetterWardrobeOutfitManager:SaveLastOutfit(outfitID)
	local value = outfitID or "";
	local currentSpecIndex = GetCVarBool("transmogCurrentSpecOnly") and C_SpecializationInfo.GetSpecialization() or nil;
	for specIndex = 1, GetNumSpecializations() do
		if not currentSpecIndex or specIndex == currentSpecIndex then
			SetCVar("lastTransmogOutfitIDSpec"..specIndex, value);
		end
	end
end

function BetterWardrobeOutfitManager:OverwriteOutfit(outfitID)
	self.outfitID = outfitID;
	self:ContinueWithSave();
end

--===================================================================================================================================
BetterWardrobeOutfitEditFrameMixin = { }

function BetterWardrobeOutfitEditFrameMixin:ShowForOutfit(outfitID)
	BetterWardrobeOutfitFrame:Hide()
	BetterWardrobeOutfitFrame:ShowPopup(self)
	self.outfitID = outfitID
	local name = GetOutfitName(outfitID)
	self.EditBox:SetText(name)
end

function BetterWardrobeOutfitEditFrameMixin:OnDelete()
	BetterWardrobeOutfitFrame:Hide()
	local name = C_TransmogCollection.GetCustomSetInfo(addon:GetBlizzID(self.outfitID)) or self.name or ""
	BetterWardrobeOutfitFrame:ShowPopup("BW_CONFIRM_DELETE_TRANSMOG_OUTFIT", name, nil,  self.outfitID)
end

function BetterWardrobeOutfitEditFrameMixin:OnAccept()
	if ( not self.AcceptButton:IsEnabled() ) then
		return
	end
	StaticPopupSpecial_Hide(self)
	BetterWardrobeOutfitFrame:NameOutfit(self.EditBox:GetText(), self.outfitID)
	addon:SendMessage("BW_TRANSMOG_COLLECTION_UPDATED")
end

--===================================================================================================================================
BetterWardrobeOutfitCheckAppearancesMixin = { }

function BetterWardrobeOutfitCheckAppearancesMixin:OnShow()
	LoadingSpinnerMixin.OnShow(self);
	self:RegisterEvent("TRANSMOG_COLLECTION_ITEM_UPDATE");
	self:RegisterEvent("TRANSMOG_SOURCE_COLLECTABILITY_UPDATE")
end

function BetterWardrobeOutfitCheckAppearancesMixin:OnHide()
	self:UnregisterEvent("TRANSMOG_COLLECTION_ITEM_UPDATE");
	self:UnregisterEvent("TRANSMOG_SOURCE_COLLECTABILITY_UPDATE")
	self.reevaluate = nil;
end

function BetterWardrobeOutfitCheckAppearancesMixin:OnEvent(event, appearanceID, canCollect)
	self.reevaluate = true;
end

function BetterWardrobeOutfitCheckAppearancesMixin:OnUpdate()
	if self.reevaluate then
		self.reevaluate = nil;
		BetterWardrobeOutfitManager:EvaluateAppearances();
	end
end



--Midnight

local function isDefaultSet()
	local customSets = C_TransmogCollection.GetCustomSets();
	--Use Ingame Manager if below cap
	if #customSets <= 24  then
		return true
	end
	return false
end



function addon:ModifyCustomSet(customSetIDToRename, dialogData)
	local icon;
	for _slotID, itemTransmogInfo in ipairs(dialogData) do
		local appearanceID = itemTransmogInfo.appearanceID;
		if appearanceID ~= Constants.Transmog.NoTransmogID then
			local appearanceSourceInfo = C_TransmogCollection.GetAppearanceSourceInfo(appearanceID);
			if appearanceSourceInfo and appearanceSourceInfo.icon then
				icon = appearanceSourceInfo.icon;
				break;
			end
		end
	end
	local outfit = addon.OutfitDB.char.outfits[LookupIndexFromID(customSetIDToRename)];
	local itemData = {};
	for i, data in pairs(dialogData) do
		outfit[i] = data.appearanceID;
		if i == 3 then
			outfit["offShoulder"] = data.secondaryAppearanceID or 0;
		elseif i == 16 then 
			outfit["mainHandEnchant"] = data.illusionID or 0;
		elseif i == 17 then 
			outfit["offHandEnchant"] = data.illusionID or 0;
		end
	end

	TransmogFrame.WardrobeCollection.TabContent.BW_ExtraSetsFrame:RefreshCollectionEntries()

	BetterWardrobeOutfitManager:ClosePopups();


end

local function NameExtraCustomSet(newName, customSetIDToRename, dialogData)
	--print("Saved ExtendedSet")

	local icon;
	for _slotID, itemTransmogInfo in ipairs(WardrobeCustomSetManager.itemTransmogInfoList) do
		local appearanceID = itemTransmogInfo.appearanceID;
		if appearanceID ~= Constants.Transmog.NoTransmogID then
			local appearanceSourceInfo = C_TransmogCollection.GetAppearanceSourceInfo(appearanceID);
			if appearanceSourceInfo and appearanceSourceInfo.icon then
				icon = appearanceSourceInfo.icon;
				break;
			end
		end
	end
	local outfit
	if customSetIDToRename then 
		addon.OutfitDB.char.outfits[LookupIndexFromID(customSetIDToRename)]  = addon.OutfitDB.char.outfits[LookupIndexFromID(customSetIDToRename)] or {};
		outfit = addon.OutfitDB.char.outfits[LookupIndexFromID(customSetIDToRename)];
		outfit["name"] = newName;
		TransmogFrame.WardrobeCollection.TabContent.BW_ExtraSetsFrame:RefreshCollectionEntries()

		BetterWardrobeOutfitManager:ClosePopups();
		return
	else
		tinsert(addon.OutfitDB.char.outfits, {});
		outfit = addon.OutfitDB.char.outfits[#addon.OutfitDB.char.outfits];
	end
	outfit["name"] = newName;
	outfit["icon"] = icon;

	local itemData = {};
	for i, data in pairs(WardrobeCustomSetManager.itemTransmogInfoList) do
		outfit[i] = data.appearanceID;
		if i == 3 then
			outfit["offShoulder"] = data.secondaryAppearanceID or 0;
		elseif i == 16 then 
			outfit["mainHandEnchant"] = data.illusionID or 0;
		elseif i == 17 then 
			outfit["offHandEnchant"] = data.illusionID or 0;
		end
	end

	TransmogFrame.WardrobeCollection.TabContent.BW_ExtraSetsFrame:RefreshCollectionEntries()

	BetterWardrobeOutfitManager:ClosePopups();

end

--The Character/Shared-filtered browser (where "+ New Custom Set" and the Shared Sets list live) is a
--separate frame from BW_ExtraSetsFrame and needs its own refresh after any shared-set data change.
local function RefreshSharedSetLists()
	TransmogFrame.WardrobeCollection.TabContent.BW_ExtraSetsFrame:RefreshCollectionEntries()
	local customSetsFrame = TransmogFrame.WardrobeCollection.TabContent.BW_ExtraCustomSetsFrame
	if customSetsFrame and customSetsFrame:IsShown() then
		customSetsFrame:RefreshCollectionEntries()
	end
end

local function SaveSharedCustomSet(newName)
	if not addon:SaveSharedSet(newName, WardrobeCustomSetManager.itemTransmogInfoList) then
		return
	end

	RefreshSharedSetLists()

	BetterWardrobeOutfitManager:ClosePopups();
end

StaticPopupDialogs["BW_RENAME_SHARED_SET"] = {
	preferredIndex = 3,
	text = TRANSMOG_CUSTOM_SET_NAME,
	button1 = SAVE,
	button2 = CANCEL,
	OnAccept = function(dialog, data)
		if addon:RenameOwnSharedSet(data.savedIndex, dialog:GetEditBox():GetText()) then
			RefreshSharedSetLists()
		end
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	hasEditBox = 1,
	maxLetters = 31,
	OnShow = function(dialog, data)
		dialog:GetEditBox():SetText(data.name or "")
		dialog:GetEditBox():HighlightText()
		dialog:GetEditBox():SetFocus()
	end,
	OnHide = function(dialog)
		dialog:GetEditBox():SetText("")
	end,
	EditBoxOnEnterPressed = function(editBox)
		if editBox:GetParent():GetButton1():IsEnabled() then
			StaticPopup_OnClick(editBox:GetParent(), 1)
		end
	end,
	EditBoxOnTextChanged = function(editBox)
		local parent = editBox:GetParent()
		parent:GetButton1():SetEnabled(parent:GetEditBox():GetText() ~= "")
	end,
	EditBoxOnEscapePressed = function(editBox)
		editBox:GetParent():Hide()
	end,
}

StaticPopupDialogs["BW_CONFIRM_DELETE_SHARED_SET"] = {
	preferredIndex = 3,
	text = TRANSMOG_CUSTOM_SET_CONFIRM_DELETE,
	button1 = YES,
	button2 = NO,
	OnAccept = function(dialog, savedIndex)
		if addon:DeleteOwnSharedSet(savedIndex) then
			RefreshSharedSetLists()
		end
	end,
	hideOnEscape = 1,
	timeout = 0,
	whileDead = 1,
}

local CustomSetNamePopup

local function GetOrCreateCustomSetNamePopup()
	if CustomSetNamePopup then
		return CustomSetNamePopup
	end

	local f = CreateFrame("Frame", "BW_CustomSetNamePopup", UIParent)
	f:SetSize(320, 150)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:EnableMouse(true)
	f:Hide()
	f.Border = CreateFrame("Frame", nil, f, "DialogBorderTemplate")

	f.Title = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	f.Title:SetPoint("TOP", 0, -20)
	f.Title:SetText(TRANSMOG_CUSTOM_SET_NAME)

	f.EditBox = CreateFrame("EditBox", nil, f)
	f.EditBox:SetSize(260, 32)
	f.EditBox:SetPoint("TOP", 0, -40)
	f.EditBox:SetAutoFocus(false)
	f.EditBox:SetFontObject(ChatFontNormal)
	f.EditBox:SetMaxLetters(31)
	f.EditBox:SetHistoryLines(1)

	local editBoxLeft = f.EditBox:CreateTexture(nil, "BACKGROUND")
	editBoxLeft:SetSize(32, 32)
	editBoxLeft:SetPoint("LEFT", -10, 0)
	editBoxLeft:SetTexture([[Interface\ChatFrame\UI-ChatInputBorder-Left2]])
	local editBoxRight = f.EditBox:CreateTexture(nil, "BACKGROUND")
	editBoxRight:SetSize(32, 32)
	editBoxRight:SetPoint("RIGHT", 10, 0)
	editBoxRight:SetTexture([[Interface\ChatFrame\UI-ChatInputBorder-Right2]])
	local editBoxMiddle = f.EditBox:CreateTexture(nil, "BACKGROUND")
	editBoxMiddle:SetHeight(32)
	editBoxMiddle:SetTexture([[Interface\ChatFrame\UI-ChatInputBorder-Mid2]])
	editBoxMiddle:SetHorizTile(true)
	editBoxMiddle:SetPoint("TOPLEFT", editBoxLeft, "TOPRIGHT")
	editBoxMiddle:SetPoint("TOPRIGHT", editBoxRight, "TOPLEFT")

	local function OnSourceRadioClick(self)
		f.CharacterRadio:SetChecked(self == f.CharacterRadio);
		f.SharedRadio:SetChecked(self == f.SharedRadio);
		f.source = self.source;
	end

	f.CharacterRadio = CreateFrame("CheckButton", nil, f, "UIRadioButtonTemplate")
	f.CharacterRadio.source = "Character"
	f.CharacterRadio.text:SetText("Character")
	f.CharacterRadio:SetPoint("TOP", f.EditBox, "BOTTOM", -60, -14)
	f.CharacterRadio:SetScript("OnClick", OnSourceRadioClick)

	f.SharedRadio = CreateFrame("CheckButton", nil, f, "UIRadioButtonTemplate")
	f.SharedRadio.source = "Shared"
	f.SharedRadio.text:SetText("Shared")
	f.SharedRadio:SetPoint("LEFT", f.CharacterRadio.text, "RIGHT", 24, 0)
	f.SharedRadio:SetScript("OnClick", OnSourceRadioClick)

	f.SaveButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.SaveButton:SetSize(120, 22)
	f.SaveButton:SetPoint("TOPLEFT", 33, -108)
	f.SaveButton:SetText(SAVE)
	f.SaveButton:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
		local name = f.EditBox:GetText();
		if f.source == "Shared" then
			SaveSharedCustomSet(name);
		else
			NameExtraCustomSet(name, nil, f.data);
		end
		f:Hide();
	end)

	f.CancelButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.CancelButton:SetSize(120, 22)
	f.CancelButton:SetPoint("TOPRIGHT", -33, -108)
	f.CancelButton:SetText(CANCEL)
	f.CancelButton:SetScript("OnClick", function()
		f:Hide();
	end)

	f.EditBox:SetScript("OnTextChanged", function(editBox)
		f.SaveButton:SetEnabled(UserEditBoxNonEmpty(editBox));
	end)
	f.EditBox:SetScript("OnEnterPressed", function()
		if f.SaveButton:IsEnabled() then
			f.SaveButton:Click();
		end
	end)
	f.EditBox:SetScript("OnEscapePressed", function(editBox)
		editBox:ClearFocus();
		f:Hide();
	end)

	f:SetScript("OnHide", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_CLOSE);
		f.EditBox:SetText("");
	end)

	tinsert(UISpecialFrames, "BW_CustomSetNamePopup")
	TransmogFrame:HookScript("OnHide", function() f:Hide() end)

	CustomSetNamePopup = f
	return f
end

-- data: { name, itemTransmogInfoList } -- always the new-set flow (Character/Shared choice).
function addon:ShowCustomSetNamePopup(data)
	local f = GetOrCreateCustomSetNamePopup()
	f.data = data

	WardrobeCustomSetManager:SetItemTransmogInfoList(data.itemTransmogInfoList);

	f.EditBox:SetText(data.name or "");
	f.SaveButton:SetEnabled(UserEditBoxNonEmpty(f.EditBox));

	f.CharacterRadio:SetChecked(true);
	f.SharedRadio:SetChecked(false);
	f.source = "Character";

	f:Show();
	f.EditBox:SetFocus();
end

-- data (can be nil):
-- name - Starting text for the edit box.
-- customSetID - Set if editing an existing custom set, nil if new custom set flow.
-- itemTransmogInfoList - Transmog info list to populate any custom set with (overriding existing or adding a new custom set).
StaticPopupDialogs["BW_TRANSMOG_CUSTOM_SET_NAME"] = {
	text = TRANSMOG_CUSTOM_SET_NAME,
	button1 = SAVE,
	button2 = CANCEL,
	OnAccept = function(dialog, data)
		local customSetID = nil;
		if data then
			customSetID = data.customSetID;
		end
		NameExtraCustomSet(dialog:GetEditBox():GetText(), customSetID, data)
	end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	hasEditBox = 1,
	maxLetters = 31,
	OnShow = function(dialog, data)
		dialog:GetButton1():Disable();
		dialog:GetButton2():Enable();
		dialog:GetEditBox():SetFocus();

		if data then
			WardrobeCustomSetManager:SetItemTransmogInfoList(data.itemTransmogInfoList);
			dialog:GetEditBox():SetText(data.name);
		end
	end,
	OnHide = function(dialog, data)
		dialog:GetEditBox():SetText("");
	end,
	EditBoxOnEnterPressed = function(editBox, data)
		if editBox:GetParent():GetButton1():IsEnabled() then
			StaticPopup_OnClick(editBox:GetParent(), 1);
		end

	end,
	EditBoxOnTextChanged = function(editBox, data)
		local dialog = editBox:GetParent();
		local button1 = dialog:GetButton1();

		local enabled = UserEditBoxNonEmpty(editBox);
		if data then
			enabled = editBox:GetText() ~= data.name;
		end
		button1:SetEnabled(enabled);
	end,
	EditBoxOnEscapePressed = StaticPopup_StandardEditBoxOnEscapePressed,
};

-- data:
-- name - Starting text for BW_TRANSMOG_CUSTOM_SET_NAME's edit box if cancelled.
-- customSetID - What custom set to override if accepted.
-- itemTransmogInfoList - Transmog info list to pass back to BW_TRANSMOG_CUSTOM_SET_NAME if cancelled.
StaticPopupDialogs["BW_TRANSMOG_CUSTOM_SET_CONFIRM_OVERWRITE"] = {
	text = TRANSMOG_CUSTOM_SET_CONFIRM_OVERWRITE.."!",
	button1 = YES,
	button2 = NO,
	OnAccept = function(dialog, data)
		OverwriteExtraCustomSet(data.customSetID);
	end,
	OnCancel = function(dialog, data)
		dialog:Hide();
		-- Clear customSetID when going back, as we no longer want to override that existing custom set.
		local nameData = { name = data.name, customSetID = nil, itemTransmogInfoList = data.itemTransmogInfoList };
		StaticPopup_Show("BW_TRANSMOG_CUSTOM_SET_NAME", nil, nil, nameData);
	end,
	hideOnEscape = 1,
	timeout = 0,
	whileDead = 1,
	noCancelOnEscape = 1,
};