CREATE SCHEMA IF NOT EXISTS plugins;

CREATE TABLE IF NOT EXISTS plugins.chim_bes_settings (
    setting_key TEXT PRIMARY KEY,
    setting_value TEXT NOT NULL DEFAULT '',
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS plugins.chim_bes_actor_state (
    actor_name TEXT PRIMARY KEY,
    items TEXT NOT NULL DEFAULT '',
    pending_after_battle BOOLEAN NOT NULL DEFAULT FALSE,
    in_combat BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO plugins.chim_bes_settings (setting_key, setting_value)
VALUES
    ('enabled', 'true'),
    ('combat_banter', 'true'),
    ('after_battle', 'true')
ON CONFLICT (setting_key) DO NOTHING;
