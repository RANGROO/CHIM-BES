ScriptName bes_CHIM Hidden
{CHIM infoaction + after-battle speech. Player and followers only.}

Bool Function IsCHIMLoaded() Global
	Return Game.GetModByName("AIAgent.esp") != 255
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

	String line = actorName + "'s " + itemName + " has broken"
	If aiBreakResult == -1
		line += " and fallen to the ground"
	EndIf
	line += "."

	String dropped = "0"
	If aiBreakResult == -1
		dropped = "1"
	EndIf

	; Scene-wide + wearer log, plus a structured marker the server plugin can store.
	AIAgentFunctions.logMessage(line, "infoaction")
	AIAgentFunctions.logMessageForActor(line, "infoaction", actorName)
	AIAgentFunctions.logMessageForActor("bes_broken@" + actorName + "@" + itemName + "@" + dropped, "infoaction", actorName)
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
	AIAgentFunctions.logMessageForActor("bes_combat_end@" + actorName, "infoaction", actorName)

	If AIAgentFunctions.isActorTalking(actorName) != 0
		Return
	EndIf

	String prompt = "The fight just ended. Your " + itemList + " did not survive that fight. Make one short in-character comment about surviving the battle and your ruined gear. Do not mention mods, meters, or game menus."
	AIAgentFunctions.requestMessageForActor(prompt, "bes_after_battle", actorName)
EndFunction

Function ClearBrokenThisCombat(Actor akActor) Global
	If !akActor
		Return
	EndIf
	StorageUtil.StringListClear(akActor, "bes_ChimBrokenThisCombat")
	If !IsCHIMLoaded()
		Return
	EndIf
	String actorName = GetActorName(akActor)
	If actorName != ""
		AIAgentFunctions.logMessageForActor("bes_combat_start@" + actorName, "infoaction", actorName)
	EndIf
EndFunction
