Scriptname bes_MCM extends SKI_ConfigBase

string Property MOD_VERSION = "1.11.2" AutoReadOnly

bool Property Enabled Hidden
	bool Function get()
		return bes_Enabled.GetValue() as bool
	EndFunction
	Function set(bool value)
		bes_Enabled.SetValue(value as float)
	EndFunction
EndProperty
GlobalVariable Property bes_Enabled Auto

bool Property DebugOutputEnabled Auto

bool Property PCEnabled Hidden
	bool Function get()
		return bes_PCEnabled.GetValue() as bool
	EndFunction
	Function set(bool value)
		bes_PCEnabled.SetValue(value as float)
	EndFunction
EndProperty
GlobalVariable Property bes_PCEnabled Auto

bool Property NPCEnabled Auto

bool[] Property SlotBreakable Auto

; SlotMaskIgnore==0x00000000: all slots are breakable
; SlotMaskIgnore==0xffffffff: all slots are unbreakable
int Property SlotMaskIgnore Hidden
	int Function get()
		return bes_SlotMaskIgnore.GetValue() as int
	EndFunction
	Function set(int value)
		bes_SlotMaskIgnore.SetValue(value as int)
	EndFunction
EndProperty
GlobalVariable Property bes_SlotMaskIgnore Auto

float Property BreakChanceAttack Auto
float Property BreakChanceBlock Auto
float Property BreakChanceHit Auto
float Property DropChance Auto

float Property PowerAttackFactor Auto
float Property PreventSpellSpamSeconds Auto
bool Property TimedBlockNotificationEnabled Auto
bool Property ReEquipArmorEnabled Auto

bool Property DegradationEnabled Auto
float Property BaseDegradationRate Auto
float Property WeaponBaseWeight Auto
float Property SpellBaseMagnitude Auto

float Property ArmorHeavyBaseWeight Auto
float Property ArmorLightBaseWeight Auto
float Property ArmorClothingBaseWeight Auto
bool Property CapArmorDamageRate Auto

bool Property MagicArmorSacrificeEnabled Auto
bool Property AddDaggerEnabled Auto

bool Property RepairEnabled Auto
bool Property ClothingTemperRecipeEnabled Auto
bool Property NumericalUpgradeEnabled Auto

bool Property TemperNPCEnabled Auto
bool Property TemperContainerEnabled Auto
bool Property TemperObjectEnabled Auto

bool Property CompatQuickLootNPC Auto
bool Property CompatQuickLootContainer Auto

float Property HealthMin Auto
float Property HealthMax Auto
float Property HealthBoostBoss Auto
float Property HealthBoostBossContainer Auto
float Property HealthSpoilDead Auto

bool Property BlacksmithTradesBrokenEquipment Auto

bool Property SalvagerEnabled Auto
float Property SalvageThresholdTime Auto
GlobalVariable Property bes_SalvageCost Auto
GlobalVariable Property bes_ClearanceThreshold Auto

bool Property HUDEnabled Auto
string Property HUDHAnchor Auto
string Property HUDVAnchor Auto
float Property HUDOffsetX Auto
float Property HUDOffsetY Auto
float Property HUDFontSize Auto
float Property HUDAutoHide Auto
float Property HUDBrokenDuration Auto
int[] Property HUDColors Auto

Form[] Property DegradationPriorityList Auto

bes_Manager Property Manager Auto
Quest Property bes_KickTemperObjectQuest Auto
Quest Property bes_KickTemperContainerQuest Auto
bes_WidgetManager Property bes_WidgetManagerQuest Auto
bes_Crafting Property bes_CraftingQuest Auto
bes_CraftingFurniture Property bes_CraftingFurnitureQuest Auto
Quest Property bes_DialogueGeneric Auto
bes_UnbreakableItems Property bes_UnbreakableItemsActorREF Auto
FormList Property bes_UnbreakableItemsList Auto

string Property CurrentProfile Auto
string Property PROFILE_DIR = "../BreakableEquipmentSystem/" AutoReadOnly

string Property GENERAL_SETTINGS = "$BES_General" AutoReadOnly
string Property COMBAT_SETTINGS = "$BES_Combat" AutoReadOnly
string Property SLOT_SETTINGS = "$BES_ArmorSlot" AutoReadOnly
string Property UNBREAKABLE_SETTINGS = "$BES_Unbreakable" AutoReadOnly
string Property DEGRADATION_PRIORITY_SETTINGS = "$BES_DegradationPriority" AutoReadOnly
string Property REPAIR_SETTINGS = "$BES_Repair" AutoReadOnly
string Property LOOT_SETTINGS = "$BES_Loot" AutoReadOnly
string Property SALVAGER_SETTINGS = "$BES_Salvager" AutoReadOnly
string Property HUD_SETTINGS = "$BES_HUD" AutoReadOnly

bool isConfigOpened
bool prevEnabled
bool prevNPCEnabled
bool prevHUDEnabled
bool isCloseMessageShowing
bool executeAddUnbreakable
bool executeRemoveUnbreakable
string[] hAnchorList
string[] vAnchorList

int _countToOpenDevelopperOptions
bool _developperOptionsEnabled

int _crcCurrentProfile

string _currentPage

int[] _optionIds
bool[] _checkedList
Form[] _armorList
Form _selectedArmor
bool _isEquippedOnly

bool _isBusy

Event OnConfigInit()
	Pages = new string[9]
	Pages[0] = GENERAL_SETTINGS
	Pages[1] = COMBAT_SETTINGS
	Pages[2] = SLOT_SETTINGS
	Pages[3] = UNBREAKABLE_SETTINGS
	Pages[4] = DEGRADATION_PRIORITY_SETTINGS
	Pages[5] = REPAIR_SETTINGS
	Pages[6] = LOOT_SETTINGS
	Pages[7] = SALVAGER_SETTINGS
	Pages[8] = HUD_SETTINGS

	hAnchorList = new string[2]
	hAnchorList[0] = "left"
	hAnchorList[1] = "right"

	vAnchorList = new string[3]
	vAnchorList[0] = "top"
	vAnchorList[1] = "center"
	vAnchorList[2] = "bottom"

	int[] tmpColors = GetDefaultColors()

	bool needInitializeWidgets = false
	int i = HUDColors.Length
	while i < 9
		HUDColors = PapyrusUtil.PushInt(HUDColors, tmpColors[i])
		needInitializeWidgets = true
		i += 1
	endWhile
	if needInitializeWidgets
		bes_WidgetManagerQuest.InitializeWidgets()
	endif

	; bes_CraftingQuestを追加したので更新時に自動的に起動されるようにする
	if Enabled && (RepairEnabled || ClothingTemperRecipeEnabled)
		bes_CraftingQuest.Start()
	endif
EndEvent

int[] Function GetDefaultColors()
	int[] tmpColors = new int[9]
	tmpColors[0] = 0xff7f7f
	tmpColors[1] = 0xffbf7f
	tmpColors[2] = 0xffff7f
	tmpColors[3] = 0xbfff7f
	tmpColors[4] = 0x7fff7f
	tmpColors[5] = 0x7fffbf
	tmpColors[6] = 0x7fffff
	tmpColors[7] = 0xff7fff
	tmpColors[8] = 0xbf7fff
	return tmpColors
EndFunction

int Function GetVersion()
	return 7
EndFunction

Event OnVersionUpdate(int a_version)
	if a_version > 1
		OnConfigInit()
	endif
EndEvent

Function InitializeLoadGame()
	; trueのままにならないよう、ロード時にfalseにする
	_isBusy = false
EndFunction

Function GetCurrentSettings()
	prevEnabled = Enabled
	prevNPCEnabled = NPCEnabled
	prevHUDEnabled = HUDEnabled
EndFunction

Event OnConfigOpen()
	if isConfigOpened
		return
	endif
	isConfigOpened = true

	GetCurrentSettings()
	isCloseMessageShowing = false
EndEvent

Event OnConfigClose()
	if _isBusy
		return
	endif
	_isBusy = true
	if DebugOutputEnabled
		Debug.Trace("[BES] ConfigClose process start")
	endif
	RegisterForModEvent("bes_ConfigCloseAsync", "OnConfigCloseAsync")
	ModEvent.Send(ModEvent.Create("bes_ConfigCloseAsync"))
EndEvent

Event OnConfigCloseAsync()
	UnregisterForModEvent("bes_ConfigCloseAsync")
	if !prevEnabled && Enabled
		StartManager()
	elseif prevEnabled && !Enabled
		StopManager()
	endif
	if Enabled && TemperContainerEnabled
		bes_KickTemperContainerQuest.Start()
	endif
	if Enabled && TemperObjectEnabled
		bes_KickTemperObjectQuest.Start()
	endif
	if Enabled && (RepairEnabled || ClothingTemperRecipeEnabled)
		bes_CraftingQuest.Start()
		bes_CraftingFurnitureQuest.Start()
	else
		bes_CraftingQuest.Stop()
		bes_CraftingFurnitureQuest.Cleanup()
		bes_CraftingFurnitureQuest.Stop()
	endif
	if Enabled && SalvagerEnabled
		bes_DialogueGeneric.Start()
	else
		bes_DialogueGeneric.Stop()
	endif
	if Enabled && HUDEnabled && (!prevEnabled || !prevHUDEnabled)
		bes_WidgetManagerQuest.Start()
	elseif prevEnabled && prevHUDEnabled && (!Enabled || !HUDEnabled)
		bes_WidgetManagerQuest.Stop()
	endif
	Manager.AddRemoveMonitorPCAbility()
	UpdateNumericalUpgrade()
	Manager.SetBlacksmithTradesBrokenEquipment(Enabled && BlacksmithTradesBrokenEquipment)
	SlotMaskIgnore = BuildSlotMaskIgnore()
	if (!prevNPCEnabled && NPCEnabled) || (prevNPCEnabled && !NPCEnabled)
		RaiseEvent_NPCEnabledChanged()
	endif
	DegradationPriorityList = sztkUtil.GetDegradationPriorityList()
	bool save = !executeAddUnbreakable && !executeRemoveUnbreakable
	if executeAddUnbreakable
		executeAddUnbreakable = false
		bes_UnbreakableItemsActorREF.OpenAddUnbreakableItemsMenu()
	endif
	if executeRemoveUnbreakable
		executeRemoveUnbreakable = false
		bes_UnbreakableItemsActorREF.OpenRemoveUnbreakableItemsMenu()
	endif
	if CurrentProfile && save
		SaveProfile(MakeJsonPath(CurrentProfile))
	endif
	isConfigOpened = false
	_isBusy = false
	if DebugOutputEnabled
		Debug.Trace("[BES] ConfigClose process finish")
	endif
EndEvent

Function StartManager()
	Manager.Start()
	if DebugOutputEnabled
		Debug.Trace("[BES] Manager Start")
	endif
	Manager.Initialize()
EndFunction

Function StopManager()
	Manager.Stop()
	if DebugOutputEnabled
		Debug.Trace("[BES] Manager Stop")
	endif
EndFunction

Function RaiseEvent_NPCEnabledChanged()
	int handle = ModEvent.Create("bes_NPCEnabledChanged")
	if handle
		ModEvent.Send(handle)
	endif
EndFunction

string[] healthDataPrefix
Function UpdateNumericalUpgrade()
	if Game.GetGameSettingString("sHealthDataPrefixArmo1") != "+1"
		if DebugOutputEnabled
			Debug.Trace("[BES] UpdateNumericalUpgrade Initialize")
		endif
		healthDataPrefix = Utility.CreateStringArray(12)
		int i = 0
		while i < 6
			healthDataPrefix[i * 2 + 0] = Game.GetGameSettingString("sHealthDataPrefixArmo" + (i + 1))
			healthDataPrefix[i * 2 + 1] = Game.GetGameSettingString("sHealthDataPrefixWeap" + (i + 1))
;			Debug.Trace("[BES] sHealthDataPrefixArmo" + (i + 1) + ": " + healthDataPrefix[i * 2 + 0])
;			Debug.Trace("[BES] sHealthDataPrefixWeap" + (i + 1) + ": " + healthDataPrefix[i * 2 + 1])
			i += 1
		endWhile
	endif
	if Enabled && NumericalUpgradeEnabled
		int i = 0
		while i < 6
			Game.SetGameSettingString("sHealthDataPrefixArmo" + (i + 1), "+" + (i + 1))
			Game.SetGameSettingString("sHealthDataPrefixWeap" + (i + 1), "+" + (i + 1))
			i += 1
		endWhile
	else
		int i = 0
		while i < 6
			Game.SetGameSettingString("sHealthDataPrefixArmo" + (i + 1), healthDataPrefix[i * 2 + 0])
			Game.SetGameSettingString("sHealthDataPrefixWeap" + (i + 1), healthDataPrefix[i * 2 + 1])
			i += 1
		endWhile
	endif
EndFunction

int Function BuildSlotMaskIgnore()
	int ret = 0
	int tempSlot = 0x01
	int i = 0
	while i < 32
		if !SlotBreakable[i]
			ret += tempSlot
		endif
		tempSlot *= 2
		i += 1
	endWhile
	return ret
EndFunction

Event OnPageReset(string page)
	if _isBusy
		AddTextOption("$BES_CloseMCM", "", OPTION_FLAG_DISABLED)
		return
	endif
	if !isConfigOpened
		OnConfigOpen()
	endif

	_currentPage = page

	if page != DEGRADATION_PRIORITY_SETTINGS
		_selectedArmor = none
	endif

	if page == ""
		LoadCustomContent("bes/logo.dds", 184, 31)
		return
	else
		UnloadCustomContent()
	endif

	if isCloseMessageShowing
		AddTextOption("$BES_CloseMCM", "", OPTION_FLAG_DISABLED)
		return
	endif

	if page == GENERAL_SETTINGS
		SetupGeneralPage()
		return
	endif

	if !Enabled
		AddTextOption("$ModDisabled", "")
		return
	endif

	if page == COMBAT_SETTINGS
		SetupCombatPage()
	elseif page == SLOT_SETTINGS
		SetupSlotPage()
	elseif page == UNBREAKABLE_SETTINGS
		SetupUnbreakablePage()
	elseif page == DEGRADATION_PRIORITY_SETTINGS
		SetupDegradationPriorityPage()
	elseif page == REPAIR_SETTINGS
		SetupRepairPage()
	elseif page == LOOT_SETTINGS
		SetupLootPage()
	elseif page == SALVAGER_SETTINGS
		SetupSalvagerPage()
	elseif page == HUD_SETTINGS
		SetupHUDPage()
	endif
EndEvent

Function SetupGeneralPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$ModControls")
	AddTextOptionST("ST_VERSION", "$ModVersion", MOD_VERSION)
	AddToggleOptionST("ST_MOD_ENABLE", "$ModEnabled", Enabled)
	AddEmptyOption()
	AddHeaderOption("$Profile")
	int flag = OPTION_FLAG_NONE
	string[] files = JsonUtil.JsonInFolder(PROFILE_DIR)
	if !files || files.Length == 0
		flag = OPTION_FLAG_DISABLED
	endif
	AddMenuOptionST("ST_SELECT_PROFILE", "$SelectProfile", CurrentProfile, flag)
	AddInputOptionST("ST_CREATE_PROFILE", "$CreateNewProfile", "")
	AddEmptyOption()
	AddHeaderOption("$Debug")
	AddToggleOptionST("ST_DEBUG_OUTPUT_ENABLE", "$DebugOutputEnabled", DebugOutputEnabled)
	if _developperOptionsEnabled
		int flagCheat = OPTION_FLAG_NONE
		if !Enabled || !prevEnabled
			flagCheat = OPTION_FLAG_DISABLED
		endif
		AddTextOptionST("ST_EXECUTE_TEST_CODE", "$ExecuteTestCode", "", flagCheat)
		AddTextOptionST("ST_BREAK_WORN_ARMOR", "$BreakWornArmor", "", flagCheat)
		AddTextOptionST("ST_TEMPER_WORN_ARMOR", "$TemperWornArmor", "", flagCheat)
	endif

	SetCursorPosition(1)
	AddHeaderOption("$SystemRequirements")
	AddTextOptionST("ST_REQUIREMENTS_SKSE", "SKSE", StringIfElse(!CheckRequirements("SKSE"), "OK", "Error"), OPTION_FLAG_DISABLED)
	AddTextOptionST("ST_REQUIREMENTS_PAPYRUSUTIL", "PapyrusUtil", StringIfElse(!CheckRequirements("PapyrusUtil"), "OK", "Error"), OPTION_FLAG_DISABLED)
	AddTextOptionST("ST_REQUIREMENTS_SZTKUTIL", "sztkUtil", StringIfElse(!CheckRequirements("sztkUtil"), "OK", "Error"), OPTION_FLAG_DISABLED)
	AddEmptyOption()
	AddHeaderOption("$Troubleshooting")
	AddTextOptionST("ST_RESET_CRAFTING_FURNITURE", "$ResetCraftingFurniture", "")
	AddEmptyOption()
	AddHeaderOption("$UninstallControls")
	AddTextOptionST("ST_CLEAR_DATA", "$ClearData", "")

EndFunction

Function SetupCombatPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$BreakControls")
	AddToggleOptionST("ST_PC_ENABLE", "$PCEquipmentBreakable", PCEnabled)
	AddToggleOptionST("ST_NPC_ENABLE", "$NPCEquipmentBreakable", NPCEnabled)
	AddEmptyOption()
	AddHeaderOption("$BreakChanceControls")
	AddSliderOptionST("ST_BREAK_CHANCE_ATTACK", "$BreakChanceAttack", BreakChanceAttack, "{1}%")
	AddSliderOptionST("ST_BREAK_CHANCE_BLOCK", "$BreakChanceBlock", BreakChanceBlock, "{1}%")
	AddSliderOptionST("ST_BREAK_CHANCE_HIT", "$BreakChanceHit", BreakChanceHit, "{1}%")
	AddSliderOptionST("ST_DROP_CHANCE", "$DropChance", DropChance, "{1}%")
	AddEmptyOption()
	AddHeaderOption("$CombatControls")
	AddSliderOptionST("ST_POWER_ATTACK_FACTOR", "$PowerAttackFactor", PowerAttackFactor, "{1}")
	AddSliderOptionST("ST_PREVENT_SPELL_SPAM_SECONDS", "$PreventSpellSpamSeconds", PreventSpellSpamSeconds, "{1}sec")
	AddToggleOptionST("ST_TIMED_BLOCK_NOTIFICATION", "$TimedBlockNotification", TimedBlockNotificationEnabled)
	AddToggleOptionST("ST_REEQUIP_ARMOR", "$ReEquipArmorInCombat", ReEquipArmorEnabled)

	SetCursorPosition(1)
	AddHeaderOption("$DegradationControls")
	AddToggleOptionST("ST_DEGRADATION", "$DegradationEnabled", DegradationEnabled)
	AddSliderOptionST("ST_DEGRADATION_RATE", "$BaseDegradationRate", BaseDegradationRate, "{2}")
	AddSliderOptionST("ST_WEAPON_BASE_WEIGHT", "$BaseWeaponWeight", WeaponBaseWeight, "{1}")
	AddSliderOptionST("ST_SPELL_BASE_MAGNITUDE", "$BaseSpellMagnitude", SpellBaseMagnitude, "{1}")
	AddSliderOptionST("ST_HEAVY_BASE_WEIGHT", "$BaseHeavyArmorWeight", ArmorHeavyBaseWeight, "{1}")
	AddSliderOptionST("ST_LIGHT_BASE_WEIGHT", "$BaseLightArmorWeight", ArmorLightBaseWeight, "{1}")
	AddSliderOptionST("ST_CLOTHING_BASE_WEIGHT", "$BaseClothingJewelryWeight", ArmorClothingBaseWeight, "{1}")
	AddToggleOptionST("ST_CAP_ARMOR_DAMAGE_RATE", "$CapArmorDamageRate", CapArmorDamageRate)
	AddEmptyOption()
	AddHeaderOption("$MiscControls")
	AddToggleOptionST("ST_MAGIC_ARMOR_SACRIFICE", "$MagicArmorSacrifice", MagicArmorSacrificeEnabled)
	AddToggleOptionST("ST_ADD_DAGGER", "$DistributeDagger", AddDaggerEnabled)
EndFunction

Function SetupSlotPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$CheckedSlotsBecomeBreakable")
	AddToggleOptionST("ST_SLOT30", "$BES_Slot30", SlotBreakable[ 0])
	AddToggleOptionST("ST_SLOT31", "$BES_Slot31", SlotBreakable[ 1])
	AddToggleOptionST("ST_SLOT32", "$BES_Slot32", SlotBreakable[ 2])
	AddToggleOptionST("ST_SLOT33", "$BES_Slot33", SlotBreakable[ 3])
	AddToggleOptionST("ST_SLOT34", "$BES_Slot34", SlotBreakable[ 4])
	AddToggleOptionST("ST_SLOT35", "$BES_Slot35", SlotBreakable[ 5])
	AddToggleOptionST("ST_SLOT36", "$BES_Slot36", SlotBreakable[ 6])
	AddToggleOptionST("ST_SLOT37", "$BES_Slot37", SlotBreakable[ 7])
	AddToggleOptionST("ST_SLOT38", "$BES_Slot38", SlotBreakable[ 8])
	AddToggleOptionST("ST_SLOT39", "$BES_Slot39", SlotBreakable[ 9])
	AddToggleOptionST("ST_SLOT40", "$BES_Slot40", SlotBreakable[10])
	AddToggleOptionST("ST_SLOT41", "$BES_Slot41", SlotBreakable[11])
	AddToggleOptionST("ST_SLOT42", "$BES_Slot42", SlotBreakable[12])
	AddToggleOptionST("ST_SLOT43", "$BES_Slot43", SlotBreakable[13])
	AddToggleOptionST("ST_SLOT44", "$BES_Slot44", SlotBreakable[14])
	AddToggleOptionST("ST_SLOT45", "$BES_Slot45", SlotBreakable[15])
	AddEmptyOption()
	AddTextOptionST("ST_SLOT_CHECK_ALL", "$CheckAll", "")

	SetCursorPosition(1)
	AddEmptyOption()
	AddToggleOptionST("ST_SLOT46", "$BES_Slot46", SlotBreakable[16])
	AddToggleOptionST("ST_SLOT47", "$BES_Slot47", SlotBreakable[17])
	AddToggleOptionST("ST_SLOT48", "$BES_Slot48", SlotBreakable[18])
	AddToggleOptionST("ST_SLOT49", "$BES_Slot49", SlotBreakable[19])
	AddToggleOptionST("ST_SLOT50", "$BES_Slot50", SlotBreakable[20])
	AddToggleOptionST("ST_SLOT51", "$BES_Slot51", SlotBreakable[21])
	AddToggleOptionST("ST_SLOT52", "$BES_Slot52", SlotBreakable[22])
	AddToggleOptionST("ST_SLOT53", "$BES_Slot53", SlotBreakable[23])
	AddToggleOptionST("ST_SLOT54", "$BES_Slot54", SlotBreakable[24])
	AddToggleOptionST("ST_SLOT55", "$BES_Slot55", SlotBreakable[25])
	AddToggleOptionST("ST_SLOT56", "$BES_Slot56", SlotBreakable[26])
	AddToggleOptionST("ST_SLOT57", "$BES_Slot57", SlotBreakable[27])
	AddToggleOptionST("ST_SLOT58", "$BES_Slot58", SlotBreakable[28])
	AddToggleOptionST("ST_SLOT59", "$BES_Slot59", SlotBreakable[29])
	AddToggleOptionST("ST_SLOT60", "$BES_Slot60", SlotBreakable[30])
	AddToggleOptionST("ST_SLOT61", "$BES_Slot61", SlotBreakable[31])
	AddEmptyOption()
	AddTextOptionST("ST_SLOT_UNCHECK_ALL", "$UncheckAll", "")
	
EndFunction

Function SetupUnbreakablePage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$UnbreakableSettings")
	AddTextOptionST("ST_ADD_UNBREAKABLE", "$BES_Add", "")
	AddTextOptionST("ST_REMOVE_UNBREAKABLE", "$BES_Remove", "")
EndFunction

Function SetupDegradationPriorityPage()
	if _selectedArmor
		SelectOuterArmor()
	else
		SelectInnerArmor()
	endif
EndFunction

Form[] Function GetArmors()
	FormList bes_ExcludedKeywordList = Game.GetFormFromFile(0x0007FA19, "BreakableEquipmentSystem.esp") as FormList
	Form[] items
	if _isEquippedOnly
		items = sztkUtil.GetActorWornForms(Game.GetPlayer(), 0, false, bes_ExcludedKeywordList)
	else
		items = sztkUtil.GetContainerArmorForms(Game.GetPlayer())
		items = sztkUtil.FilterFormsByNotHaveKeyword(items, bes_ExcludedKeywordList)
		items = sztkUtil.FilterFormsByIsPlayable(items, true)
	endif
	return sztkUtil.SortFormsByName(items)
EndFunction

Function SelectInnerArmor()
	SetCursorFillMode(LEFT_TO_RIGHT)

	int offset = 6
	Form[] items = GetArmors()
	int n = items.Length
	if n > 128 - offset
		n = 128 - offset
		items = PapyrusUtil.ResizeFormArray(items, n)
	endif
	_armorList = items
	_optionIds = Utility.CreateIntArray(n + 2)

	AddTextOption("$SelectArmorToBeDegradedLater", "", OPTION_FLAG_DISABLED)
	_optionIds[n] = AddTextOption("$ClearAllDegradationPrioritySettings", "")
	SetCursorPosition(3)
	_optionIds[n + 1] = AddToggleOption("$ShowEquippedArmorOnly", _isEquippedOnly)
	SetCursorPosition(offset)

	if n == 0
		AddTextOption("$NoValidArmorFound", "", OPTION_FLAG_DISABLED)
		return
	endif

	string[] names = sztkUtil.GetFormNames(items)
	int i = 0
	while i < n
		_optionIds[i] = AddTextOption(names[i], "")
		i += 1
	endWhile
EndFunction

Function SelectOuterArmor()
	SetCursorFillMode(LEFT_TO_RIGHT)

	int offset = 6
	Form[] items = GetArmors()
	int n = items.Length
	if n > 128 - offset
		n = 128 - offset
		items = PapyrusUtil.ResizeFormArray(items, n)
	endif
	_armorList = items
	_optionIds = Utility.CreateIntArray(n + 2)
	_checkedList = Utility.CreateBoolArray(n)

	AddTextOption("$CheckArmorsToBeDegradedEarlier", "", OPTION_FLAG_DISABLED)
	AddTextOption(_selectedArmor.GetName(), "", OPTION_FLAG_DISABLED)
	_optionIds[n] = AddTextOption("$Done", "")
	_optionIds[n + 1] = AddToggleOption("$ShowEquippedArmorOnly", _isEquippedOnly)
	SetCursorPosition(offset)

	Form[] outerForms = sztkUtil.GetDegradationPriority(_selectedArmor)
	string[] names = sztkUtil.GetFormNames(items)
	int i = 0
	while i < n
		int flag = OPTION_FLAG_NONE
		if items[i] == _selectedArmor
			flag = OPTION_FLAG_DISABLED
		endif
		bool checked = outerForms.Find(items[i]) >= 0
		_optionIds[i] = AddToggleOption(names[i], checked, flag)
		_checkedList[i] = checked
		i += 1
	endWhile
EndFunction

Function SetupRepairPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$RepairSettings")
	AddToggleOptionST("ST_REPAIR_ENABLED", "$RepairEnabled", RepairEnabled)
	AddToggleOptionST("ST_CLOTHING_RECIPE", "$AddClothingTemperRecipe", ClothingTemperRecipeEnabled)
	AddEmptyOption()
	AddHeaderOption("$QualityNaming")
	AddToggleOptionST("ST_NUMERICAL_UPGRADE", "$NumericalQualityEnabled", NumericalUpgradeEnabled)
EndFunction

Function SetupLootPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$LootSettings")
	AddToggleOptionST("ST_TEMPER_NPC", "$TemperNPC", TemperNPCEnabled)
	AddToggleOptionST("ST_TEMPER_CONTAINER", "$TemperContainer", TemperContainerEnabled)
	AddToggleOptionST("ST_TEMPER_OBJECT", "$TemperObject", TemperObjectEnabled)
	AddEmptyOption()
	AddHeaderOption("$TemperingLevelSettings")
	AddSliderOptionST("ST_TEMPER_MIN", "$Min", HealthMin, "{2}")
	AddSliderOptionST("ST_TEMPER_MAX", "$Max", HealthMax, "{2}")
	AddSliderOptionST("ST_TEMPER_BOOST_BOSS", "$BossBoost", HealthBoostBoss, "{2}")
	AddSliderOptionST("ST_TEMPER_BOOST_BOSS_CONTAINER", "$BossContainerBoost", HealthBoostBossContainer, "{2}")
	AddSliderOptionST("ST_TEMPER_SPOIL_DEAD", "$DeadSpoil", HealthSpoilDead, "{2}")

	SetCursorPosition(1)
	AddHeaderOption("$BES_Compatibility")
	AddToggleOptionST("ST_COMPAT_QUICK_LOOT_NPC", "$QuickLootNPC", CompatQuickLootNPC)
	AddToggleOptionST("ST_COMPAT_QUICK_LOOT_CONTAINER", "$QuickLootContainer", CompatQuickLootContainer)
	;AddEmptyOption()
	;AddToggleOptionST("ST_TRADE_BROKEN", "Blacksmith Trades Broken Equipment", BlacksmithTradesBrokenEquipment)
EndFunction

Function SetupSalvagerPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$SalvagerSettings")
	AddToggleOptionST("ST_SALVAGER_ENABLED", "$SalvagerEnabled", SalvagerEnabled)
	AddSliderOptionST("ST_SALVAGE_THRESHOLD_TIME", "$RequiredTimeForSalvaging", SalvageThresholdTime, "$BES_SALVAGE_THRESHOLD_TIME_ACCEPT")
	AddSliderOptionST("ST_SALVAGE_COST", "$PrimeSalvagingCost", bes_SalvageCost.GetValue(), "$BES_SALVAGE_COST_ACCEPT")
	AddSliderOptionST("ST_SALVAGE_CLEARANCE_THRESHOLD", "$SalvagerChestCapacity", bes_ClearanceThreshold.GetValue(), "{0}")
EndFunction

Function SetupHUDPage()
	SetCursorFillMode(TOP_TO_BOTTOM)

	AddHeaderOption("$HUDSettings")
	AddToggleOptionST("ST_HUD_ENABLED", "$HUDEnabled", HUDEnabled)
	AddMenuOptionST("ST_HUD_HANCHOR", "$HAnchor", HUDHAnchor)
	AddMenuOptionST("ST_HUD_VANCHOR", "$VAnchor", HUDVAnchor)
	AddSliderOptionST("ST_HUD_OFFSETX", "$OffsetX", HUDOffsetX, "{0}")
	AddSliderOptionST("ST_HUD_OFFSETY", "$OffsetY", HUDOffsetY, "{0}")
	AddSliderOptionST("ST_HUD_FONTSIZE", "$FontSize", HUDFontSize, "{0}")
	AddSliderOptionST("ST_HUD_AUTOHIDE", "$AutoHide", HUDAutoHide, "{0}secs")
	AddSliderOptionST("ST_HUD_BROKEN_DURATION", "$BrokenDuration", HUDBrokenDuration, "{0}secs")

	SetCursorPosition(1)
	AddEmptyOption()
	AddColorOptionST("ST_HUD_COLOR0", "$BES_Color0", HUDColors[0])
	AddColorOptionST("ST_HUD_COLOR1", "$BES_Color1", HUDColors[1])
	AddColorOptionST("ST_HUD_COLOR2", "$BES_Color2", HUDColors[2])
	AddColorOptionST("ST_HUD_COLOR3", "$BES_Color3", HUDColors[3])
	AddColorOptionST("ST_HUD_COLOR4", "$BES_Color4", HUDColors[4])
	AddColorOptionST("ST_HUD_COLOR5", "$BES_Color5", HUDColors[5])
	AddColorOptionST("ST_HUD_COLOR6", "$BES_Color6", HUDColors[6])
	AddColorOptionST("ST_HUD_COLOR7", "$BES_Color7", HUDColors[7])
	AddColorOptionST("ST_HUD_COLOR8", "$BES_Color8", HUDColors[8])
EndFunction

;===========================================================================================================
; Check Requirements
;===========================================================================================================
string Function CheckRequirements(string targetName)
	if targetName == "SKSE"
		if SKSE.GetScriptVersionRelease() < 65
			return "$BES_OLD_SKSE"
		endif
	elseif targetName == "PapyrusUtil"
		if SKSE.GetPluginVersion("papyrusutil plugin") < 0 && SKSE.GetPluginVersion("PapyrusUtil") < 0
			return "$BES_NOT_LOAD_PAPYRUSUTIL"
		endif
		int version = PapyrusUtil.GetVersion()
		if PapyrusUtil.GetScriptVersion() != version
			return "$BES_VERSION_MISMATCH_PAPYRUSUTIL"
		elseif version < 39
			return "$BES_OLD_PAPYRUSUTIL"
		endif
	elseif targetName == "sztkUtil"
		if SKSE.GetPluginVersion("sztkUtil") < 0
			return "$BES_NOT_LOAD_SZTKUTIL"
		endif
		int version = sztkUtil.GetVersion()
		if sztkUtil.GetScriptVersion() != version
			return "$BES_VERSION_MISMATCH_SZTKUTIL"
		elseif version < 20211118
			return "$BES_OLD_SZTKUTIL"
		endif
	endif
	return ""
EndFunction

bool Function IsSatisfiedAllRequirements(bool mcm = false)
	string errSKSE = CheckRequirements("SKSE")
	if errSKSE
		if mcm
			ShowMessage(errSKSE, false)
		else
			Debug.Notification(errSKSE)
		endif
	endif

	string errPapyrusUtil = CheckRequirements("PapyrusUtil")
	if errPapyrusUtil
		if mcm
			ShowMessage(errPapyrusUtil, false)
		else
			Debug.Notification(errPapyrusUtil)
		endif
	endif

	string errSztkUtil = CheckRequirements("sztkUtil")
	if errSztkUtil
		if mcm
			ShowMessage(errSztkUtil, false)
		else
			Debug.Notification(errSztkUtil)
		endif
	endif

	return !(errSKSE || errPapyrusUtil || errSztkUtil)
EndFunction

string Function StringIfElse(bool b, string trueString, string falseString)
	if b
		return "<font color='#00FF00'>" + trueString + "</font>"
	else
		return "<font color='#FF0000'>" + falseString + "</font>"
	endif
EndFunction

state ST_REQUIREMENTS_SKSE
	event OnHighlightST()
		SetInfoText(CheckRequirements("SKSE"))
	endEvent
endState

state ST_REQUIREMENTS_PAPYRUSUTIL
	event OnHighlightST()
		SetInfoText(CheckRequirements("PapyrusUtil"))
	endEvent
endState

state ST_REQUIREMENTS_SZTKUTIL
	event OnHighlightST()
		SetInfoText(CheckRequirements("sztkUtil"))
	endEvent
endState

;===========================================================================================================
; option idを使う場合の処理
;===========================================================================================================
event OnOptionSelect(int option)
	if _currentPage == DEGRADATION_PRIORITY_SETTINGS
		if _selectedArmor
			ProcessOptionSelectOuter(option)
		else
			ProcessOptionSelectInner(option)
		endif
	endif
endEvent

;===========================================================================================================
; Degradation Priority
;===========================================================================================================
Function ProcessOptionSelectInner(int option)
	int i = _optionIds.Find(option)
	if i == -1
		return
	endif

	int n = _armorList.Length
	if i == n
		if ShowMessage("$BES_CLEAR_DEGRADATION_PRIORITY_CONFIRM", true)
			sztkUtil.ClearDegradationPriority()
			ShowMessage("$BES_CLEAR_DEGRADATION_PRIORITY_DONE")
		endif
		return
	elseif i == n + 1
		_isEquippedOnly = !_isEquippedOnly
		ForcePageReset()
		return
	endif

	_selectedArmor = _armorList[i]
	ForcePageReset()
EndFunction

Function ProcessOptionSelectOuter(int option)
	int i = _optionIds.Find(option)
	if i == -1
		return
	endif

	int n = _armorList.Length
	if i == n
		_selectedArmor = none
		ForcePageReset()
		return
	elseif i == n + 1
		_isEquippedOnly = !_isEquippedOnly
		ForcePageReset()
		return
	endif

	_checkedList[i] = !_checkedList[i]
	if _checkedList[i]
		sztkUtil.AddDegradationPriority(_selectedArmor, _armorList[i])
	else
		sztkUtil.RemoveDegradationPriority(_selectedArmor, _armorList[i])
	endif
	SetToggleOptionValue(option, _checkedList[i])
EndFunction

;===========================================================================================================
; Text Options
;===========================================================================================================
state ST_VERSION
	event OnSelectST()
		_countToOpenDevelopperOptions += 1
		if _countToOpenDevelopperOptions >= 7
			_countToOpenDevelopperOptions = 0
			_developperOptionsEnabled = !_developperOptionsEnabled
			ForcePageReset()
		endif
	endEvent
endState

state ST_EXECUTE_TEST_CODE
	event OnSelectST()
		Form[] items = sztkUtil.GetDegradationPriorityList()
		int n = items.Length
		int i = 0
		while i < n
			Debug.Trace("[BES] i=" + i + ", " + items[i].GetName())
			i += 1
		endWhile
	endEvent
endState

state ST_BREAK_WORN_ARMOR
	event OnHighlightST()
		SetInfoText("$BES_ST_BREAK_WORN_ARMOR")
	endEvent

	event OnSelectST()
		if !ShowMessage("$BES_ST_BREAK_WORN_ARMOR_CONFIRM", true)
			return
		endif

		Actor player = Game.GetPlayer()
		; 処理対象外に設定されたキーワードを持つアイテムは除外
		FormList bes_ExcludedKeywordList = Game.GetFormFromFile(0x0007FA19, "BreakableEquipmentSystem.esp") as FormList
		Form[] wornForms = sztkUtil.GetActorWornForms(player, 0, false, bes_ExcludedKeywordList)
		int n = wornForms.Length
		int i = 0
		while i < n
			Armor a = wornForms[i] as Armor
			bes_API.DegradeItem(player, 0, a.GetSlotMask(), a, 100.0, false)
			Utility.WaitMenuMode(1.0)
			i += 1
		endWhile
	endEvent
endState

state ST_TEMPER_WORN_ARMOR
	event OnHighlightST()
		SetInfoText("$BES_ST_TEMPER_WORN_ARMOR")
	endEvent

	event OnSelectST()
		Actor player = Game.GetPlayer()
		; 処理対象外に設定されたキーワードを持つアイテムは除外
		FormList bes_ExcludedKeywordList = Game.GetFormFromFile(0x0007FA19, "BreakableEquipmentSystem.esp") as FormList
		sztkUtil.TemperWornEquipment(player, healthMin, healthMax, bes_ExcludedKeywordList)
	endEvent
endState

state ST_RESET_CRAFTING_FURNITURE
	event OnHighlightST()
		SetInfoText("$BES_ST_RESET_CRAFTING_FURNITURE")
	endEvent

	event OnSelectST()
		if SKSE.GetPluginVersion("ConsoleUtilSSE") < 0 || ConsoleUtil.GetVersion() < 4
			ShowMessage("$BES_NotInstalledConsoleUtilSSE")
			return
		endif
		ConsoleUtil.ExecuteCommand("stopquest bes_CraftingFurnitureQuest")
		ConsoleUtil.ExecuteCommand("stopquest bes_CraftingQuest")
		if Enabled && (RepairEnabled || ClothingTemperRecipeEnabled)
			ConsoleUtil.ExecuteCommand("startquest bes_CraftingQuest")
			ConsoleUtil.ExecuteCommand("startquest bes_CraftingFurnitureQuest")
		endif
		ShowMessage("$Done")
	endEvent
endState

state ST_CLEAR_DATA
	event OnHighlightST()
		SetInfoText("$BES_ST_CLEAR_DATA")
	endEvent

	event OnSelectST()
		if Enabled || prevEnabled
			ShowMessage("$BES_ST_CLEAR_DATA_WARNING", false)
			return
		endif
		bool isOK = ShowMessage("$BES_ST_CLEAR_DATA_CONFIRM", true)
		if isOK
			;ShowMessage("Clear Data process starts. It may take long time.", false)
			;Manager.ClearData()
			int count = StorageUtil.ClearAllPrefix("bes_")
			if DebugOutputEnabled
				Debug.Trace("[BES] ClearData count=" + count)
			endif
			ShowMessage("$BES_ST_CLEAR_DATA_DONE", false)
		endif
	endEvent
endState

state ST_ADD_UNBREAKABLE
	event OnHighlightST()
		SetInfoText("$BES_ST_ADD_UNBREAKABLE")
	endEvent

	event OnSelectST()
		executeAddUnbreakable = true
		isCloseMessageShowing = true
		ForcePageReset()
	endEvent
endState

state ST_REMOVE_UNBREAKABLE
	event OnHighlightST()
		SetInfoText("$BES_ST_REMOVE_UNBREAKABLE")
	endEvent

	event OnSelectST()
		executeRemoveUnbreakable = true
		isCloseMessageShowing = true
		ForcePageReset()
	endEvent
endState

state ST_SLOT_CHECK_ALL
	event OnSelectST()
		int i = 30
		while i <= 61
			SlotBreakable[i - 30] = true
			SetToggleOptionValueST(true, i != 61, "ST_SLOT" + i)
			i += 1
		endWhile
	endEvent
endState

state ST_SLOT_UNCHECK_ALL
	event OnSelectST()
		int i = 30
		while i <= 61
			SlotBreakable[i - 30] = false
			SetToggleOptionValueST(false, i != 61, "ST_SLOT" + i)
			i += 1
		endWhile
	endEvent
endState

;===========================================================================================================
; Toggle Options
;===========================================================================================================
state ST_MOD_ENABLE
	event OnSelectST()
		if !Enabled
			if !IsSatisfiedAllRequirements(true)
				if !ShowMessage("$BES_REQUIREMENTS_ERROR", true)
					return
				endif
			endif
		endif
		Enabled = !Enabled
		SetToggleOptionValueST(Enabled)
	endEvent
endState

state ST_DEBUG_OUTPUT_ENABLE
	event OnHighlightST()
		SetInfoText("$BES_DEBUG_OUTPUT_ENABLE")
	endEvent

	event OnSelectST()
		DebugOutputEnabled = !DebugOutputEnabled
		SetToggleOptionValueST(DebugOutputEnabled)
	endEvent
endState

state ST_PC_ENABLE
	event OnHighlightST()
		SetInfoText("$BES_PC_ENABLE")
	endEvent

	event OnSelectST()
		PCEnabled = !PCEnabled
		SetToggleOptionValueST(PCEnabled)
	endEvent
endState

state ST_NPC_ENABLE
	event OnHighlightST()
		SetInfoText("$BES_NPC_ENABLE")
	endEvent

	event OnSelectST()
		NPCEnabled = !NPCEnabled
		SetToggleOptionValueST(NPCEnabled)
	endEvent
endState

state ST_TIMED_BLOCK_NOTIFICATION
	event OnHighlightST()
		SetInfoText("$BES_TIMED_BLOCK_NOTIFICATION")
	endEvent

	event OnSelectST()
		TimedBlockNotificationEnabled = !TimedBlockNotificationEnabled
		SetToggleOptionValueST(TimedBlockNotificationEnabled)
	endEvent
endState

state ST_REEQUIP_ARMOR
	event OnHighlightST()
		SetInfoText("$BES_REEQUIP_ARMOR")
	endEvent

	event OnSelectST()
		ReEquipArmorEnabled = !ReEquipArmorEnabled
		SetToggleOptionValueST(ReEquipArmorEnabled)
	endEvent
endState

state ST_DEGRADATION
	event OnHighlightST()
		SetInfoText("$BES_DEGRADATION")
	endEvent

	event OnSelectST()
		DegradationEnabled = !DegradationEnabled
		SetToggleOptionValueST(DegradationEnabled)
	endEvent
endState

state ST_CAP_ARMOR_DAMAGE_RATE
	event OnHighlightST()
		SetInfoText("$BES_CAP_ARMOR_DAMAGE_RATE")
	endEvent

	event OnSelectST()
		CapArmorDamageRate = !CapArmorDamageRate
		SetToggleOptionValueST(CapArmorDamageRate)
	endEvent
endState

state ST_MAGIC_ARMOR_SACRIFICE
	event OnHighlightST()
		SetInfoText("$BES_MAGIC_ARMOR_SACRIFICE")
	endEvent

	event OnSelectST()
		MagicArmorSacrificeEnabled = !MagicArmorSacrificeEnabled
		SetToggleOptionValueST(MagicArmorSacrificeEnabled)
	endEvent
endState

state ST_ADD_DAGGER
	event OnHighlightST()
		SetInfoText("$BES_ADD_DAGGER")
	endEvent

	event OnSelectST()
		AddDaggerEnabled = !AddDaggerEnabled
		SetToggleOptionValueST(AddDaggerEnabled)
	endEvent
endState

state ST_TEMPER_NPC
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_NPC")
	endEvent

	event OnSelectST()
		TemperNPCEnabled = !TemperNPCEnabled
		SetToggleOptionValueST(TemperNPCEnabled)
	endEvent
endState

state ST_TEMPER_CONTAINER
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_CONTAINER")
	endEvent

	event OnSelectST()
		TemperContainerEnabled = !TemperContainerEnabled
		SetToggleOptionValueST(TemperContainerEnabled)
	endEvent
endState

state ST_TEMPER_OBJECT
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_OBJECT")
	endEvent

	event OnSelectST()
		TemperObjectEnabled = !TemperObjectEnabled
		SetToggleOptionValueST(TemperObjectEnabled)
	endEvent
endState

state ST_COMPAT_QUICK_LOOT_NPC
	event OnHighlightST()
		SetInfoText("$BES_COMPAT_QUICK_LOOT_NPC")
	endEvent

	event OnSelectST()
		CompatQuickLootNPC = !CompatQuickLootNPC
		SetToggleOptionValueST(CompatQuickLootNPC)
	endEvent
endState

state ST_COMPAT_QUICK_LOOT_CONTAINER
	event OnHighlightST()
		SetInfoText("$BES_COMPAT_QUICK_LOOT_CONTAINER")
	endEvent

	event OnSelectST()
		CompatQuickLootContainer = !CompatQuickLootContainer
		SetToggleOptionValueST(CompatQuickLootContainer)
	endEvent
endState

state ST_NUMERICAL_UPGRADE
	event OnHighlightST()
		SetInfoText("$BES_NUMERICAL_UPGRADE")
	endEvent

	event OnSelectST()
		NumericalUpgradeEnabled = !NumericalUpgradeEnabled
		SetToggleOptionValueST(NumericalUpgradeEnabled)
	endEvent
endState

state ST_REPAIR_ENABLED
	event OnHighlightST()
		SetInfoText("$BES_REPAIR_ENABLED")
	endEvent

	event OnSelectST()
		RepairEnabled = !RepairEnabled
		SetToggleOptionValueST(RepairEnabled)
	endEvent
endState

state ST_CLOTHING_RECIPE
	event OnHighlightST()
		SetInfoText("$BES_CLOTHING_RECIPE")
	endEvent

	event OnSelectST()
		ClothingTemperRecipeEnabled = !ClothingTemperRecipeEnabled
		SetToggleOptionValueST(ClothingTemperRecipeEnabled)
	endEvent
endState

state ST_TRADE_BROKEN
	event OnHighlightST()
		SetInfoText("$BES_TRADE_BROKEN")
	endEvent

	event OnSelectST()
		BlacksmithTradesBrokenEquipment = !BlacksmithTradesBrokenEquipment
		SetToggleOptionValueST(BlacksmithTradesBrokenEquipment)
	endEvent
endState

state ST_SALVAGER_ENABLED
	event OnHighlightST()
		SetInfoText("$BES_SALVAGER_ENABLED")
	endEvent

	event OnSelectST()
		SalvagerEnabled = !SalvagerEnabled
		SetToggleOptionValueST(SalvagerEnabled)
	endEvent
endState

state ST_HUD_ENABLED
	event OnHighlightST()
		SetInfoText("$BES_HUD_ENABLED")
	endEvent

	event OnSelectST()
		HUDEnabled = !HUDEnabled
		SetToggleOptionValueST(HUDEnabled)
	endEvent
endState

;===========================================================================================================
; Toggle Options (Armor Slot)
;===========================================================================================================
state ST_SLOT30
	event OnSelectST()
		SlotBreakable[0] = !SlotBreakable[0]
		SetToggleOptionValueST(SlotBreakable[0])
	endEvent
endState

state ST_SLOT31
	event OnSelectST()
		SlotBreakable[1] = !SlotBreakable[1]
		SetToggleOptionValueST(SlotBreakable[1])
	endEvent
endState

state ST_SLOT32
	event OnSelectST()
		SlotBreakable[2] = !SlotBreakable[2]
		SetToggleOptionValueST(SlotBreakable[2])
	endEvent
endState

state ST_SLOT33
	event OnSelectST()
		SlotBreakable[3] = !SlotBreakable[3]
		SetToggleOptionValueST(SlotBreakable[3])
	endEvent
endState

state ST_SLOT34
	event OnSelectST()
		SlotBreakable[4] = !SlotBreakable[4]
		SetToggleOptionValueST(SlotBreakable[4])
	endEvent
endState

state ST_SLOT35
	event OnSelectST()
		SlotBreakable[5] = !SlotBreakable[5]
		SetToggleOptionValueST(SlotBreakable[5])
	endEvent
endState

state ST_SLOT36
	event OnSelectST()
		SlotBreakable[6] = !SlotBreakable[6]
		SetToggleOptionValueST(SlotBreakable[6])
	endEvent
endState

state ST_SLOT37
	event OnSelectST()
		SlotBreakable[7] = !SlotBreakable[7]
		SetToggleOptionValueST(SlotBreakable[7])
	endEvent
endState

state ST_SLOT38
	event OnSelectST()
		SlotBreakable[8] = !SlotBreakable[8]
		SetToggleOptionValueST(SlotBreakable[8])
	endEvent
endState

state ST_SLOT39
	event OnSelectST()
		SlotBreakable[9] = !SlotBreakable[9]
		SetToggleOptionValueST(SlotBreakable[9])
	endEvent
endState

state ST_SLOT40
	event OnSelectST()
		SlotBreakable[10] = !SlotBreakable[10]
		SetToggleOptionValueST(SlotBreakable[10])
	endEvent
endState

state ST_SLOT41
	event OnSelectST()
		SlotBreakable[11] = !SlotBreakable[11]
		SetToggleOptionValueST(SlotBreakable[11])
	endEvent
endState

state ST_SLOT42
	event OnSelectST()
		SlotBreakable[12] = !SlotBreakable[12]
		SetToggleOptionValueST(SlotBreakable[12])
	endEvent
endState

state ST_SLOT43
	event OnSelectST()
		SlotBreakable[13] = !SlotBreakable[13]
		SetToggleOptionValueST(SlotBreakable[13])
	endEvent
endState

state ST_SLOT44
	event OnSelectST()
		SlotBreakable[14] = !SlotBreakable[14]
		SetToggleOptionValueST(SlotBreakable[14])
	endEvent
endState

state ST_SLOT45
	event OnSelectST()
		SlotBreakable[15] = !SlotBreakable[15]
		SetToggleOptionValueST(SlotBreakable[15])
	endEvent
endState

state ST_SLOT46
	event OnSelectST()
		SlotBreakable[16] = !SlotBreakable[16]
		SetToggleOptionValueST(SlotBreakable[16])
	endEvent
endState

state ST_SLOT47
	event OnSelectST()
		SlotBreakable[17] = !SlotBreakable[17]
		SetToggleOptionValueST(SlotBreakable[17])
	endEvent
endState

state ST_SLOT48
	event OnSelectST()
		SlotBreakable[18] = !SlotBreakable[18]
		SetToggleOptionValueST(SlotBreakable[18])
	endEvent
endState

state ST_SLOT49
	event OnSelectST()
		SlotBreakable[19] = !SlotBreakable[19]
		SetToggleOptionValueST(SlotBreakable[19])
	endEvent
endState

state ST_SLOT50
	event OnSelectST()
		SlotBreakable[20] = !SlotBreakable[20]
		SetToggleOptionValueST(SlotBreakable[20])
	endEvent
endState

state ST_SLOT51
	event OnSelectST()
		SlotBreakable[21] = !SlotBreakable[21]
		SetToggleOptionValueST(SlotBreakable[21])
	endEvent
endState

state ST_SLOT52
	event OnSelectST()
		SlotBreakable[22] = !SlotBreakable[22]
		SetToggleOptionValueST(SlotBreakable[22])
	endEvent
endState

state ST_SLOT53
	event OnSelectST()
		SlotBreakable[23] = !SlotBreakable[23]
		SetToggleOptionValueST(SlotBreakable[23])
	endEvent
endState

state ST_SLOT54
	event OnSelectST()
		SlotBreakable[24] = !SlotBreakable[24]
		SetToggleOptionValueST(SlotBreakable[24])
	endEvent
endState

state ST_SLOT55
	event OnSelectST()
		SlotBreakable[25] = !SlotBreakable[25]
		SetToggleOptionValueST(SlotBreakable[25])
	endEvent
endState

state ST_SLOT56
	event OnSelectST()
		SlotBreakable[26] = !SlotBreakable[26]
		SetToggleOptionValueST(SlotBreakable[26])
	endEvent
endState

state ST_SLOT57
	event OnSelectST()
		SlotBreakable[27] = !SlotBreakable[27]
		SetToggleOptionValueST(SlotBreakable[27])
	endEvent
endState

state ST_SLOT58
	event OnSelectST()
		SlotBreakable[28] = !SlotBreakable[28]
		SetToggleOptionValueST(SlotBreakable[28])
	endEvent
endState

state ST_SLOT59
	event OnSelectST()
		SlotBreakable[29] = !SlotBreakable[29]
		SetToggleOptionValueST(SlotBreakable[29])
	endEvent
endState

state ST_SLOT60
	event OnSelectST()
		SlotBreakable[30] = !SlotBreakable[30]
		SetToggleOptionValueST(SlotBreakable[30])
	endEvent
endState

state ST_SLOT61
	event OnSelectST()
		SlotBreakable[31] = !SlotBreakable[31]
		SetToggleOptionValueST(SlotBreakable[31])
	endEvent
endState

;===========================================================================================================
; Slider Options
;===========================================================================================================
state ST_BREAK_CHANCE_ATTACK
	event OnHighlightST()
		SetInfoText("$BES_BREAK_CHANCE_ATTACK")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(BreakChanceAttack)
		SetSliderDialogDefaultValue(1.5)
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		BreakChanceAttack = value
		SetSliderOptionValueST(BreakChanceAttack, "{1}%")
	endEvent
endState

state ST_BREAK_CHANCE_BLOCK
	event OnHighlightST()
		SetInfoText("$BES_BREAK_CHANCE_BLOCK")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(BreakChanceBlock)
		SetSliderDialogDefaultValue(3.0)
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		BreakChanceBlock = value
		SetSliderOptionValueST(BreakChanceBlock, "{1}%")
	endEvent
endState

state ST_BREAK_CHANCE_HIT
	event OnHighlightST()
		SetInfoText("$BES_BREAK_CHANCE_HIT")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(BreakChanceHit)
		SetSliderDialogDefaultValue(10.0)
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		BreakChanceHit = value
		SetSliderOptionValueST(BreakChanceHit, "{1}%")
	endEvent
endState

state ST_DROP_CHANCE
	event OnHighlightST()
		SetInfoText("$BES_DROP_CHANCE")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(DropChance)
		SetSliderDialogDefaultValue(100.0)
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(0.1)
	endEvent
	
	event OnSliderAcceptST(float value)
		DropChance = value
		SetSliderOptionValueST(DropChance, "{1}%")
	endEvent
endState

state ST_POWER_ATTACK_FACTOR
	event OnHighlightST()
		SetInfoText("$BES_POWER_ATTACK_FACTOR")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(PowerAttackFactor)
		SetSliderDialogDefaultValue(3.0)
		SetSliderDialogRange(1.0, 10.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		PowerAttackFactor = value
		SetSliderOptionValueST(PowerAttackFactor, "{1}")
	endEvent
endState

state ST_PREVENT_SPELL_SPAM_SECONDS
	event OnHighlightST()
		SetInfoText("$BES_PREVENT_SPELL_SPAM_SECONDS")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(PreventSpellSpamSeconds)
		SetSliderDialogDefaultValue(1.0)
		SetSliderDialogRange(0.0, 2.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		PreventSpellSpamSeconds = value
		SetSliderOptionValueST(PreventSpellSpamSeconds, "{1}sec")
	endEvent
endState

state ST_DEGRADATION_RATE
	event OnHighlightST()
		SetInfoText("$BES_DEGRADATION_RATE")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(BaseDegradationRate)
		SetSliderDialogDefaultValue(0.10)
		SetSliderDialogRange(0.01, 0.20)
		SetSliderDialogInterval(0.01)
	endEvent

	event OnSliderAcceptST(float value)
		BaseDegradationRate = value
		SetSliderOptionValueST(BaseDegradationRate, "{2}")
	endEvent
endState

state ST_WEAPON_BASE_WEIGHT
	event OnHighlightST()
		SetInfoText("$BES_WEAPON_BASE_WEIGHT")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(WeaponBaseWeight)
		SetSliderDialogDefaultValue(15.0)
		SetSliderDialogRange(0.0, 30.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		WeaponBaseWeight = value
		SetSliderOptionValueST(WeaponBaseWeight, "{1}")
	endEvent
endState

state ST_SPELL_BASE_MAGNITUDE
	event OnHighlightST()
		SetInfoText("$BES_SPELL_BASE_WEIGHT")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(SpellBaseMagnitude)
		SetSliderDialogDefaultValue(40.0)
		SetSliderDialogRange(0.0, 100.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		SpellBaseMagnitude= value
		SetSliderOptionValueST(SpellBaseMagnitude, "{1}")
	endEvent
endState

state ST_HEAVY_BASE_WEIGHT
	event OnHighlightST()
		SetInfoText("$BES_HEAVY_BASE_WEIGHT")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(ArmorHeavyBaseWeight)
		SetSliderDialogDefaultValue(15.0)
		SetSliderDialogRange(0.0, 50.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		ArmorHeavyBaseWeight = value
		SetSliderOptionValueST(ArmorHeavyBaseWeight, "{1}")
	endEvent
endState

state ST_LIGHT_BASE_WEIGHT
	event OnHighlightST()
		SetInfoText("$BES_LIGHT_BASE_WEIGHT")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(ArmorLightBaseWeight)
		SetSliderDialogDefaultValue(6.0)
		SetSliderDialogRange(0.0, 50.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		ArmorLightBaseWeight = value
		SetSliderOptionValueST(ArmorLightBaseWeight, "{1}")
	endEvent
endState

state ST_CLOTHING_BASE_WEIGHT
	event OnHighlightST()
		SetInfoText("$BES_CLOTING_BASE_WEIGHT")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(ArmorClothingBaseWeight)
		SetSliderDialogDefaultValue(2.0)
		SetSliderDialogRange(0.0, 50.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		ArmorClothingBaseWeight = value
		SetSliderOptionValueST(ArmorClothingBaseWeight, "{1}")
	endEvent
endState

state ST_TEMPER_MIN
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_MIN")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HealthMin)
		SetSliderDialogDefaultValue(1.10)
		SetSliderDialogRange(1.10, 1.60)
		SetSliderDialogInterval(0.01)
	endEvent

	event OnSliderAcceptST(float value)
		if value > HealthMax
			Debug.MessageBox("$BES_TEMPER_MIN_ACCEPT")
			value = HealthMax
		endif
		HealthMin = value
		SetSliderOptionValueST(HealthMin, "{2}")
	endEvent
endState

state ST_TEMPER_MAX
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_MAX")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HealthMax)
		SetSliderDialogDefaultValue(1.35)
		SetSliderDialogRange(1.10, 1.60)
		SetSliderDialogInterval(0.01)
	endEvent

	event OnSliderAcceptST(float value)
		if value < HealthMin
			Debug.MessageBox("$BES_TEMPER_MAX_ACCEPT")
			value = HealthMin
		endif
		HealthMax = value
		SetSliderOptionValueST(HealthMax, "{2}")
	endEvent
endState

state ST_TEMPER_BOOST_BOSS
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_BOOST_BOSS")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HealthBoostBoss)
		SetSliderDialogDefaultValue(0.25)
		SetSliderDialogRange(0.00, 0.50)
		SetSliderDialogInterval(0.01)
	endEvent

	event OnSliderAcceptST(float value)
		HealthBoostBoss = value
		SetSliderOptionValueST(HealthBoostBoss, "{2}")
	endEvent
endState

state ST_TEMPER_BOOST_BOSS_CONTAINER
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_BOOST_BOSS_CONTAINER")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HealthBoostBossContainer)
		SetSliderDialogDefaultValue(0.25)
		SetSliderDialogRange(0.00, 0.50)
		SetSliderDialogInterval(0.01)
	endEvent

	event OnSliderAcceptST(float value)
		HealthBoostBossContainer = value
		SetSliderOptionValueST(HealthBoostBossContainer, "{2}")
	endEvent
endState

state ST_TEMPER_SPOIL_DEAD
	event OnHighlightST()
		SetInfoText("$BES_TEMPER_SPOIL_DEAD")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HealthSpoilDead)
		SetSliderDialogDefaultValue(0.15)
		SetSliderDialogRange(0.00, 0.50)
		SetSliderDialogInterval(0.01)
	endEvent

	event OnSliderAcceptST(float value)
		HealthSpoilDead = value
		SetSliderOptionValueST(HealthSpoilDead, "{2}")
	endEvent
endState

state ST_SALVAGE_THRESHOLD_TIME
	event OnHighlightST()
		SetInfoText("$BES_SALVAGE_THRESHOLD_TIME")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(SalvageThresholdTime)
		SetSliderDialogDefaultValue(5.0)
		SetSliderDialogRange(3.0, 7.0)
		SetSliderDialogInterval(0.1)
	endEvent

	event OnSliderAcceptST(float value)
		SalvageThresholdTime = value
		SetSliderOptionValueST(SalvageThresholdTime, "$BES_SALVAGE_THRESHOLD_TIME_ACCEPT")
	endEvent
endState

state ST_SALVAGE_COST
	event OnHighlightST()
		SetInfoText("$BES_SALVAGE_COST")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(bes_SalvageCost.GetValue())
		SetSliderDialogDefaultValue(300.0)
		SetSliderDialogRange(100.0, 500.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		bes_SalvageCost.SetValue(value)
		SetSliderOptionValueST(value, "$BES_SALVAGE_COST_ACCEPT")
	endEvent
endState

state ST_SALVAGE_CLEARANCE_THRESHOLD
	event OnHighlightST()
		SetInfoText("$BES_SALVAGE_CLEARANCE_THRESHOLD")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(bes_ClearanceThreshold.GetValue())
		SetSliderDialogDefaultValue(50.0)
		SetSliderDialogRange(10.0, 100.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		bes_ClearanceThreshold.SetValue(value)
		SetSliderOptionValueST(value, "{0}")
	endEvent
endState

state ST_HUD_OFFSETX
	event OnHighlightST()
		SetInfoText("$BES_HUD_OFFSETX")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HUDOffsetX)
		SetSliderDialogDefaultValue(0.0)
		SetSliderDialogRange(-1280.0, 1280.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		HUDOffsetX = value
		bes_WidgetManagerQuest.OffsetX = value
		SetSliderOptionValueST(value, "{0}")
	endEvent
endState

state ST_HUD_OFFSETY
	event OnHighlightST()
		SetInfoText("$BES_HUD_OFFSETY")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HUDOffsetY)
		SetSliderDialogDefaultValue(0.0)
		SetSliderDialogRange(-720.0, 720.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		HUDOffsetY = value
		bes_WidgetManagerQuest.OffsetY = value
		SetSliderOptionValueST(value, "{0}")
	endEvent
endState

state ST_HUD_FONTSIZE
	event OnHighlightST()
		SetInfoText("$BES_HUD_FONTSIZE")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HUDFontSize)
		SetSliderDialogDefaultValue(12.0)
		SetSliderDialogRange(8.0, 24.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		HUDFontSize = value
		bes_WidgetManagerQuest.FontSize = value as int
		SetSliderOptionValueST(value, "{0}")
	endEvent
endState

state ST_HUD_AutoHide
	event OnHighlightST()
		SetInfoText("$BES_HUD_AUTOHIDE")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HUDAutoHide)
		SetSliderDialogDefaultValue(0.0)
		SetSliderDialogRange(0.0, 20.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		HUDAutoHide = value
		bes_WidgetManagerQuest.AutoHide = value
		SetSliderOptionValueST(value, "{0}secs")
	endEvent
endState

state ST_HUD_BROKEN_DURATION
	event OnHighlightST()
		SetInfoText("$BES_HUD_BROKEN_DURATION")
	endEvent

	event OnSliderOpenST()
		SetSliderDialogStartValue(HUDBrokenDuration)
		SetSliderDialogDefaultValue(150.0)
		SetSliderDialogRange(0.0, 300.0)
		SetSliderDialogInterval(1.0)
	endEvent

	event OnSliderAcceptST(float value)
		HUDBrokenDuration = value
		SetSliderOptionValueST(value, "{0}secs")
	endEvent
endState

;===========================================================================================================
; Menu Options
;===========================================================================================================
state ST_HUD_HANCHOR
	event OnHighlightST()
		SetInfoText("$BES_HUD_HANCHOR")
	endEvent

	event OnMenuOpenST()
		SetMenuDialogOptions(hAnchorList)
		SetMenuDialogStartIndex(GetHAnchorIndex(HUDHAnchor))
		SetMenuDialogDefaultIndex(0)
	endEvent

	event OnMenuAcceptST(int index)
		HUDHAnchor = hAnchorList[index]
		bes_WidgetManagerQuest.HAnchor = hAnchorList[index]
		SetMenuOptionValueST(hAnchorList[index])
	endEvent
endState

int Function GetHAnchorIndex(string hAnchor)
	if hAnchor == hAnchorList[1]
		return 1
	endif
	return 0
EndFunction

state ST_HUD_VANCHOR
	event OnHighlightST()
		SetInfoText("$BES_HUD_VANCHOR")
	endEvent

	event OnMenuOpenST()
		SetMenuDialogOptions(vAnchorList)
		SetMenuDialogStartIndex(GetVAnchorIndex(HUDVAnchor))
		SetMenuDialogDefaultIndex(0)
	endEvent

	event OnMenuAcceptST(int index)
		HUDVAnchor = vAnchorList[index]
		bes_WidgetManagerQuest.VAnchor = vAnchorList[index]
		SetMenuOptionValueST(vAnchorList[index])
	endEvent
endState

int Function GetVAnchorIndex(string vAnchor)
	if vAnchor == vAnchorList[1]
		return 1
	elseif vAnchor == vAnchorList[2]
		return 2
	endif
	return 0
EndFunction

;===========================================================================================================
; Color Options
;===========================================================================================================
state ST_HUD_COLOR0
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR0")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[0])
		SetColorDialogDefaultColor(0xff7f7f)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[0] = color
		bes_WidgetManagerQuest.Colors[0] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR1
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR1")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[1])
		SetColorDialogDefaultColor(0xffbf7f)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[1] = color
		bes_WidgetManagerQuest.Colors[1] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR2
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR2")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[2])
		SetColorDialogDefaultColor(0xffff7f)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[2] = color
		bes_WidgetManagerQuest.Colors[2] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR3
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR3")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[3])
		SetColorDialogDefaultColor(0xbfff7f)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[3] = color
		bes_WidgetManagerQuest.Colors[3] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR4
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR4")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[4])
		SetColorDialogDefaultColor(0x7fff7f)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[4] = color
		bes_WidgetManagerQuest.Colors[4] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR5
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR5")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[5])
		SetColorDialogDefaultColor(0x7fffbf)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[5] = color
		bes_WidgetManagerQuest.Colors[5] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR6
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR6")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[6])
		SetColorDialogDefaultColor(0x7fffff)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[6] = color
		bes_WidgetManagerQuest.Colors[6] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR7
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR7")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[7])
		SetColorDialogDefaultColor(0xff7fff)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[7] = color
		bes_WidgetManagerQuest.Colors[7] = color
		SetColorOptionValueST(color)
	endEvent
endState

state ST_HUD_COLOR8
	event OnHighlightST()
		SetInfoText("$BES_HUD_COLOR8")
	endEvent

	event OnColorOpenST()
		SetColorDialogStartColor(HUDColors[8])
		SetColorDialogDefaultColor(0xbf7fff)
	endEvent

	event OnColorAcceptST(int color)
		HUDColors[8] = color
		bes_WidgetManagerQuest.Colors[8] = color
		SetColorOptionValueST(color)
	endEvent
endState

;===========================================================================================================
; Profile Options
;===========================================================================================================
state ST_SELECT_PROFILE
	event OnHighlightST()
		SetInfoText("$BES_SELECT_PROFILE")
	endEvent

	event OnMenuOpenST()
		string[] profiles = GetProfileList()
		SetMenuDialogOptions(profiles)
		int index = profiles.Find(CurrentProfile)
		if index < 0
			index = 0
		endif
		SetMenuDialogStartIndex(index)
		SetMenuDialogDefaultIndex(index)
	endEvent

	event OnMenuAcceptST(int index)
		if index <= 0
			if CurrentProfile != ""
				CurrentProfile = ""
				ForcePageReset()
			endif
			return
		endif
		string[] profiles = GetProfileList()
		if CurrentProfile == profiles[index]
			return
		endif
		SaveCurrentProfile()
		string filename = MakeJsonPath(profiles[index])
		if LoadProfile(filename)
			CurrentProfile = profiles[index]
			ForcePageReset()
		else
			ShowMessage("$FailedToLoadProfile", false)
		endif
	endEvent
endState

state ST_CREATE_PROFILE
	event OnHighlightST()
		SetInfoText("$BES_CREATE_PROFILE")
	endEvent

	event OnInputOpenST()
		SetInputDialogStartText("")
	endEvent

	event OnInputAcceptST(string profile)
		if !profile
			return
		endif
		if HasUnavailableChar(profile)
			ShowMessage("$CannotCreateProfile", false)
			return
		endif
		string filename = MakeJsonPath(profile)
		if JsonUtil.JsonExists(filename)
			if !ShowMessage("$OverwriteProfile", true, "$Yes", "$No")
				return
			endif
		endif
		SaveCurrentProfile()
		if SaveProfile(filename)
			CurrentProfile = profile
			ForcePageReset()
		else
			ShowMessage("$FailedToSaveProfile", false)
		endif
	endEvent
endState

string[] Function GetProfileList()
	string[] profiles = new string[1]
	profiles[0] = " "
	profiles = PapyrusUtil.MergeStringArray(profiles, JsonUtil.JsonInFolder(PROFILE_DIR))
	int n = profiles.Length
	int i = 0
	while i < n
		int len = StringUtil.GetLength(profiles[i])
		if len >= 5
			profiles[i] = StringUtil.SubString(profiles[i], 0, len - 5)
		endif
		i += 1
	endWhile
	return profiles
EndFunction

bool Function LoadProfile(string filename)
	if !JsonUtil.JsonExists(filename) || !JsonUtil.IsGood(filename)
		Debug.Trace("[BES] failed to load profile '" + filename + "'")
		return false
	endif

	DebugOutputEnabled = JsonUtil.GetIntValue(filename, "DebugOutputEnabled") as bool

	PCEnabled = JsonUtil.GetIntValue(filename, "PCEnabled") as bool
	NPCEnabled = JsonUtil.GetIntValue(filename, "NPCEnabled") as bool

	int[] breakable = JsonUtil.IntListToArray(filename, "SlotBreakable")
	int n = breakable.Length
	if n > 32
		n = 32
	endif
	int i = 0
	while i < 32
		SlotBreakable[i] = breakable[i] as bool
		i += 1
	endWhile

	BreakChanceAttack = JsonUtil.GetFloatValue(filename, "BreakChanceAttack")
	BreakChanceBlock = JsonUtil.GetFloatValue(filename, "BreakChanceBlock")
	BreakChanceHit = JsonUtil.GetFloatValue(filename, "BreakChanceHit")
	DropChance = JsonUtil.GetFloatValue(filename, "DropChance")

	PowerAttackFactor = JsonUtil.GetFloatValue(filename, "PowerAttackFactor")
	PreventSpellSpamSeconds = JsonUtil.GetFloatValue(filename, "PreventSpellSpamSeconds")
	TimedBlockNotificationEnabled = JsonUtil.GetIntValue(filename, "TimedBlockNotificationEnabled") as bool
	ReEquipArmorEnabled = JsonUtil.GetIntValue(filename, "ReEquipArmorEnabled") as bool

	DegradationEnabled = JsonUtil.GetIntValue(filename, "DegradationEnabled") as bool
	BaseDegradationRate = JsonUtil.GetFloatValue(filename, "BaseDegradationRate")
	WeaponBaseWeight = JsonUtil.GetFloatValue(filename, "WeaponBaseWeight")
	SpellBaseMagnitude = JsonUtil.GetFloatValue(filename, "SpellBaseMagnitude")

	ArmorHeavyBaseWeight = JsonUtil.GetFloatValue(filename, "ArmorHeavyBaseWeight")
	ArmorLightBaseWeight = JsonUtil.GetFloatValue(filename, "ArmorLightBaseWeight")
	ArmorClothingBaseWeight = JsonUtil.GetFloatValue(filename, "ArmorClothingBaseWeight")
	CapArmorDamageRate = JsonUtil.GetIntValue(filename, "CapArmorDamageRate") as bool

	MagicArmorSacrificeEnabled = JsonUtil.GetIntValue(filename, "MagicArmorSacrificeEnabled") as bool
	AddDaggerEnabled = JsonUtil.GetIntValue(filename, "AddDaggerEnabled") as bool

	RepairEnabled = JsonUtil.GetIntValue(filename, "RepairEnabled") as bool
	ClothingTemperRecipeEnabled = JsonUtil.GetIntValue(filename, "ClothingTemperRecipeEnabled") as bool
	NumericalUpgradeEnabled = JsonUtil.GetIntValue(filename, "NumericalUpgradeEnabled") as bool

	TemperNPCEnabled = JsonUtil.GetIntValue(filename, "TemperNPCEnabled") as bool
	TemperContainerEnabled = JsonUtil.GetIntValue(filename, "TemperContainerEnabled") as bool
	TemperObjectEnabled = JsonUtil.GetIntValue(filename, "TemperObjectEnabled") as bool

	CompatQuickLootNPC = JsonUtil.GetIntValue(filename, "CompatQuickLootNPC") as bool
	CompatQuickLootContainer = JsonUtil.GetIntValue(filename, "CompatQuickLootContainer") as bool

	HealthMin = JsonUtil.GetFloatValue(filename, "HealthMin")
	HealthMax = JsonUtil.GetFloatValue(filename, "HealthMax")
	HealthBoostBoss = JsonUtil.GetFloatValue(filename, "HealthBoostBoss")
	HealthBoostBossContainer = JsonUtil.GetFloatValue(filename, "HealthBoostBossContainer")
	HealthSpoilDead = JsonUtil.GetFloatValue(filename, "HealthSpoilDead")

	BlacksmithTradesBrokenEquipment = JsonUtil.GetIntValue(filename, "BlacksmithTradesBrokenEquipment") as bool

	SalvagerEnabled = JsonUtil.GetIntValue(filename, "SalvagerEnabled") as bool
	SalvageThresholdTime = JsonUtil.GetFloatValue(filename, "SalvageThresholdTime")
	bes_SalvageCost.SetValue(JsonUtil.GetFloatValue(filename, "bes_SalvageCost"))
	bes_ClearanceThreshold.SetValue(JsonUtil.GetFloatValue(filename, "bes_ClearanceThreshold"))

	HUDEnabled = JsonUtil.GetIntValue(filename, "HUDEnabled") as bool
	HUDHAnchor = JsonUtil.GetStringValue(filename, "HUDHAnchor")
	HUDVAnchor = JsonUtil.GetStringValue(filename, "HUDVAnchor")
	HUDOffsetX = JsonUtil.GetFloatValue(filename, "HUDOffsetX")
	HUDOffsetY = JsonUtil.GetFloatValue(filename, "HUDOffsetY")
	HUDFontSize = JsonUtil.GetFloatValue(filename, "HUDFontSize")
	HUDAutoHide = JsonUtil.GetFloatValue(filename, "HUDAutoHide")
	HUDBrokenDuration = JsonUtil.GetFloatValue(filename, "HUDBrokenDuration")
	int[] colors = JsonUtil.IntListToArray(filename, "HUDColors")
	if colors
		HUDColors = Utility.ResizeIntArray(colors, 9)
	else
		HUDColors = GetDefaultColors()
	endif

	bes_UnbreakableItemsList.Revert()
	bes_UnbreakableItemsList.AddForms(JsonUtil.FormListToArray(filename, "bes_UnbreakableItemsList"))

	DegradationPriorityList = JsonUtil.FormListToArray(filename, "DegradationPriorityList")
	sztkUtil.ClearDegradationPriority()
	sztkUtil.AddDegradationPriorityList(DegradationPriorityList)

	bes_WidgetManagerQuest.UpdateWidgetsAsync()

	return true
EndFunction

bool Function SaveProfile(string filename)
	JsonUtil.SetIntValue(filename, "DebugOutputEnabled", DebugOutputEnabled as int)

	JsonUtil.SetIntValue(filename, "PCEnabled", PCEnabled as int)
	JsonUtil.SetIntValue(filename, "NPCEnabled", NPCEnabled as int)

	int[] breakable = Utility.CreateIntArray(32)
	int i = 0
	while i < 32
		breakable[i] = SlotBreakable[i] as int
		i += 1
	endWhile
	JsonUtil.IntListCopy(filename, "SlotBreakable", breakable)

	JsonUtil.SetFloatValue(filename, "BreakChanceAttack", BreakChanceAttack)
	JsonUtil.SetFloatValue(filename, "BreakChanceBlock", BreakChanceBlock)
	JsonUtil.SetFloatValue(filename, "BreakChanceHit", BreakChanceHit)
	JsonUtil.SetFloatValue(filename, "DropChance", DropChance)

	JsonUtil.SetFloatValue(filename, "PowerAttackFactor", PowerAttackFactor)
	JsonUtil.SetFloatValue(filename, "PreventSpellSpamSeconds", PreventSpellSpamSeconds)
	JsonUtil.SetIntValue(filename, "TimedBlockNotificationEnabled", TimedBlockNotificationEnabled as int)
	JsonUtil.SetIntValue(filename, "ReEquipArmorEnabled", ReEquipArmorEnabled as int)

	JsonUtil.SetIntValue(filename, "DegradationEnabled", DegradationEnabled as int)
	JsonUtil.SetFloatValue(filename, "BaseDegradationRate", BaseDegradationRate)
	JsonUtil.SetFloatValue(filename, "WeaponBaseWeight", WeaponBaseWeight)
	JsonUtil.SetFloatValue(filename, "SpellBaseMagnitude", SpellBaseMagnitude)

	JsonUtil.SetFloatValue(filename, "ArmorHeavyBaseWeight", ArmorHeavyBaseWeight)
	JsonUtil.SetFloatValue(filename, "ArmorLightBaseWeight", ArmorLightBaseWeight)
	JsonUtil.SetFloatValue(filename, "ArmorClothingBaseWeight", ArmorClothingBaseWeight)
	JsonUtil.SetIntValue(filename, "CapArmorDamageRate", CapArmorDamageRate as int)

	JsonUtil.SetIntValue(filename, "MagicArmorSacrificeEnabled", MagicArmorSacrificeEnabled as int)
	JsonUtil.SetIntValue(filename, "AddDaggerEnabled", AddDaggerEnabled as int)

	JsonUtil.SetIntValue(filename, "RepairEnabled", RepairEnabled as int)
	JsonUtil.SetIntValue(filename, "ClothingTemperRecipeEnabled", ClothingTemperRecipeEnabled as int)
	JsonUtil.SetIntValue(filename, "NumericalUpgradeEnabled", NumericalUpgradeEnabled as int)

	JsonUtil.SetIntValue(filename, "TemperNPCEnabled", TemperNPCEnabled as int)
	JsonUtil.SetIntValue(filename, "TemperContainerEnabled", TemperContainerEnabled as int)
	JsonUtil.SetIntValue(filename, "TemperObjectEnabled", TemperObjectEnabled as int)

	JsonUtil.SetIntValue(filename, "CompatQuickLootNPC", CompatQuickLootNPC as int)
	JsonUtil.SetIntValue(filename, "CompatQuickLootContainer", CompatQuickLootContainer as int)

	JsonUtil.SetFloatValue(filename, "HealthMin", HealthMin)
	JsonUtil.SetFloatValue(filename, "HealthMax", HealthMax)
	JsonUtil.SetFloatValue(filename, "HealthBoostBoss", HealthBoostBoss)
	JsonUtil.SetFloatValue(filename, "HealthBoostBossContainer", HealthBoostBossContainer)
	JsonUtil.SetFloatValue(filename, "HealthSpoilDead", HealthSpoilDead)

	JsonUtil.SetIntValue(filename, "BlacksmithTradesBrokenEquipment", BlacksmithTradesBrokenEquipment as int)

	JsonUtil.SetIntValue(filename, "SalvagerEnabled", SalvagerEnabled as int)
	JsonUtil.SetFloatValue(filename, "SalvageThresholdTime", SalvageThresholdTime)
	JsonUtil.SetFloatValue(filename, "bes_SalvageCost", bes_SalvageCost.GetValue())
	JsonUtil.SetFloatValue(filename, "bes_ClearanceThreshold", bes_ClearanceThreshold.GetValue())

	JsonUtil.SetIntValue(filename, "HUDEnabled", HUDEnabled as int)
	JsonUtil.SetStringValue(filename, "HUDHAnchor", HUDHAnchor)
	JsonUtil.SetStringValue(filename, "HUDVAnchor", HUDVAnchor)
	JsonUtil.SetFloatValue(filename, "HUDOffsetX", HUDOffsetX)
	JsonUtil.SetFloatValue(filename, "HUDOffsetY", HUDOffsetY)
	JsonUtil.SetFloatValue(filename, "HUDFontSize", HUDFontSize)
	JsonUtil.SetFloatValue(filename, "HUDAutoHide", HUDAutoHide)
	JsonUtil.SetFloatValue(filename, "HUDBrokenDuration", HUDBrokenDuration)
	JsonUtil.IntListCopy(filename, "HUDColors", HUDColors)

	; FormListCopy()で空配列を渡すと上書きできないぽい？
	Form[] unbreakableItems = bes_UnbreakableItemsList.ToArray()
	if unbreakableItems && unbreakableItems.Length > 0
		JsonUtil.FormListCopy(filename, "bes_UnbreakableItemsList", unbreakableItems)
	else
		JsonUtil.FormListClear(filename, "bes_UnbreakableItemsList")
	endif

	if DegradationPriorityList && DegradationPriorityList.Length > 0
		JsonUtil.FormListCopy(filename, "DegradationPriorityList", DegradationPriorityList)
	else
		JsonUtil.FormListClear(filename, "DegradationPriorityList")
	endif

	bool ret = JsonUtil.Save(filename) && JsonUtil.JsonExists(filename)
	if !ret
		Debug.Trace("[BES] failed to save profile '" + CurrentProfile + "'")
	endif
	return ret
EndFunction

; MCMの処理の中から呼ぶのは禁止
Function LoadCurrentProfile()
	if !CurrentProfile
		return
	endif

	; profile読込前の設定を覚えておく
	OnConfigOpen()

	string filename = MakeJsonPath(CurrentProfile)
	int crc = sztkUtil.CalculateCRC("Data/SKSE/Plugins/StorageUtilData/" + filename)
	if crc == _crcCurrentProfile
		if DebugOutputEnabled
			Debug.Trace("[BES] profile '" + filename + "' is unchanged, crc=" + crc)
		endif
		return
	endif

	_crcCurrentProfile = crc

	if !LoadProfile(filename)
		CurrentProfile = ""
		_crcCurrentProfile = 0
		return
	endif

	if DebugOutputEnabled
		Debug.Trace("[BES] success to load profile '" + filename + "', crc=" + crc)
	endif

	; 設定値が変化していた場合の処理を実行
	OnConfigClose()
EndFunction

Function SaveCurrentProfile()
	if CurrentProfile
		SaveProfile(MakeJsonPath(CurrentProfile))
	endif
EndFunction

string Function MakeJsonPath(string profile)
	return PROFILE_DIR + profile + ".json"
EndFunction

bool Function HasUnavailableChar(string profile)
	return StringUtil.Find(profile, "/") >= 0 || StringUtil.Find(profile, "\\") >= 0
EndFunction

