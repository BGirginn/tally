BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION app_private.sync_entry_projection(owner_id uuid, target_id uuid)
RETURNS jsonb
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT jsonb_build_object(
    'entity_type', 'entry', 'revision', e.revision::text,
    'source', e.source, 'trust', CASE WHEN e.trust = 2 THEN 'T2_timer' ELSE 'T1_manual' END,
    'edited', e.edited_at IS NOT NULL,
    'record', jsonb_strip_nulls(jsonb_build_object(
      'id', e.id, 'tracker_id', e.tracker_id, 'occurred_at', to_char(e.occurred_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'timezone', e.tz, 'utc_offset_minutes', e.utc_offset_minutes, 'local_date', e.local_date,
      'capture_mode', e.source, 'time_origin', e.time_origin, 'note', e.note,
      'values', (
        SELECT jsonb_agg(jsonb_build_object(
          'metric_id', v.metric_id, 'type', v.kind, 'value', CASE v.kind
            WHEN 'boolean' THEN to_jsonb(v.value_bool)
            WHEN 'text' THEN to_jsonb(v.value_text)
            WHEN 'category' THEN to_jsonb(v.value_text)
            WHEN 'datetime' THEN to_jsonb(to_char(v.value_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'))
            ELSE to_jsonb(v.value_num::text) END
        ) ORDER BY v.metric_id)
        FROM app_data.entry_values v WHERE (v.user_id, v.entry_id) = (e.user_id, e.id)
      ),
      'segments', CASE WHEN e.source = 'timer' THEN (
        SELECT jsonb_agg(jsonb_build_object(
          'started_at', to_char(s.started_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
          'ended_at', to_char(s.ended_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
          'elapsed_ms', s.elapsed_ms
        ) ORDER BY s.ordinal)
        FROM app_data.timer_segments s WHERE (s.user_id, s.entry_id) = (e.user_id, e.id)
      ) END
    ))
  )
  FROM app_data.entries e
  WHERE e.user_id = owner_id AND e.id = target_id AND e.deleted_at IS NULL
    AND e.source IN ('manual', 'timer');
$$;

CREATE FUNCTION app_private.sync_tracker_projection(owner_id uuid, target_id uuid)
RETURNS jsonb
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT jsonb_build_object('entity_type', 'tracker', 'revision', t.version::text,
    'record', jsonb_strip_nulls(jsonb_build_object(
      'id', t.id, 'name', t.name, 'archived', t.archived_at IS NOT NULL,
      'sensitive', t.privacy_class = 'sensitive',
      'template_version', CASE WHEN template_revision IS NOT NULL THEN concat(template_id, ':', template_revision) END,
      'metrics', definitions.metrics
    )))
  FROM app_data.trackers t
  JOIN LATERAL (
    SELECT jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
      'id', d.id, 'key', d.key, 'label', d.label, 'type', d.kind,
      'required', d.required, 'sensitive', d.sensitive,
      'groupable', t.privacy_class = 'normal' AND NOT d.sensitive AND d.kind IN ('number','counter','duration','distance'),
      'aggregation', CASE d.kind WHEN 'mass' THEN 'avg' WHEN 'category' THEN 'count_by'
        WHEN 'text' THEN 'none' WHEN 'datetime' THEN 'last' WHEN 'boolean' THEN 'count_days'
        ELSE 'sum' END,
      'position', d.position, 'unit_display', d.unit_code, 'dimension_key', d.dimension_key,
      'precision', d.precision, 'minimum', d.min_value::text, 'maximum', d.max_value::text,
      'options', (
        SELECT jsonb_agg(jsonb_build_object('key', opt.key, 'label', opt.key) ORDER BY opt.position)
        FROM unnest(d.category_options) WITH ORDINALITY opt(key, position)
      )
    )) ORDER BY d.position) AS metrics
    FROM (
      SELECT m.id, m.key, m.kind, m.dimension_key, u.unit_code,
             r.label, r.required, r.sensitive, r.precision, r.min_value, r.max_value, r.category_options,
             row_number() OVER (ORDER BY m.key, m.id) - 1 AS position
      FROM app_data.metrics m
      JOIN LATERAL (
        SELECT * FROM app_data.metric_revisions rev
        WHERE rev.tracker_id = t.id AND rev.metric_id = m.id AND rev.tracker_version <= t.version
        ORDER BY rev.tracker_version DESC, rev.revision DESC LIMIT 1
      ) r ON true
      LEFT JOIN app_data.metric_units u ON u.kind = m.kind
      WHERE m.tracker_id = t.id
    ) d
  ) definitions ON definitions.metrics IS NOT NULL
  WHERE t.owner_user_id = owner_id AND t.id = target_id AND t.scope = 'user';
$$;

CREATE FUNCTION app_private.sync_goal_projection(owner_id uuid, target_id uuid)
RETURNS jsonb
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT jsonb_build_object('entity_type', 'goal', 'revision', r.revision::text,
    'record', jsonb_strip_nulls(jsonb_build_object(
      'id', g.id, 'tracker_id', g.tracker_id, 'metric_id', r.metric_id, 'aggregation', r.aggregation,
      'comparator', r.comparator, 'target', r.target::text, 'target_max', r.target_max::text,
      'period', r.period, 'start_date', r.starts_on, 'end_date_exclusive', r.stops_on,
      'recurrence', CASE WHEN r.repeats THEN 'repeat' ELSE 'none' END,
      'timezone', r.tz, 'week_start', r.week_start
    )))
  FROM app_data.goals g
  JOIN app_data.trackers t ON t.id = g.tracker_id AND t.owner_user_id = owner_id AND t.scope = 'user'
  JOIN app_data.goal_revisions r ON r.goal_id = g.id AND r.revision = g.latest_revision
  WHERE g.id = target_id AND g.archived_at IS NULL;
$$;

CREATE FUNCTION app_private.sync_share_projection(owner_id uuid, target_id uuid)
RETURNS jsonb
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT jsonb_build_object('entity_type', 'share', 'revision', g.access_epoch::text,
    'record', jsonb_build_object(
      'id', s.id, 'entry_id', s.entry_id, 'target_tracker_id', s.target_tracker_id,
      'access_epoch', membership.access_epoch::text, 'metric_bindings', chosen.bindings
    ))
  FROM app_data.entry_shares s
  JOIN app_data.groups g ON g.id = s.group_id
  JOIN app_data.memberships membership ON (membership.group_id, membership.user_id) = (s.group_id, s.user_id)
    AND membership.status = 'active' AND membership.join_epoch = s.join_epoch
  JOIN app_data.participations p ON (p.tracker_id, p.user_id) = (s.target_tracker_id, s.user_id) AND p.active
  JOIN app_data.entries e ON (e.user_id, e.id) = (s.user_id, s.entry_id) AND e.deleted_at IS NULL
    AND e.source IN ('manual', 'timer')
  JOIN LATERAL (
    SELECT jsonb_agg(jsonb_build_object('source_metric_id', b.source_metric_id,
      'target_metric_id', b.target_metric_id) ORDER BY b.source_metric_id) AS bindings
    FROM app_data.share_metric_bindings b
    JOIN app_private.eligible_metric_mappings m ON m.id = b.mapping_id
    JOIN app_data.entry_values v ON (v.user_id, v.entry_id, v.metric_id, v.metric_revision) =
      (b.user_id, b.entry_id, b.source_metric_id, m.source_revision)
    WHERE b.share_id = s.id
  ) chosen ON chosen.bindings IS NOT NULL
  WHERE s.id = target_id AND s.user_id = owner_id AND s.revoked_at IS NULL;
$$;

CREATE FUNCTION app_private.sync_personal_projection(
  owner_id uuid, target_type app_private.sync_entity_kind, target_id uuid
)
RETURNS jsonb
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT CASE target_type
    WHEN 'tracker' THEN app_private.sync_tracker_projection(owner_id, target_id)
    WHEN 'entry' THEN app_private.sync_entry_projection(owner_id, target_id)
    WHEN 'goal' THEN app_private.sync_goal_projection(owner_id, target_id)
    WHEN 'share' THEN app_private.sync_share_projection(owner_id, target_id)
  END;
$$;

CREATE FUNCTION app_private.read_sync_projection_page(device_id uuid, after_seq bigint, page_size integer)
RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  scanned jsonb := app_private.read_sync_change_page(device_id, after_seq, page_size);
BEGIN
  RETURN jsonb_set(scanned, '{changes}', (
    SELECT coalesce(jsonb_agg(
      CASE WHEN change->>'kind' = 'upsert' THEN jsonb_build_object(
        'kind', 'upsert', 'seq', change->>'seq', 'value', projection
      ) ELSE change END ORDER BY (change->>'seq')::bigint
    ), '[]'::jsonb)
    FROM jsonb_array_elements(scanned->'changes') AS events(change)
    LEFT JOIN LATERAL (
      SELECT app_private.sync_personal_projection(principal,
        (change->>'entity_type')::app_private.sync_entity_kind, (change->>'entity_id')::uuid) AS projection
      WHERE change->>'kind' = 'upsert'
    ) projected ON true
    WHERE change->>'kind' <> 'upsert' OR projection->>'revision' = change->>'revision'
  ));
END;
$$;

RESET ROLE;
COMMIT;
