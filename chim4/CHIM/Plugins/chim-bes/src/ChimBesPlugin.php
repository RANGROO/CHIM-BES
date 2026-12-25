<?php

/**
 * CHIM-BES for CHIM: the server half of the Breakable Equipment System patch.
 *
 * The game half (Scripts/Source/bes_chim.psc) sends plugin.chim-bes.gear_broken when the player's or a follower's
 * gear breaks, plugin.chim-bes.fight markers when such a follower starts or ends a fight, and asks for an
 * after-battle turn. This class keeps each actor's broken gear for the current fight in the save-aware store,
 * adds it to NPC prompts with the combat-banter rules, and answers the after-battle turn.
 */
declare(strict_types=1);

namespace ChimBes;

use Chim\Managers\PluginManager\Api\Hooks;
use Chim\Managers\PluginManager\Api\Payload\ContextSectionsPayload;
use Chim\Managers\PluginManager\Api\Payload\GameEventRecordedEvent;
use Chim\Managers\PluginManager\Api\Payload\TurnRequestedPayload;
use Chim\Managers\PluginManager\Api\PluginContext;
use Chim\Managers\PluginManager\Api\PluginInterface;
use Chim\Managers\PluginManager\Api\PluginRegistrar;
use Chim\Managers\PluginManager\Api\TurnKind;

final class ChimBesPlugin implements PluginInterface
{
    private const GEAR_BROKEN_EVENT = 'plugin.chim-bes.gear_broken';
    private const FIGHT_EVENT = 'plugin.chim-bes.fight';
    // Save-aware store keys: gear.<character id>, or gear.player.
    private const KEY_PREFIX = 'gear.';
    // gamets counts game days times 10,000,000. A list older than two game hours belongs to a fight long over.
    private const STALE_GAMETS = 2 * 10000000 / 24;
    // The turn kinds that count as combat chatter: combat shouts, idle lines and companion comments after a fight.
    private const BANTER_KINDS = [TurnKind::BARK, TurnKind::BORED, TurnKind::COMPANION];

    public function register(PluginRegistrar $registrar): void
    {
        $context = $registrar->context();

        $registrar->on(Hooks::GAME_EVENT_RECORDED, fn (GameEventRecordedEvent $event) => $this->recordEvent($context, $event));
        $registrar->promptSection('broken_gear', fn (ContextSectionsPayload $turn): array => $this->sectionLines($context, $turn), after: 'nearby_actors');
        $registrar->filter(Hooks::PLUGIN_TURN_REQUESTED, fn (TurnRequestedPayload $turn): TurnRequestedPayload => $this->answerTurn($context, $turn));
    }

    /**
     * Updates the broken-gear lists from the game half's events. Runs in the plugin-events worker, at least once per
     * event, so every change is safe to repeat.
     */
    private function recordEvent(PluginContext $context, GameEventRecordedEvent $event): void
    {
        if ($event->eventType !== self::GEAR_BROKEN_EVENT && $event->eventType !== self::FIGHT_EVENT) {
            return;
        }
        // An event of a playthrough that is no longer loaded must not change the loaded save's lists.
        $playthrough = $context->core()->playthrough();
        if ($playthrough === null || $playthrough['id'] !== $event->playthroughId) {
            return;
        }
        $role = $event->eventType === self::GEAR_BROKEN_EVENT ? 'wearer' : 'fighter';
        $store = $context->saveStore();

        foreach ($event->charactersPresent as $character) {
            if (($character['role'] ?? null) !== $role) {
                continue;
            }
            $key = self::keyOf($character);
            if ($key === null) {
                continue;
            }

            if ($event->eventType === self::GEAR_BROKEN_EVENT) {
                $item = trim((string) ($event->payload['item'] ?? ''));
                if ($item === '') {
                    continue;
                }
                $state = $store->get($key, null);
                $items = is_array($state['items'] ?? null) ? $state['items'] : [];
                if (!in_array($item, $items, true)) {
                    $items[] = $item;
                }
                $store->set($key, [
                    'name' => $this->nameOf($context, $character),
                    'items' => array_values($items),
                    'fight_over' => false,
                    'gamets' => $event->gamets,
                ]);
                continue;
            }

            // A new fight forgets the last one's gear; an ended fight is marked so prompts say it just ended.
            $phase = (string) ($event->payload['phase'] ?? '');
            if ($phase === 'started') {
                $store->delete($key);
            } elseif ($phase === 'ended') {
                $state = $store->get($key, null);
                if (is_array($state) && ($state['items'] ?? []) !== []) {
                    $state['fight_over'] = true;
                    $store->set($key, $state);
                }
            }
        }
    }

    /**
     * Returns the broken_gear section: the equipment rules, who broke what this fight, and for a combat line of an
     * NPC whose gear broke, the hint that it may mention it.
     *
     * @return list<string>
     */
    private function sectionLines(PluginContext $context, ContextSectionsPayload $turn): array
    {
        $banter = $context->setting('combat_banter') === true;
        $lines = [];
        if ($banter) {
            $lines[] = 'If this list or recent events say this NPC\'s armor or weapon broke in the current fight, they may mention that in combat banter. Keep it short, in character, and first person. If the player\'s gear also broke, they may remark on that too.';
        } else {
            $lines[] = 'Do not comment on broken, shattered, or destroyed equipment during combat banter.';
        }
        if ($context->setting('after_battle') === true) {
            $lines[] = 'If the fight just ended and this NPC\'s gear was destroyed, they may make one short after-battle comment (victory mixed with complaining about the ruined piece).';
        }
        $lines[] = 'Never mention Breakable Equipment System, BES, meters, or other game mechanics.';

        $states = $this->currentStates($context, $turn->gamets);
        foreach ($states as $state) {
            $line = 'Broken this fight for ' . $state['name'] . ': ' . self::formatItems($state['items']);
            $lines[] = !empty($state['fight_over']) ? $line . ' (fight just ended).' : $line . '.';
        }

        $own = $turn->npcCharacterId === null ? null : ($states[self::KEY_PREFIX . $turn->npcCharacterId] ?? null);
        if ($banter && $own !== null && in_array($turn->turnKind(), self::BANTER_KINDS, true)) {
            $extra = '';
            $player = $states[self::KEY_PREFIX . 'player'] ?? null;
            if ($player !== null) {
                $extra = " The player's " . self::formatItems($player['items']) . ' also broke; you may mention that briefly.';
            }
            $lines[] = 'Your ' . self::formatItems($own['items']) . " broke during this fight. In this combat line, you may mention your ruined gear in character.{$extra} Keep it short. Do not mention mods, meters, or game menus.";
        }

        return $lines;
    }

    /**
     * Answers the after-battle turn the game half asks for with CHIM_API.RequestTurn: one short line about the
     * ruined gear, then the speaker's list is cleared. Skips it when Comment After Battle Ends is off.
     */
    private function answerTurn(PluginContext $context, TurnRequestedPayload $turn): TurnRequestedPayload
    {
        if ($turn->name() !== 'fight' || ($turn->details['phase'] ?? '') !== 'ended') {
            return $turn->skip('unknown_turn');
        }
        if ($context->setting('after_battle') !== true) {
            return $turn->skip('after_battle_off');
        }

        $key = self::KEY_PREFIX . $turn->speakerCharacterId;
        $items = trim((string) ($turn->details['items'] ?? ''));
        if ($items === '') {
            $state = $context->saveStore()->get($key, null);
            $items = is_array($state) ? self::formatItems(is_array($state['items'] ?? null) ? $state['items'] : []) : '';
        }
        if ($items === '') {
            return $turn->skip('no_broken_gear');
        }
        $context->saveStore()->delete($key);

        return $turn->speak(
            "The fight just ended. Your {$items} did not survive that fight. Make one short in-character comment about winning or surviving while complaining about that ruined gear. Do not mention mods, meters, or game menus.",
            ['situation' => "The fight is over. {$turn->speakerName}'s {$items} broke during it.", 'max_words' => 30],
        );
    }

    /**
     * Returns the broken-gear lists of the loaded save that belong to the current fight, by store key.
     *
     * @return array<string, array{name: string, items: list<string>, fight_over: bool, gamets: int}>
     */
    private function currentStates(PluginContext $context, int $gamets): array
    {
        $store = $context->saveStore();
        $states = [];
        foreach ($store->keys(self::KEY_PREFIX) as $key) {
            $state = $store->get($key, null);
            if (!is_array($state) || !is_array($state['items'] ?? null) || $state['items'] === []) {
                continue;
            }
            $age = $gamets - (int) ($state['gamets'] ?? 0);
            if ($age < 0 || $age > self::STALE_GAMETS) {
                continue;
            }
            $states[$key] = [
                'name' => (string) ($state['name'] ?? 'Someone'),
                'items' => array_values(array_map('strval', $state['items'])),
                'fight_over' => !empty($state['fight_over']),
                'gamets' => (int) $state['gamets'],
            ];
        }

        return $states;
    }

    /**
     * Returns the store key of one stored event character ({character_id} or {player}), or null.
     *
     * @param array<string, mixed> $character
     */
    private static function keyOf(array $character): ?string
    {
        $id = self::npcIdOf($character);
        if ($id !== null) {
            return self::KEY_PREFIX . $id;
        }
        if (!empty($character['player'])) {
            return self::KEY_PREFIX . 'player';
        }

        return null;
    }

    /**
     * Returns the NPC character id of one stored event character, or null for the player.
     *
     * @param array<string, mixed> $character
     */
    private static function npcIdOf(array $character): ?int
    {
        $id = $character['character_id'] ?? null;
        if (is_int($id) || (is_string($id) && ctype_digit($id))) {
            return (int) $id;
        }

        return null;
    }

    /**
     * Returns the name prompts use for one stored event character.
     *
     * @param array<string, mixed> $character
     */
    private function nameOf(PluginContext $context, array $character): string
    {
        $id = self::npcIdOf($character);
        if ($id !== null) {
            $npc = $context->core()->npcs()->get($id);
            return (string) ($npc['name'] ?? 'Someone');
        }

        return $context->core()->player()->summary()['name'] . ' (the player)';
    }

    /**
     * Joins item names as "A", "A and B" or "A, B and C".
     *
     * @param list<string> $items
     */
    private static function formatItems(array $items): string
    {
        $items = array_values(array_filter(array_map('trim', $items), static fn (string $item): bool => $item !== ''));
        if (count($items) <= 1) {
            return $items[0] ?? '';
        }
        $last = array_pop($items);

        return implode(', ', $items) . ' and ' . $last;
    }
}
