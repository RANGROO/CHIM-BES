ScriptName bes_MonitorEffectScript extends ActiveMagicEffect

bes_Manager Property Manager Auto
FormList Property bes_NakedList Auto
FormList Property bes_UnbreakableItemsList Auto
Outfit Property bes_EmptyOutfit Auto
Keyword Property bes_Broken Auto
Keyword Property MagicArmorSpell Auto
Keyword Property VendorItemWeapon Auto
Keyword Property ActorTypeNPC Auto
LeveledItem Property LItemWeaponDagger Auto
LocationRefType Property Boss Auto
Spell Property bes_DispelMagicArmorSpell Auto
Faction Property CurrentFollowerFaction Auto
Faction Property WIFollowerCommentFaction Auto

string Property weaponSwing = "weaponSwing" AutoReadOnly
string Property weaponLeftSwing = "weaponLeftSwing" AutoReadOnly
string Property arrowRelease = "arrowRelease" AutoReadOnly
string Property bashStop = "bashStop" AutoReadOnly
string Property blockStartOut = "blockStartOut" AutoReadOnly
string Property blockStop = "blockStop" AutoReadOnly
int Property slotShield = 0x00000200 AutoReadOnly
int Property slotHands = 0x00000008 AutoReadOnly

Actor actorRef
bes_MCM MCM
bool fixUpgradeDone
bool isPlayer
bool isBoss
bool isEffectFinish

float timedBlockLimitTime = 0.0
float timedBlockLockTime = 0.0

Event OnEffectStart(Actor akTarget, Actor akCaster)
	isEffectFinish = false
	actorRef = akTarget
	MCM = Manager.MCM
	fixUpgradeDone = false
	isPlayer = actorRef == Manager.PlayerRef

	; NPCで装備破壊が無効ならBusyに移行してOnHit()とOnAnimationEvent()で何もしないようにする
	if !MCM.NPCEnabled && !isPlayer
		GoToState("Busy")
	endif

	isBoss = actorRef.HasRefType(Boss)

	if !isPlayer && (actorRef.IsDead() || actorRef.IsInCombat())
		if !fixUpgradeDone
			fixUpgradeDone = true
			if MCM.TemperNPCEnabled && !GetIsFollower()
				UpgradeEquipmentNPC()
			endif
		endif
	endif

	if !isPlayer && !fixUpgradeDone && MCM.TemperNPCEnabled && MCM.CompatQuickLootNPC
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] CombatQuickLootNPC enabled: actorRef=" + actorRef)
		endif
		FixupUpgradeNPC()
		bes_Util.SetupBrokenItemsInInventory(actorRef)
	endif

	; NPCが裸のまま出てくるのを防ぎたい
	if !isPlayer && !fixUpgradeDone && !GetIsFollower()
		FixupBrokenItemsNPC()
	endif

	; MagicEffectが無効になったあとでthisの関数を使うとエラーログが出るので
	if !isEffectFinish
		RegisterForAnimationEvent(actorRef, weaponSwing)
		RegisterForAnimationEvent(actorRef, weaponLeftSwing)
		RegisterForAnimationEvent(actorRef, arrowRelease)
		RegisterForAnimationEvent(actorRef, bashStop)
		RegisterForAnimationEvent(actorRef, blockStartOut)
		RegisterForAnimationEvent(actorRef, blockStop)

		; セーブロード時にも再実行が必要とか書かれてるけど、再実行は不要
		RegisterForModEvent("bes_LoadGame", "OnLoadGame")
		RegisterForModEvent("bes_NPCEnabledChanged", "OnNPCEnabledChanged")
		RegisterForModEvent("bes_DegradeItemAPI", "OnDegradeItemAPI")

		;if MCM.DebugOutputEnabled
		;	Debug.Trace("[BES] MonitorEffect start: actorRef=" + actorRef)
		;endif
	endif
EndEvent

Event OnEffectFinish(Actor akTarget, Actor akCaster)
	isEffectFinish = true
	RemoveAllNakedItems()
	if !isPlayer
		if !actorRef.IsDead()
			bes_Util.CollectBrokenObjects(actorRef)
		endif
	endif
	;if MCM.DebugOutputEnabled
	;	Debug.Trace("[BES] MonitorEffect finish: actorRef=" + actorRef)
	;endif
EndEvent

Event OnLoadGame()
	timedBlockLockTime = 0.0
	if !bes_UnbreakableItemsList
		bes_UnbreakableItemsList = Game.GetFormFromFile(0x00036874, "BreakableEquipmentSystem.esp") as FormList
	endif
EndEvent

Event OnNPCEnabledChanged()
	if !isPlayer
		if MCM.NPCEnabled
			GoToState("")
		else
			; 戦闘中にNPCの装備破壊を無効に変更した場合
			; OnHit()とかOnAnimationEvent()を実行中のNPCはイベント処理の最後でBusyを抜けてしまい
			; 装備破壊が有効のままになってしまうが
			; そんなレアケースのためにOnHit()とOnAnimationEvent()に
			; 条件分岐を追加して処理を重くする必要があるだろうか？　いや無い
			GoToState("Busy")
		endif
	endif
EndEvent

; 戦闘中以外で装備が壊れた場合の回収処理
; もしOnUpdate()を他の用途でも使う必要があるならModEventで対応する
Event OnUpdate()
	if !actorRef.IsInCombat()
		RemoveAllNakedItems()
		if !isPlayer && !actorRef.IsDead()
			bes_Util.CollectBrokenObjects(actorRef)
		endif
	endif
EndEvent

Event OnActivate(ObjectReference akActionRef)
	if akActionRef != Manager.PlayerRef
		return
	endif

	Manager.LastActivatedActor = actorRef
	FixupUpgradeNPC()
	bes_Util.SetupBrokenItemsInInventory(actorRef)

	return

;	if MCM.TemperContainerEnabled
;		; 商人の場合、対応するコンテナの中身をupgrade
;		Faction[] factions =  actorRef.GetFactions(-128, 127)
;		int n = factions.Length
;		int i = 0
;		while i < n
;			ObjectReference aContainer = factions[i].GetMerchantContainer()
;			if aContainer && aContainer.GetItemCount(Manager.bes_TemperedMark) == 0
;				Debug.Trace("[BES] termper merchant container start")
;				RegisterForModEvent("bes_TemperEquipmentCallback", "OnTemperEquipmentCallback")
;				tecStartTime = Utility.GetCurrentRealTime()
;				aContainer.AddItem(Manager.bes_TemperedMark, 1, true)
;				float healthMin = MCM.HealthMin
;				float healthMax = MCM.HealthMax
;				;if isBoss
;				;	Debug.Trace("[BES] Boss Vendor: actorRef=" + actorRef)
;				;	healthMin += MCM.HealthBoostBoss
;				;	healthMax += MCM.HealthBoostBoss
;				;endif
;				;int count = bes_Util.UpgradeEquipmentContainerAll(aContainer, healthMin, healthMax)
;				Form[] items = aContainer.GetContainerForms()
;				int numItems = items.Length
;				int ii = 0
;				tecCount = 0
;				tecNumItems = numItems
;				Debug.Trace("[BES] termper merchant container numItems=" + numItems)
;				while ii < numItems
;					if items[ii] as Armor || items[ii] as Weapon
;						Manager.bes_TemperEquipmentQuest.TemperEquipmentAsync(aContainer, items[ii], healthMin, healthMax)
;					else
;						tecNumItems -= 1
;					endif
;					ii += 1
;				endWhile
;				Debug.Trace("[BES] termper merchant container finish")
;				Manager.bes_TemperEquipmentQuest.WaitAll()
;			endif
;			if aContainer
;				Debug.Trace("[BES] setup broken items in merchant container start faction=" + factions[i])
;				bes_Util.SetupBrokenItemsInInventory(aContainer)
;				Debug.Trace("[BES] setup broken items in merchant container finish faction=" + factions[i])
;			endif
;			i += 1
;		endWhile
;	endif
EndEvent

bool tecLocked = false
float tecStartTime
int tecCount
int tecNumItems
Event OnTemperEquipmentCallback(int count)
	while tecLocked
		Utility.Wait(0.1)
	endWhile
	tecLocked = true
	tecCount += 1
	if tecCount == tecNumItems
		float elapsed = Utility.GetCurrentRealTime() - tecStartTime
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] TemperEquipment: " + tecCount + ": " + elapsed)
		endif
		if !isEffectFinish
			UnregisterForModEvent("bes_TemperEquipmentCallback")
		endif
	endif
	tecLocked = false
EndEvent

; not work on player
Event OnCombatStateChanged(Actor akTarget, int aeCombatState)
	if aeCombatState == 0
		if !isPlayer && GetIsFollower() && !actorRef.IsDead()
			Utility.Wait(2.0)
			if !actorRef.IsDead() && !actorRef.IsInCombat()
				bes_CHIM.NotifyAfterBattle(actorRef)
			endif
		endif
		if !actorRef.IsDead()
			if !isEffectFinish
				RegisterForSingleUpdate(5.0)
			endif
		endif
	else
		; New fight: only remember gear that breaks from here on.
		bes_CHIM.ClearBrokenThisCombat(actorRef)
		; 戦闘開始で装備を強化
		; 暗殺された場合もここに来るが、死んだ場合はOnDying()で装備強化したいのでここで強化されないようにする
		; 暗殺された場合は確実にIsDead()がtrueを返してくるようにちょっと待つ
		Utility.Wait(0.3)
		if !actorRef.IsDead()
			FixupUpgradeNPC()
		endif
	endif
EndEvent

Event OnDying(Actor akKiller)
	if !isPlayer
		if !fixUpgradeDone
			fixUpgradeDone = true
			if MCM.TemperNPCEnabled && !GetIsFollower()
				; 暗殺で死んだ場合はここに来るはず
				; 装備破壊処理中にUpgradeEquipmentNPC()が動かないようにちょっと待つ
				Utility.Wait(2.0)
				if MCM.DebugOutputEnabled
					Debug.Trace("[BES] OnDying assassinated actorRef=" + actorRef + ": akKiller=" + akKiller)
				endif
				UpgradeEquipmentNPC(true)
			endif
		endif
	endif
EndEvent

Event OnAnimationEvent(ObjectReference akSource, string asEventName)
	GoToState("Busy")
	if asEventName == weaponSwing
		Attack(1, false)
	elseif asEventName == bashStop
		Attack(0, true)
	elseif asEventName == arrowRelease
		Attack(1, false)
	elseif asEventName == weaponLeftSwing
		Attack(0, false)
	elseif asEventName == blockStartOut
		BlockStart()
	elseif asEventName == blockStop
		BlockStop()
	endif
	GoToState("")
EndEvent

Event OnHit(ObjectReference akAggressor, Form akSource, Projectile akProjectile, bool abPowerAttack, bool abSneakAttack, bool abBashAttack, bool abHitBlocked)
	GoToState("Busy")
	Hit(akAggressor as Actor, akSource, abPowerAttack, abBashAttack, abHitBlocked)
	GoToState("")
EndEvent

Event OnDegradeItemAPI(Form victim, int handSlot, int slotMask, Form item, float factor, bool allowDrop)
	GoToState("Busy")
	if victim == actorRef
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] OnDegradeItemAPI: victim=" + victim + ": handSlot=" + handSlot + ": slotMask=" + slotMask + ": item=" + item + ": factor=" + factor + ": allowDrop=" + allowDrop)
		endif
		ProcessOnDegradeItemAPI(handSlot, slotMask, item, factor, allowDrop)
	endif
	GoToState("")
EndEvent

Function ProcessOnDegradeItemAPI(int handSlot, int slotMask, Form item, float factor, bool allowDrop)
	if bes_Util.IsFormHasExcludedKeyword(item)
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] OnDegradeItemAPI: excluded keyword found, item=" + item)
		endif
		return
	endif

	float damageRate = 1.0
	if item as Armor
		FormList bes_ExcludedKeywordList = Game.GetFormFromFile(0x0007FA19, "BreakableEquipmentSystem.esp") as FormList
		Form[] wornForms = sztkUtil.GetActorWornForms(actorRef, MCM.SlotMaskIgnore, false, bes_ExcludedKeywordList)
		Form itemToBeDegrade = sztkUtil.SelectArmorToDegrade(wornForms, item)
		if !itemToBeDegrade
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] OnDegradeItemQPI: itemToBeDegrade is none, item=" + item)
			endif
			return
		endif
		if item != itemToBeDegrade
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] OnDegradeItemQPI: priority: item changed from " + item + ", to " + itemToBeDegrade)
			endif
			item = itemToBeDegrade
			Armor aArmor = item as Armor
			if aArmor
				slotMask = aArmor.GetSlotMask()
			endif
		endif
		damageRate = GetArmorDamageRate(item as Armor)
	endif

	DegradeItem(handSlot, slotMask, item, factor * damageRate, allowDrop)
EndFunction

state Busy

	Event OnAnimationEvent(ObjectReference akSource, string asEventName)
		if asEventName == blockStartOut
			BlockStart()
		elseif asEventName == blockStop
			BlockStop()
		endif
	EndEvent

	Event OnHit(ObjectReference akAggressor, Form akSource, Projectile akProjectile, bool abPowerAttack, bool abSneakAttack, bool abBashAttack, bool abHitBlocked)
		if abHitBlocked
			ProcessTimedBlock()
		endif
	EndEvent

	Event OnDegradeItemAPI(Form victim, int handSlot, int slotMask, Form item, float factor, bool allowDrop)
		if victim == actorRef
			; 装備劣化が無効されてるならすぐ戻る そうしないと無限にイベントが飛んでくる
			if (!isPlayer && !MCM.NPCEnabled) || (isPlayer && !MCM.PCEnabled)
				if MCM.DebugOutputEnabled
					Debug.Trace("[BES] OnDegradeItemAPI: degradation disabled victim=" + victim)
				endif
				return
			endif
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] OnDegradeItemAPI busy: victim=" + victim + ": handSlot=" + handSlot + ": slotMask=" + slotMask + ": item=" + item + ": factor=" + factor + ": allowDrop=" + allowDrop)
			endif
			Utility.Wait(0.1)
			bes_API.DegradeItem(victim as Actor, handSlot, slotMask, item, factor, allowDrop)
		endif
	EndEvent
endState

; wornArmorのスロットに別の防具の装備を妨げるためのアイテムをactorRefに装備させる
Function EquipNakedItem(int tmpSlotMask)
	; PCの戦闘中の防具再装備が許可されてる場合、何もせず戻る
	if isPlayer && MCM.ReEquipArmorEnabled
		return
	endif

	; slot 30, 31, 39はスルーする
	int slotMask = Math.LogicalAnd(tmpSlotMask, 0xfffffdfc)
	int i = 0
	int thisSlot = 0x01
	bool bBreak = false
	while thisSlot < 0x80000000 && !bBreak
		if Math.LogicalAnd(slotMask, thisSlot) == thisSlot
			actorRef.EquipItem(bes_NakedList.GetAt(i), true, true)
			bBreak = true
		endif
		i += 1
		thisSlot *= 2
	endWhile
EndFunction

; actorRefから別の防具の装備を妨げるアイテムを削除する
Function RemoveAllNakedItems()
	actorRef.RemoveItem(bes_NakedList, 255, true)
EndFunction

; 装備を劣化/破壊させる
Function DegradeItem(int handSlot, int slotMask, Form item, float factor, bool allowDrop = true)
	float health = 0.0
	float prevHealth = 0.0
	if MCM.DegradationEnabled
		float damage = MCM.BaseDegradationRate * factor
		prevHealth = WornObject.GetItemHealthPercent(actorRef, handSlot, slotMask)
		health = prevHealth - damage
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] DegradeItem: actorRef=" + actorRef + ": item=" + item + ": factor=" + factor + ": damage=" + damage + ": prevHealth=" + prevHealth)
		endif
	endif
	string itemName
	if isPlayer
		itemName = WornObject.GetDisplayName(actorRef, handSlot, slotMask)
		; VampireLord変身時に装備劣化が発生すると、劣化処理を実行する前に装備が外れるためWornObjectが正しく動かない
		; その場合、装備名は空白でprevHealthは1.0が返ってきている
		if itemName == "" && prevHealth <= 1.0
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] DegradeItem: cancel degradation player item=" + item)
			endif
			return
		endif
	endif
	if health < 1.0
		if item.IsPlayable() && WornObject.GetNumReferenceAliases(actorRef, handSlot, slotMask) == 0 && !bes_UnbreakableItemsList.HasForm(item)
			; Name must be read before BreakItem removes the worn object.
			if itemName == ""
				itemName = WornObject.GetDisplayName(actorRef, handSlot, slotMask)
				if itemName == ""
					itemName = item.GetName()
				endif
			endif
			int success = Manager.BreakItem(actorRef, item, allowDrop)
			if success != 0
				if item as Armor
					EquipNakedItem(slotMask)
				endif
				if isPlayer
					Debug.Notification(itemName + " has broken")
					Manager.bes_WidgetManagerQuest.AddBrokenItem(itemName, success)
					Manager.bes_WidgetManagerQuest.UpdateWidgetsAsync()
				endif
				if isPlayer || GetIsFollower()
					bes_CHIM.NotifyEquipmentBroken(actorRef, item, itemName, success)
				endif
				if !isEffectFinish
					RegisterForSingleUpdate(5.0)
				endif
			endif
			return
		endif
		health = 1.0
	endif
	if health != prevHealth
		WornObject.SetItemHealthPercent(actorRef, handSlot, slotMask, health)
		if isPlayer && item.IsPlayable()
			Debug.Notification(itemName + " has degraded")
			if MCM.HUDEnabled
				Manager.bes_WidgetManagerQuest.UpdateWidgetsAsync()
			endif
		endif
	endif
	return
EndFunction

Function Attack(int handSlot, bool bash)
	; 0に設定してる場合は壊れないようにする
	if MCM.BreakChanceAttack == 0.0
		return
	endif

	if Utility.RandomFloat(0.0, 100.0) > MCM.BreakChanceAttack
		return
	endif

	Form Unarmed = Game.GetFormFromFile(0x000001f4, "Skyrim.esm")

	if bash
		Form leftItem = actorRef.GetEquippedObject(0)
		if leftItem as Armor
			if MCM.SlotBreakable[9] && !bes_Util.IsFormHasExcludedKeyword(leftItem)
				DegradeItem(0, slotShield, leftItem, 1.0)
			endif
			return
		endif
		if leftItem as Light	; Torch
			if WornObject.GetNumReferenceAliases(actorRef, 0, 0) == 0
				actorRef.RemoveItem(leftItem)
			endif
			return
		endif
		Form rightItem = actorRef.GetEquippedObject(1)
		if rightItem as Weapon && rightItem != Unarmed
			if !bes_Util.IsFormHasExcludedKeyword(rightItem)
				DegradeItem(1, 0, rightItem, 1.0)
			endif
			return
		endif

		return
	endif

	Form item = actorRef.GetEquippedObject(handSlot)
	if item as Weapon && item != Unarmed
		if !bes_Util.IsFormHasExcludedKeyword(item)
			DegradeItem(handSlot, 0, item, 1.0)
		endif
		return
	endif

	if MCM.SlotBreakable[3]
		item = actorRef.GetWornForm(slotHands)
		if item as Armor
			if !bes_Util.IsFormHasExcludedKeyword(item)
				DegradeItem(0, slotHands, item, 1.0)
			endif
			return
		endif
	endif
EndFunction

; 被弾時の処理
Function Hit(Actor aggressor, Form source, bool powerAttack, bool bash, bool blocked)
	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] Hit: aggressor=" + aggressor + ": source=" + source + ": powerAttack=" + powerAttack + ": bash=" + bash + ": blocked=" + blocked)
	endif

	if source as Ingredient || source as Potion || (source as Spell && !(source as Spell).IsHostile()) || source as Explosion
		return
	endif

	; concentration spellで連続して劣化が発生しないようにする
	if source as Spell && PreventConcentrationSpellSpam(aggressor, source)
		return
	endif

	; 補正係数
	float breakFactor = 1.0
	if powerAttack
		breakFactor = MCM.PowerAttackFactor
	endif

	; ブロック時は手に持ってるものが対象
	if blocked
		if ProcessTimedBlock()
			return
		endif

		; 0に設定してる場合は壊れないようにする
		if MCM.BreakChanceBlock == 0.0
			return
		endif

		if Utility.RandomFloat(0.0, 100.0) <= MCM.BreakChanceBlock * breakFactor
			if MagicArmorSacrifice()
				return
			endif

			float damageRate = GetDamageRate(aggressor, source, bash)
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] damageRate=" + damageRate)
			endif

			Form leftItem = actorRef.GetEquippedObject(0)
			if leftItem as Armor
				if MCM.SlotBreakable[9] && !bes_Util.IsFormHasExcludedKeyword(leftItem)
					DegradeItem(0, slotShield, leftItem, damageRate)
				endif
				return
			elseif leftItem as Light	; Torch
				if WornObject.GetNumReferenceAliases(actorRef, 0, 0) == 0
					actorRef.RemoveItem(leftItem)
				endif
				return
			endif
			Form rightItem = actorRef.GetEquippedObject(1)
			if rightItem as Weapon
				if !bes_Util.IsFormHasExcludedKeyword(rightItem)
					DegradeItem(1, 0, rightItem, damageRate)
				endif
				return
			endif
			; 右手が空いてても左手に武器があるなら武器でブロックするはず
			if leftItem as Weapon
				if !bes_Util.IsFormHasExcludedKeyword(leftItem)
					DegradeItem(0, 0, leftItem, damageRate)
				endif
				return
			endif
			; 両手が空いてるならグローブでブロックするはず
			if MCM.SlotBreakable[3]
				Form item = actorRef.GetWornForm(slotHands)
				if item as Armor
					if !bes_Util.IsFormHasExcludedKeyword(item)
						DegradeItem(0, slotHands, item, damageRate)
					endif
					return
				endif
				return
			endif
		endif

		return
	endif

	; 0に設定してる場合は壊れないようにする
	if MCM.BreakChanceHit == 0.0
		return
	endif

	; 被弾時は防具が対象 盾も含まれてるけど、まあ良いか
	if Utility.RandomFloat(0.0, 100.0) <= MCM.BreakChanceHit * breakFactor
		if MagicArmorSacrifice()
			return
		endif

		; 処理対象外に設定されたキーワードを持つアイテムは除外
		FormList bes_ExcludedKeywordList = Game.GetFormFromFile(0x0007FA19, "BreakableEquipmentSystem.esp") as FormList
		Form[] wornForms = sztkUtil.GetActorWornForms(actorRef, MCM.SlotMaskIgnore, false, bes_ExcludedKeywordList)
		if wornForms.Length > 0
			Armor item = sztkUtil.RandomSelectArmorToDegrade(wornForms) as Armor
			float damageRate = GetDamageRate(aggressor, source, bash)
			float armorDamageRate = GetArmorDamageRate(item)
			float rate = damageRate * armorDamageRate
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] damageRate=" + damageRate + ": armorDamageRate=" + armorDamageRate + ": rate=" + rate)
			endif
			DegradeItem(0, item.GetSlotMask(), item, rate)
		endif
	endif
EndFunction

bool Function PreventConcentrationSpellSpam(Actor aggressor, Form source)
	float seconds = MCM.PreventSpellSpamSeconds
	if seconds <= 0.0
		return false
	endif

	bool ret = sztkUtil.GetPreventSpellSpam(actorRef, aggressor, source, seconds)
;	if MCM.DebugOutputEnabled
;		Debug.Trace("[BES] spell spam prevent=" + ret + ", actorRef=" + actorRef + ", aggressor=" + aggressor + ", source=" + source)
;		if !ret
;			Debug.Trace("[BES] spell spam prevent=" + ret + ", time=" + Utility.GetCurrentRealTime())
;		endif
;	endif
	return ret
EndFunction

float Function GetDamageRate(Actor aggressor, Form source, bool bash)
	; aggressorがいない場合は事故 ダメージ減らす
	if !aggressor
		return 0.1
	endif

	if source as Weapon
		if MCM.WeaponBaseWeight == 0.0
			return 1.0
		endif

		; playerの場合、何も装備してないのにUnarmedが返ってきてる？のでチェック用に使う
		Form Unarmed = Game.GetFormFromFile(0x000001f4, "Skyrim.esm")

		; 素手攻撃の重さボーナス
		float unarmedBonus = 0.0

		if bash
			; bashの場合、左手→グローブの順で重量を取得
			Form item = aggressor.GetEquippedObject(0)
			if !item || item == Unarmed
				item = aggressor.GetWornForm(slotHands)
				unarmedBonus = 1.0
			endif
			float weight = unarmedBonus
			if item
				; ノーモーションのbashの威力が高いはずないのでダメージ減らす
				weight += item.GetWeight() * 0.2
			endif
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] aggressor=" + aggressor + ": bash: item=" + item + ": weight=" + weight)
			endif
			return weight / MCM.WeaponBaseWeight
		else
			; 獲物が分からんので右手→左手→グローブの順で重量を取得
			Form item = aggressor.GetEquippedObject(1)
			if !item || item == Unarmed
				item = aggressor.GetEquippedObject(0)
				if !item || item == Unarmed
					item = aggressor.GetWornForm(slotHands)
					unarmedBonus = 1.0
				endif
			endif
			float weight = unarmedBonus
			if item
				weight += item.GetWeight()
			endif
			; creatureの場合は重量にボーナス
			if (!item || item == Unarmed) && aggressor.HasKeywordString("ActorTypeCreature")
				if aggressor.HasKeywordString("ActorTypeDragon")
					weight += 30.0
				elseif aggressor.HasKeywordString("ActorTypeTroll")
					weight += 15.0
				elseif aggressor.HasKeywordString("ActorTypeAnimal")
					weight += 10.0
				else
					weight += 5.0
				endif
			endif
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] aggressor=" + aggressor + ": item=" + item + ": weight=" + weight)
			endif
			return weight / MCM.WeaponBaseWeight
		endif
	elseif source as Spell
		if MCM.SpellBaseMagnitude == 0.0
			return 1.0
		endif

		float magnitude = (source as Spell).GetNthEffectMagnitude(0)
		if magnitude == 0.0
			magnitude = 8.0
		endif
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] aggressor=" + aggressor + ": spell magnitude=" + magnitude)
		endif
		return magnitude / MCM.SpellBaseMagnitude
	endif
	return 1.0
EndFunction

float Function GetArmorDamageRate(Armor item)
	float baseWeight = 0.0
	int weightClass = item.GetWeightClass()
	if weightClass == 0
		baseWeight = MCM.ArmorLightBaseWeight
	elseif weightClass == 1
		baseWeight = MCM.ArmorHeavyBaseWeight
	else
		baseWeight = MCM.ArmorClothingBaseWeight
	endif
	float armorDamageRate = 1.0
	float weight = 0.0
	if baseWeight > 0.0
		weight = item.GetWeight()
		if weight == 0.0
			weight = 1.0
		endif
		armorDamageRate = baseWeight / weight
		if MCM.CapArmorDamageRate && armorDamageRate > 1.0
			armorDamageRate = 1.0
		endif
	endif
	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] armorDamageRate=" + armorDamageRate + ": baseWeight=" + baseWeight + ": weight=" + weight)
	endif
	return armorDamageRate
EndFunction

bool Function MagicArmorSacrifice()
	if MCM.MagicArmorSacrificeEnabled && actorRef.HasMagicEffectWithKeyword(MagicArmorSpell)
		bes_DispelMagicArmorSpell.Cast(actorRef)
		;if isPlayer
		;	Debug.Notification("Magic Armor protected your equipment, and dispelled.")
		;endif
		return true
	else
		return false
	endif
EndFunction

Function BlockStart()
	float t = Utility.GetCurrentRealTime()
	if t >= timedBlockLockTime
		timedBlockLimitTime = t + 1.0
		timedBlockLockTime = t + 2.0
	endif
EndFunction

Function BlockStop()
	timedBlockLimitTime = 0.0
EndFunction

bool Function ProcessTimedBlock()
	float t = Utility.GetCurrentRealTime()
	if t <= timedBlockLimitTime
		timedBlockLockTime = 0.0
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] timed block: actorRef=" + actorRef)
		endif
		if isPlayer && MCM.TimedBlockNotificationEnabled
			Debug.Notification("$TimedBlock")
		endif
		return true
	else
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] no timed block: actorRef=" + actorRef)
		endif
		return false
	endif
EndFunction

; 壊れた装備に対応する装備を所持していない場合、修理する
; 所持している場合は壊れた装備を削除する
Function FixupBrokenItemsNPC()
	if actorRef.GetItemCount(bes_Broken) == 0
		return
	endif

	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] FixupBrokenItemsNPC actorRef=" + actorRef + " start")
	endif

	bool armorRepaired = false
	Form[] items = actorRef.GetContainerForms()
	int numItems = items.Length
	int i = 0
	while i < numItems
		MiscObject brokenItem = items[i] as MiscObject
		if brokenItem && brokenItem.HasKeyword(bes_Broken)
			Form baseItem = StorageUtil.GetFormValue(brokenItem, Manager.keyBaseItem)
			if baseItem
				if actorRef.GetItemCount(baseItem) == 0
					Manager.RepairItem(actorRef, brokenItem)
					actorRef.RemoveItem(brokenItem, 255, true)
				else
					actorRef.RemoveItem(brokenItem, 255, true)
				endif
				if baseItem as Armor
					armorRepaired = true
				endif
			else
				if MCM.DebugOutputEnabled
					Debug.Trace("[BES] FixupBrokenItemsNPC: " + actorRef + ": not found " + brokenItem, 1)
				endif
				actorRef.RemoveItem(brokenItem, 255, true)
			endif
		endif
		i += 1
	endWhile

	if armorRepaired
		ResetOutfit()
	endif

	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] FixupBrokenItemsNPC actorRef=" + actorRef + " finish")
	endif
EndFunction

Function ResetOutfit()
	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] Reset Outfit actorRef=" + actorRef + " start")
	endif

	; Outfitの装備が壊れていた場合、NPCが裸のままになる問題があるようなので装備修理時にOutfitも生成し直す
	Outfit orgOutfit = actorRef.GetLeveledActorBase().GetOutfit()
	ObjectReference tmpChest = actorRef.PlaceAtMe(Manager.bes_UnownedChest, 1, true, true)
	actorRef.RemoveAllItems(tmpChest, true, true)
	actorRef.SetOutfit(bes_EmptyOutfit)
	actorRef.SetOutfit(orgOutfit)

	; 削除できないアイテムを一時的に入れておくコンテナ
	ObjectReference backChest = actorRef.PlaceAtMe(Manager.bes_UnownedChest, 1, true, true)

	; Outfitと重複するアイテムが増殖するとやっかいなので、重複アイテムを削除する
	Form[] actorItems = actorRef.GetContainerForms()
	int numActorItems = actorItems.Length
	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] numActorItems=" + numActorItems)
		Debug.Trace("[BES] actorItems=" + actorItems)
	endif
	int i = 0
	while i < numActorItems
		Form item = actorItems[i]
		if (item as Armor) || (item as Weapon)
			int numItem = tmpChest.GetItemCount(item)
			if numItem > 0
				int index = 0
				while index < numItem
					ObjectReference itemRef = tmpChest.DropObject(item, 1)
					if itemRef.GetNumReferenceAliases() == 0
						; aliasが付いてないなら削除してOK
						itemRef.Delete()
					else
						backChest.AddItem(itemRef, 1, 1)
					endif
					index += 1
				endWhile
			endif
		endif
		i += 1
	endWhile

	; 削除できないアイテムを戻す
	backChest.RemoveAllItems(tmpChest, true, true)
	backChest.Delete()

	; アイテムをNPCに戻す
	tmpChest.RemoveAllItems(actorRef, true, true)
	tmpChest.Delete()

	if MCM.DebugOutputEnabled
		Debug.Trace("[BES] Reset Outfit actorRef=" + actorRef + " finish")
	endif
EndFunction

Function ChangeItemHealth(int handSlot, int slotMask, Form item, float healthMin, float healthMax)
	if WornObject.GetItemHealthPercent(actorRef, handSlot, slotMask) == 1.0
		float health = Utility.RandomFloat(healthMin, healthMax)
		if health > 1.0
			WornObject.SetItemHealthPercent(actorRef, handSlot, slotMask, health)
		else
			DegradeItem(handSlot, slotMask, item, 1.0, false)
		endif
	endif
EndFunction

Function UpgradeEquipmentNPC(bool justDying = false)
	float healthMin = MCM.HealthMin
	float healthMax = MCM.HealthMax
	if !justDying && actorRef.IsDead()
		healthMin -= MCM.HealthSpoilDead
		healthMax -= MCM.HealthSpoilDead
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] UpgradeEquipmentNPC: Dead actorRef=" + actorRef + ", min=" + healthMin + ", max=" + healthMax)
		endif
	else
		if isBoss
			if MCM.DebugOutputEnabled
				Debug.Trace("[BES] UpgradeEquipmentNPC: Boss actorRef=" + actorRef)
			endif
			healthMin += MCM.HealthBoostBoss
			healthMax += MCM.HealthBoostBoss
		endif
	endif

	if healthMin > healthMax
		float tmp = healthMin
		healthMin = healthMax
		healthMax = tmp
	endif

;	float startTime = Utility.GetCurrentRealTime()

;	Form[] wornForms = sztkUtil.GetActorWornForms(actorRef, 0x0, true)
;	int n = wornForms.Length
;	int i = 0
;	while i < n
;		Armor aArmor = wornForms[i] as Armor
;		int slotMask = aArmor.GetSlotMask()
;		ChangeItemHealth(0, slotMask, aArmor, healthMin, healthMax)
;		i += 1
;	endWhile
;	Form Unarmed = Game.GetFormFromFile(0x000001f4, "Skyrim.esm")
;	; 右手
;	Form rightItem = actorRef.GetEquippedObject(1)
;	if rightItem as Weapon && rightItem != Unarmed
;		ChangeItemHealth(1, 0, rightItem, healthMin, healthMax)
;	endif
;	; 左手
;	Form leftItem = actorRef.GetEquippedObject(0)
;	if leftItem as Weapon && leftItem != Unarmed
;		ChangeItemHealth(0, 0, leftItem, healthMin, healthMax)
;	endif

	; 処理対象外に設定されたキーワードを持つアイテムは除外
	FormList bes_ExcludedKeywordList = Game.GetFormFromFile(0x0007FA19, "BreakableEquipmentSystem.esp") as FormList
	int[] temperResult = sztkUtil.TemperWornEquipment(actorRef, healthMin, healthMax, bes_ExcludedKeywordList)
	if healthMin < 1.0
		; 右手
		if temperResult[0]
			DegradeItem(1, 0, actorRef.GetEquippedObject(1), 1.0, false)
		endif
		; 左手
		if temperResult[1]
			DegradeItem(0, 0, actorRef.GetEquippedObject(0), 1.0, false)
		endif
		; 防具
		Form[] wornForms = sztkUtil.GetActorWornForms(actorRef, 0, true, bes_ExcludedKeywordList)
		int n = temperResult.Length
		int i = 2
		while i < n
			if temperResult[i]
				DegradeItem(0, temperResult[i], wornForms[i - 2], 1.0, false)
			endif
			i += 1
		endWhile
	endif

;	float finishTime = Utility.GetCurrentRealTime()
;	Debug.Trace("[BES] elapsed=" + (finishTime - startTime))
;	Debug.Trace("[BES] elapsed=" + (finishTime - startTime) + ", temperResult=" + temperResult)

	; 装備中のアイテム以外のアイテムを強化
	bes_Util.UpgradeEquipmentContainerAll(actorRef, healthMin, healthMax)
EndFunction

Function FixupUpgradeNPC()
	if !fixUpgradeDone && !isPlayer
		fixUpgradeDone = true

		float startTime = Utility.GetCurrentRealTime()

		bool isFollower = GetIsFollower()
		if !isFollower
			FixupBrokenItemsNPC()
			if MCM.AddDaggerEnabled
				; ダガーを追加するのはActorTypeNPCに限定
				; ドラウグルとかファルマーとか動物とかには追加しない
				if actorRef.GetItemCount(VendorItemWeapon) < 2 && actorRef.HasKeyword(ActorTypeNPC)
					actorRef.AddItem(LItemWeaponDagger, 1, true)
					if MCM.DebugOutputEnabled
						Debug.Trace("[BES] actor=" + actorRef + ": dagger added")
					endif
				endif
			endif
			if MCM.TemperNPCEnabled
				UpgradeEquipmentNPC()
			endif
		endif

		float elapsed = Utility.GetCurrentRealTime() - startTime
		if MCM.DebugOutputEnabled
			Debug.Trace("[BES] FixupUpgradeNPC: " + actorRef + ": " + elapsed)
		endif
	endif
EndFunction

bool Function GetIsFollower()
	return actorRef.IsInFaction(CurrentFollowerFaction) || actorRef.IsInFaction(WIFollowerCommentFaction) || actorRef.IsPlayerTeammate()
EndFunction

