-- Local config only. Profile fixtures remain scoped to rollback-only tests.
INSERT INTO app_private.app_config (platform, channel)
VALUES ('ios', 'dev'), ('android', 'dev')
ON CONFLICT (platform, channel) DO NOTHING;
