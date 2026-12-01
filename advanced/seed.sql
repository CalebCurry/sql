-- Seed data for the videos table.
--
-- Run from this folder (so pic.png can be found):
--   cd cs/sql/advanced
--   psql -U postgres -d <your_db> -f seed.sql
--
-- It creates the table only if missing and never deletes existing rows, so
-- running it twice adds a second batch of 1,008 rows. Uncomment the TRUNCATE
-- below if you want a clean table each time.

CREATE TABLE IF NOT EXISTS videos (
  video_id uuid PRIMARY KEY DEFAULT uuidv7(),
  title text NOT NULL,
  metadata jsonb NOT NULL DEFAULT '{}',
  thumbnail bytea,
  video_path text,
  deleted_at timestamptz
);

-- TRUNCATE videos;

-- Load pic.png so some rows get a real thumbnail (macOS base64 syntax).
\set thumb `base64 -i pic.png`

BEGIN;

-- 1. Hand-written rows: realistic and easy to recognize in query results.
INSERT INTO videos (title, metadata, thumbnail, video_path, deleted_at)
VALUES
  ('Git basics',
   '{"description": "An easy tutorial", "tags": ["git", "github", "version control"], "duration_seconds": 742, "views": 15230, "level": "beginner"}',
   decode(:'thumb', 'base64'), 'https://youtu.be/SExhUmE7OLA', NULL),
  ('SQL joins explained',
   '{"description": "Inner, left, right and full joins with diagrams", "tags": ["sql", "postgres", "joins"], "duration_seconds": 1310, "views": 48211, "level": "beginner"}',
   decode(:'thumb', 'base64'), 'https://example.com/videos/sql-joins.mp4', NULL),
  ('Window functions in Postgres',
   '{"description": "ROW_NUMBER, RANK, LAG and running totals", "tags": ["sql", "postgres", "window functions"], "duration_seconds": 1876, "views": 22904, "level": "advanced"}',
   decode(:'thumb', 'base64'), 'https://example.com/videos/window-functions.mp4', NULL),
  ('JSONB deep dive',
   '{"description": "Storing and querying JSON in Postgres", "tags": ["postgres", "jsonb", "json"], "duration_seconds": 2105, "views": 9817, "level": "advanced", "sponsor": {"name": "Acme Cloud", "url": "https://example.com/acme"}}',
   decode(:'thumb', 'base64'), 'https://example.com/videos/jsonb.mp4', NULL),
  ('Indexes and EXPLAIN',
   '{"description": "Why your query is slow and how to fix it", "tags": ["postgres", "performance", "indexes"], "duration_seconds": 1544, "views": 31877, "level": "intermediate"}',
   NULL, 'https://example.com/videos/indexes.mp4', NULL),
  ('Intro to C pointers',
   '{"description": "Pointers without the pain", "tags": ["c", "pointers", "memory"], "duration_seconds": 1188, "views": 57340, "level": "beginner"}',
   decode(:'thumb', 'base64'), 'https://example.com/videos/c-pointers.mp4', NULL),
  ('Old draft: transactions',
   '{"description": "Unfinished draft, replaced by a newer video", "tags": ["postgres", "transactions"], "duration_seconds": 300, "views": 12, "level": "intermediate"}',
   NULL, NULL, now() - interval '30 days'),
  ('Untitled upload',
   '{}',
   NULL, NULL, now() - interval '2 days');

-- 2. Bulk rows: 1,000 generated videos for pagination, filtering and
--    performance practice. About 1 in 3 has a thumbnail, about 1 in 20
--    is soft-deleted, and some are missing optional metadata keys.
INSERT INTO videos (title, metadata, thumbnail, video_path, deleted_at)
SELECT
  format('%s %s #%s', t.topic, t.kind, n),
  jsonb_strip_nulls(jsonb_build_object(
    'description', format('Part %s of the %s series', n, t.topic),
    'tags', to_jsonb(t.tags),
    'duration_seconds', 120 + (n * 37) % 3480,
    'views', (n * 7919) % 100000,
    'level', (ARRAY['beginner', 'intermediate', 'advanced'])[1 + n % 3],
    'published_at', to_char(now() - make_interval(days => n % 730), 'YYYY-MM-DD'),
    'language', CASE WHEN n % 10 = 0 THEN NULL ELSE (ARRAY['en', 'en', 'en', 'es', 'de'])[1 + n % 5] END
  )),
  CASE WHEN n % 3 = 0 THEN decode(:'thumb', 'base64') END,
  CASE WHEN n % 25 = 0 THEN NULL ELSE format('https://example.com/videos/%s.mp4', n) END,
  CASE WHEN n % 20 = 0 THEN now() - make_interval(days => n % 90) END
FROM generate_series(1, 1000) AS n
CROSS JOIN LATERAL (
  SELECT
    (ARRAY['SQL', 'Postgres', 'Git', 'C', 'C++', 'Python', 'JavaScript', 'Linux'])[1 + n % 8] AS topic,
    (ARRAY['tutorial', 'crash course', 'tips', 'project', 'Q&A'])[1 + (n / 8) % 5] AS kind,
    CASE n % 8
      WHEN 0 THEN ARRAY['sql', 'databases']
      WHEN 1 THEN ARRAY['postgres', 'databases', 'sql']
      WHEN 2 THEN ARRAY['git', 'github', 'version control']
      WHEN 3 THEN ARRAY['c', 'systems']
      WHEN 4 THEN ARRAY['cpp', 'systems', 'oop']
      WHEN 5 THEN ARRAY['python', 'scripting']
      WHEN 6 THEN ARRAY['javascript', 'web']
      ELSE        ARRAY['linux', 'terminal', 'bash']
    END AS tags
) AS t;

COMMIT;

-- Quick check
SELECT count(*) AS total,
       count(*) FILTER (WHERE deleted_at IS NOT NULL) AS deleted,
       count(thumbnail) AS with_thumbnail
FROM videos;
