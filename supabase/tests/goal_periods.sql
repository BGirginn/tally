BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(13);

SELECT results_eq(
  $$SELECT * FROM app_private.goal_window(DATE '2026-01-31', NULL, 'month', true, 1, DATE '2026-02-28')$$,
  $$VALUES (DATE '2026-02-28', DATE '2026-03-31')$$,
  'a monthly target clamps in February and returns to the original anchor in March'
);
SELECT results_eq(
  $$SELECT * FROM app_private.goal_window(DATE '2024-02-29', NULL, 'year', true, 1, DATE '2027-12-01')$$,
  $$VALUES (DATE '2027-02-28', DATE '2028-02-29')$$,
  'a yearly target returns to leap day after intervening short Februaries'
);
SELECT results_eq(
  $$SELECT * FROM app_private.goal_window(DATE '2026-12-09', NULL, 'week', true, 1, DATE '2026-12-11')$$,
  $$VALUES (DATE '2026-12-09', DATE '2026-12-14')$$,
  'an initial partial week closes at the configured local week boundary'
);
SELECT results_eq(
  $$SELECT * FROM app_private.goal_window(DATE '2026-12-09', DATE '2026-12-16', 'week', true, 1, DATE '2026-12-15')$$,
  $$VALUES (DATE '2026-12-14', DATE '2026-12-16')$$,
  'an explicit stop date clips the last recurrence'
);
SELECT is_empty(
  $$SELECT * FROM app_private.goal_window(DATE '2026-12-09', DATE '2026-12-16', 'custom', false, 1, DATE '2026-12-16')$$,
  'custom window excludes the end date'
);
SELECT is_empty(
  $$SELECT * FROM app_private.goal_window(DATE '2026-12-09', NULL, 'day', true, 1, DATE '2026-12-08')$$,
  'days before the goal starts have no window'
);
SELECT throws_ok(
  $$SELECT * FROM app_private.goal_window(DATE '2026-12-09', NULL, 'custom', false, 1, DATE '2026-12-09')$$,
  '22023', NULL, 'a custom window requires an end'
);
SELECT results_eq(
  $$SELECT * FROM app_private.evaluate_goal(0, false, 'lte', 10, NULL, true)$$,
  $$VALUES (NULL::numeric, 'no_data'::text)$$,
  'closed cap with absent observations is not a success'
);
SELECT results_eq(
  $$SELECT * FROM app_private.evaluate_goal(0, true, 'lte', 10, NULL, true)$$,
  $$VALUES (NULL::numeric, 'completed'::text)$$,
  'a real zero can satisfy a closed cap'
);
SELECT results_eq(
  $$SELECT * FROM app_private.evaluate_goal(2.1, true, 'lte', 2, NULL, false)$$,
  $$VALUES (NULL::numeric, 'at_risk'::text)$$,
  'an open cap already crossed is at risk'
);
SELECT results_eq(
  $$SELECT * FROM app_private.evaluate_goal(2, true, 'between', 1, 2, true)$$,
  $$VALUES (NULL::numeric, 'completed'::text)$$,
  'between includes the high endpoint'
);
SELECT results_eq(
  $$SELECT * FROM app_private.evaluate_goal(999, true, 'gte', 10, NULL, false)$$,
  $$VALUES (1::numeric, 'on_track'::text)$$,
  'open minimum clamps the displayed progress to one'
);
SELECT results_eq(
  $$SELECT * FROM app_private.evaluate_goal(0, true, 'gte', 0, NULL, true)$$,
  $$VALUES (NULL::numeric, 'completed'::text)$$,
  'a zero minimum never divides by zero'
);
SELECT * FROM finish();
ROLLBACK;
