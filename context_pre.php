<?php

require_once __DIR__ . DIRECTORY_SEPARATOR . 'lib' . DIRECTORY_SEPARATOR . 'chim_bes.php';

if (!chimBesIsEnabled()) {
    return;
}

$turn = chimBesTurnInstruction();
if ($turn === '') {
    return;
}

if (function_exists('chimRegisterPromptInjection')) {
    chimRegisterPromptInjection('prompt_bottom', 'chim_bes.turn_instruction', $turn, 70);
    return;
}

if (!isset($GLOBALS['HERIKA_PERS'])) {
    $GLOBALS['HERIKA_PERS'] = '';
}
$GLOBALS['HERIKA_PERS'] .= "\n" . $turn;
