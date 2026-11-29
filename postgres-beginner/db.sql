-- Start fresh: deletes all tables, their data, and the view that depends on them
DROP TABLE IF EXISTS comments, videos, channels CASCADE;

CREATE TABLE IF NOT EXISTS channels (
  channel_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  handle text NOT NULL UNIQUE,
  email text NOT NULL UNIQUE,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS videos (
  video_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title text NOT NULL,
  description text,
  duration_sec integer CHECK (duration_sec > 0),
  slug text NOT NULL UNIQUE CHECK (length(slug) BETWEEN 1 AND 50),
  channel_id integer NOT NULL REFERENCES channels (channel_id)
    ON DELETE CASCADE 
);

-- DROP TABLE comments;
CREATE TABLE IF NOT EXISTS comments (
  comment_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  channel_id integer REFERENCES channels (channel_id)
    ON DELETE SET NULL, 
  video_id integer NOT NULL REFERENCES videos (video_id)
    ON DELETE CASCADE,
  reply_to integer REFERENCES comments (comment_id)
    ON DELETE CASCADE,
  body text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (channel_id, video_id, created_at)
);

-- DROP VIEW IF EXISTS comment_threads;

-- join across 3+ tables
CREATE OR REPLACE VIEW comment_threads AS
SELECT   
  v.video_id,
  co.comment_id, 
  v.title AS video, 
  uploader.handle AS uploader,
  coalesce(c.handle, '(channel deleted)') AS commenter, 
  co.body AS comment,
  parent.body AS parent_comment,
  parent_channel.handle AS parent_commenter

FROM comments co
LEFT JOIN channels c
  ON co.channel_id = c.channel_id
JOIN videos v
  ON v.video_id = co.video_id
JOIN channels uploader
  ON v.channel_id = uploader.channel_id
LEFT JOIN comments parent
  ON co.reply_to = parent.comment_id
LEFT JOIN channels parent_channel
  ON parent.channel_id = parent_channel.channel_id;


DROP INDEX IF EXISTS comments_video_id_idx;
CREATE INDEX IF NOT EXISTS comments_video_id_idx ON comments(video_id) include (body);