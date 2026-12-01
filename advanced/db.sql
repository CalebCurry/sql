-- DROP TABLE videos;
-- CREATE TABLE IF NOT EXISTS videos (
--   video_id uuid PRIMARY KEY DEFAULT uuidv7(),
--   title text NOT NULL,
--   metadata jsonb NOT NULL DEFAULT '{}',
--   thumbnail bytea,
--   video_path text,
--   deleted_at timestamptz
-- );
-- \set thumb `base64 -i pic.png`
-- INSERT INTO videos (title, metadata, thumbnail, video_path)
-- VALUES ('Git basics', 
--   '{"description": "An easy tutorial", "tags":["git", "github", "version control"]}',
--   decode(:'thumb', 'base64'),
--   'https://youtu.be/SExhUmE7OLA?si=nGZghKJ5IEz2qG7F'
-- );

-- image size and preview of bytes
-- SELECT title, length(thumbnail) AS byte_count, substring(thumbnail FROM 1 FOR 8) FROM videos LIMIT 5;

-- Recently deleted
-- SELECT title, deleted_at FROM videos
-- WHERE deleted_at IS NOT NULL
-- ORDER BY deleted_at DESC;

-- View to filter data
-- CREATE OR REPLACE view public_videos AS
-- SELECT  
--   video_id,
--   title, 
--   metadata, 
--   substring(thumbnail FROM 1 FOR 8) AS thumbnail_binary,
--   video_path
-- FROM videos
-- WHERE deleted_at IS NULL;

--  SELECT * FROM public_videos;

-- work with the uuid timestamp
-- SELECT title, video_id, uuid_extract_timestamp(video_id) AT TIME ZONE 'UTC' AS created_at
-- FROM videos
-- ORDER BY video_id ASC

-- Working with JSON

-- SELECT jsonb_pretty(metadata) FROM videos
-- LIMIT 1;
-- -- -> keeps json, ->> makes string
-- SELECT metadata -> 'tags' -> 0, metadata ->> 'tags' FROM videos;

-- grab any videos with 'git' tag
-- SELECT title, metadata -> 'tags' FROM videos WHERE metadata @> '{"tags": ["git"]}'

-- - search for exact value
-- SELECT title, metadata -> 'description'
-- FROM videos
-- WHERE metadata ->> 'description' = 'An easy tutorial'-

--SELECT jsonb_pretty(metadata -> 'sponsor' -> 'url') FROM videos

-- SELECT jsonb_pretty(metadata['sponsor']['url']) FROM videos
-- WHERE metadata -> 'sponsor' ->> 'url' = 'https://example.com/acme'

-- Updating JSON
-- SELECT video_id, metadata['sponsor'] FROM videos
-- -- WHERE metadata -> 'sponsor' ->> 'url' = 'https://example.com/acme';
-- WHERE video_id = '01a228da-60b9-7a45-b57f-a124fbac773b';

-- Changing JSON data
-- UPDATE videos
-- SET metadata = jsonb_set(metadata, '{sponsor,website2,false}', '"https://new.com"')
-- WHERE video_id = '01a228da-60b9-7a45-b57f-a124fbac773b';

-- delete values
-- UPDATE videos
-- SET metadata = metadata #- '{sponsor,website}'
-- WHERE video_id = '01a228da-60b9-7a45-b57f-a124fbac773b';

-- SELECT video_id, metadata['sponsor'] FROM videos
-- -- WHERE metadata -> 'sponsor' ->> 'url' = 'https://example.com/acme';
-- WHERE video_id = '01a228da-60b9-7a45-b57f-a124fbac773b';

-- SEARCHING
-- -- ILIKE and LIKE
-- SELECT title FROM videos WHERE title ILIKE '%postgre_';

-- Regular Expressions
-- Any title ending in #50 or other numbers
-- SELECT title FROM videos WHERE title ~ '#[0-9]+$';

-- Pulling out a number and sort by it
-- SELECT title,
--   substring(title FROM '#([0-9]+)$')::int AS episode
-- FROM videos 
-- WHERE title ~ '#[0-9]+$'
-- ORDER BY episode DESC;

-- Full text search (match words)
-- SELECT to_tsvector('english', 'learn Indexing tables and learning how indexes make queries fast');

-- SELECT title FROM videos WHERE title ILIKE '%explaining%';

-- SELECT title FROM videos
-- WHERE to_tsvector('english', title) @@
-- websearch_to_tsquery('english', 'explaining -index or tutorial')

-- Shortcut 
-- SELECT title FROM videos
-- WHERE title @@ 'explaining index';

-- SELECT title FROM videos
-- WHERE title @@ to_tsquery('explaining | pointers');

-- fuzzy search
-- CREATE EXTENSION IF NOT EXISTS pg_trgm;
-- SELECT similarity('pointers', 'pointers');

--SELECT title FROM videos WHERE title %> 'pointrs';

-- SELECT title FROM videos WHERE title %> 'pointrs' OR title @@ 'pointrs';

-- B tree index
-- a sorted copy of a column that points back to the original row
-- ORDER BY, WHERE, >, LIKE
-- SELECT title FROM videos
-- WHERE title = 'Git basics';

-- EXPLAIN SELECT title FROM videos
-- WHERE title = 'Git basics';

-- CREATE INDEX video_title_idx ON videos (title);

-- EXPLAIN SELECT title, metadata FROM videos
-- WHERE title = 'Git basics';

-- Sort Key (2 column index)
-- CREATE INDEX table_level_title_idx ON videos ((metadata ->> 'level'), title);

-- EXPLAIN SELECT title FROM videos
-- WHERE metadata ->> 'level' = 'beginner'
-- ORDER BY title DESC;

-- INCLUDE
-- CREATE INDEX video_title_include_path_idx ON videos (title) INCLUDE (video_path);

-- SELECT title, video_path FROM videos
-- WHERE title = 'Git basics';

-- EXPLAIN SELECT title, video_path FROM videos
-- WHERE title = 'Git basics';

-- Partial index
-- create a separate index with where
-- CREATE INDEX live_videos_idx ON videos (video_id) WHERE deleted_at IS NULL;

-- EXPLAIN SELECT title FROM videos
-- WHERE deleted_at IS NULL
-- ORDER BY video_id

-- GIN index
-- EXPLAIN SELECT title FROM videos WHERE 'pointrs' <% title;
-- CREATE INDEX video_title_gin_idx ON videos USING gin (title gin_trgm_ops);

-- Stored procedures 
CREATE OR REPLACE PROCEDURE purge_deleted_videos(older_than interval)
LANGUAGE plpgsql
AS $$
DECLARE
  removed integer;
BEGIN
  IF older_than < interval '7 days' THEN
    RAISE EXCEPTION 'Refusing to purge videos deleted less than 7 days ago (asked for %)', older_than;
  END IF;

  DELETE FROM videos
  WHERE deleted_at < now() - older_than;

  GET DIAGNOSTICS removed = ROW_COUNT;
  RAISE NOTICE 'Permanently deleted % videos', removed;
END;
$$;

CALL purge_deleted_videos(interval '30 days'); 
