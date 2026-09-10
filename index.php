<?php

$enginePath = dirname(__DIR__, 2) . DIRECTORY_SEPARATOR;
if (file_exists($enginePath . 'conf.php')) {
    require_once $enginePath . 'conf.php';
}
if (file_exists($enginePath . 'lib' . DIRECTORY_SEPARATOR . 'core' . DIRECTORY_SEPARATOR . 'bootstrap.php')) {
    require_once $enginePath . 'lib' . DIRECTORY_SEPARATOR . 'core' . DIRECTORY_SEPARATOR . 'bootstrap.php';
}

require_once __DIR__ . DIRECTORY_SEPARATOR . 'lib' . DIRECTORY_SEPARATOR . 'chim_bes.php';

$message = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    chimBesSaveSettings([
        'enabled' => isset($_POST['enabled']),
        'combat_banter' => isset($_POST['combat_banter']),
        'after_battle' => isset($_POST['after_battle']),
    ]);
    $message = 'Settings saved.';
}

$settings = chimBesGetSettings();

function chimBesChecked($value): string
{
    return !empty($value) ? 'checked' : '';
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <title>CHIM-BES</title>
    <style>
        body { font-family: Segoe UI, sans-serif; background: #101418; color: #eee; margin: 2rem; max-width: 720px; }
        a { color: #8ec8ff; }
        .card { background: #1b2229; border: 1px solid #2c3640; border-radius: 8px; padding: 1.25rem 1.5rem; }
        label { display: block; margin: 0.75rem 0; }
        button { background: #2f6fed; color: #fff; border: 0; border-radius: 6px; padding: 0.55rem 1rem; cursor: pointer; }
        .ok { color: #9fd89f; }
        code { background: #0d1116; padding: 0.1rem 0.35rem; border-radius: 4px; }
        .hint { color: #9aa7b3; font-size: 0.9rem; }
    </style>
</head>
<body>
    <h1>CHIM-BES</h1>
    <p>Breakable Equipment System markers for CHIM. Followers and the player send an <code>infoaction</code> when gear breaks. Enemies are ignored.</p>
    <?php if ($message !== ''): ?>
        <p class="ok"><?php echo htmlspecialchars($message, ENT_QUOTES, 'UTF-8'); ?></p>
    <?php endif; ?>
    <form method="post" class="card">
        <label>
            <input type="checkbox" name="enabled" value="1" <?php echo chimBesChecked($settings['enabled']); ?>>
            Enable CHIM-BES
        </label>
        <label>
            <input type="checkbox" name="combat_banter" value="1" <?php echo chimBesChecked($settings['combat_banter']); ?>>
            Add broken-gear comments to combat banter
            <span class="hint">When on, NPCs can mention their own shattered armor (and the player's, if it broke) during fight chatter.</span>
        </label>
        <label>
            <input type="checkbox" name="after_battle" value="1" <?php echo chimBesChecked($settings['after_battle']); ?>>
            Comment after battle ends
            <span class="hint">When on, a follower whose gear broke can speak once combat ends, e.g. "We won... but my boots were destroyed!"</span>
        </label>
        <p>
            <button type="submit">Save</button>
        </p>
    </form>
    <div class="card" style="margin-top:1rem;">
        <h2>What it listens for</h2>
        <p>Papyrus sends <code>infoaction</code> lines like <code>Lydia's Iron Armor has broken.</code> plus a structured <code>bes_broken@...</code> marker. That state stays on the actor until the fight is over.</p>
        <p>After-battle lines are requested from the game when a follower leaves combat with broken gear. If this page has that toggle off, CHIM will not treat that request as a spoken comment.</p>
    </div>
</body>
</html>
