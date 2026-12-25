ScriptName bes_CHIM Hidden
{CHIM version of the CHIM-BES bridge: broken-gear events and after-battle turns through CHIM_API. Player and followers only.
Same script name and functions as the CHIM (Legacy) bes_chim, so the patched BES scripts call it unchanged.}

; True when CHIM is loaded and the chim-bes server plugin is enabled. The SKSE check comes first,
; so CHIM_API is never called without CHIM.
Bool Function IsCHIMLoaded() Global
	If SKSE.GetPluginVersion("CHIM") <= 0 || CHIM_API.GetApiVersion() < 1
		Return False
	EndIf
	Return CHIM_API.IsPluginEnabled("chim-bes", "")
EndFunction

String Function GetActorName(Actor akActor) Global
	If !akActor
		Return ""
	EndIf
	Form baseObj = akActor.GetBaseObject()
	If baseObj
		String actorName = baseObj.GetName()
		If actorName != ""
			Return actorName
		EndIf
	EndIf
	Return akActor.GetDisplayName()
EndFunction

String Function JoinItemNames(String[] names) Global
	Int n = names.Length
	If n == 0
		Return ""
	EndIf
	If n == 1
		Return names[0]
	EndIf
	String joined = names[0]
	Int i = 1
	While i < n
		If i == n - 1
			joined += " and " + names[i]
		Else
			joined += ", " + names[i]
		EndIf
		i += 1
	EndWhile
	Return joined
EndFunction

; Escapes backslashes and double quotes so an item or actor name is safe inside a JSON string.
String Function JsonText(String asText) Global
	String out = ""
	Int i = 0
	Int n = StringUtil.GetLength(asText)
	While i < n
		String c = StringUtil.GetNthChar(asText, i)
		If c == "\"" || c == "\\"
			out += "\\"
		EndIf
		out += c
		i += 1
	EndWhile
	Return out
EndFunction

; Sends one plugin.chim-bes.fight marker for akActor. The server half uses it to start or close the actor's broken-gear list.
Function SendFightMarker(Actor akActor, String asPhase) Global
	Actor[] actors = new Actor[1]
	actors[0] = akActor
	String[] roles = new String[1]
	roles[0] = "fighter"
	CHIM_API.SendContextEvent("plugin.chim-bes.fight", actors, roles, "{\"phase\":\"" + asPhase + "\"}")
EndFunction

Function RememberBrokenItem(Actor akActor, String asItemName) Global
	If !akActor || asItemName == ""
		Return
	EndIf
	If StorageUtil.StringListFind(akActor, "bes_ChimBrokenThisCombat", asItemName) < 0
		StorageUtil.StringListAdd(akActor, "bes_ChimBrokenThisCombat", asItemName)
	EndIf
EndFunction

Function NotifyEquipmentBroken(Actor akActor, Form akItem, String asItemName, Int aiBreakResult) Global
	If !akActor || !IsCHIMLoaded()
		Return
	EndIf

	String actorName = GetActorName(akActor)
	If actorName == ""
		Return
	EndIf

	String itemName = asItemName
	If itemName == "" && akItem
		itemName = akItem.GetName()
	EndIf
	If itemName == ""
		itemName = "equipment"
	EndIf

	RememberBrokenItem(akActor, itemName)
	; The server now holds a broken-gear list for this actor; the next fight start clears it.
	StorageUtil.SetIntValue(akActor, "bes_ChimServerState", 1)

	String line = actorName + "'s " + itemName + " has broken"
	String dropped = "false"
	If aiBreakResult == -1
		line += " and fallen to the ground"
		dropped = "true"
	EndIf
	line += "."

	; One context event NPCs see in their prompts; the server half also adds the item to the wearer's list.
	Actor[] actors = new Actor[1]
	actors[0] = akActor
	String[] roles = new String[1]
	roles[0] = "wearer"
	CHIM_API.SendContextEvent("plugin.chim-bes.gear_broken", actors, roles, "{\"text\":\"" + JsonText(line) + "\",\"item\":\"" + JsonText(itemName) + "\",\"dropped\":" + dropped + "}")
EndFunction

Function NotifyAfterBattle(Actor akActor) Global
	If !akActor || akActor.IsDead() || !IsCHIMLoaded()
		Return
	EndIf

	String actorName = GetActorName(akActor)
	If actorName == ""
		Return
	EndIf

	String[] names = StorageUtil.StringListToArray(akActor, "bes_ChimBrokenThisCombat")
	StorageUtil.StringListClear(akActor, "bes_ChimBrokenThisCombat")
	If names.Length == 0
		Return
	EndIf

	Float now = Utility.GetCurrentRealTime()
	Float last = StorageUtil.GetFloatValue(akActor, "bes_ChimAfterBattleTime")
	If last > 0.0 && now - last < 20.0
		Return
	EndIf
	StorageUtil.SetFloatValue(akActor, "bes_ChimAfterBattleTime", now)

	String itemList = JoinItemNames(names)
	SendFightMarker(akActor, "ended")

	; The game skips the turn while someone else talks; the server half skips it when Comment After Battle Ends is off.
	; inCombat is False on purpose: CHIM also skips the turn while the player is still fighting, so a follower does not
	; complain mid-battle. The server list then stays until the next fight starts or it is two game hours old.
	If CHIM_API.GetPluginSettingBool("chim-bes", "after_battle", True)
		CHIM_API.RequestTurn(akActor, "plugin.chim-bes.fight", "{\"phase\":\"ended\",\"items\":\"" + JsonText(itemList) + "\"}", False)
	EndIf
EndFunction

Function ClearBrokenThisCombat(Actor akActor) Global
	If !akActor
		Return
	EndIf
	StorageUtil.StringListClear(akActor, "bes_ChimBrokenThisCombat")
	; Only actors whose gear broke have a server list to clear, so enemies send nothing.
	If StorageUtil.GetIntValue(akActor, "bes_ChimServerState") == 0 || !IsCHIMLoaded()
		Return
	EndIf
	StorageUtil.UnsetIntValue(akActor, "bes_ChimServerState")
	SendFightMarker(akActor, "started")
EndFunction
