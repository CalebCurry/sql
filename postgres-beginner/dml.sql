-- join across 2 tables
-- Every video with the handle of the channel that uploaded it
-- SELECT v.title AS video, c.handle AS channel
-- FROM videos v
-- JOIN channels c
-- ON v.channel_id = c.channel_id

-- left join across 2 tables
-- Every channel with its videos, and "(no videos)" for channels without any
-- SELECT c.handle AS channel, coalesce(v.title, '(no videos)') AS video
-- FROM channels c
-- LEFT JOIN videos v
-- ON v.channel_id = c.channel_id

-- all comments with the commenter's username
-- Every comment and who wrote it, and "(channel deleted)" if that channel is gone
-- a comment can be on a video even if the channel was deleted
-- SELECT coalesce(c.handle, '(channel deleted)') as commenter, co.body as comment
-- FROM comments co
-- LEFT JOIN channels c
--   ON co.channel_id = c.channel_id;

-- SEE DDL for join across 3+ tables
-- Let's use it as a view now:
-- One comment, looked up by its id through the view
-- SELECT * FROM comment_threads
-- WHERE comment_id = 1712;

-- Performance
-- Shows how Postgres finds one video's comments (index or full scan) and how long it took
-- EXPLAIN ANALYZE SELECT video_id, body FROM comments WHERE video_id = 5;
-- Same for looking up one comment by its primary key
-- EXPLAIN ANALYZE SELECT * FROM comments WHERE comment_id = 200;

-- SELECT first
-- The first row of the view, to see what columns it has
SELECT * FROM comment_threads LIMIT 1;

-- Pagination
-- Page 1 and page 2 of comment ids, 10 per page
SELECT comment_id FROM comment_threads ORDER BY comment_id LIMIT 10 OFFSET 0;
SELECT comment_id FROM comment_threads ORDER BY comment_id LIMIT 10 OFFSET 10;

-- Filtering
-- The ids of comments written by channels that were deleted
SELECT comment_id FROM comment_threads 
WHERE commenter = '(channel deleted)'; 
-- WHERE commenter != '(channel deleted)'; 
-- WHERE commenter <> '(channel deleted)'; 

-- Counting Rows
-- How many comments came from deleted channels
SELECT count(*) FROM comment_threads
WHERE commenter = '(channel deleted)'; 

-- Group by
-- For each video, how many comments came from deleted channels
-- Counting all comments on a video where the channel is deleted
SELECT count(*), video FROM comment_threads
WHERE commenter = '(channel deleted)'
GROUP BY video; -- This is by TITLE (see view, we add ID in later example)

-- Count all the comments on each video and how many unique users contributed
-- For 5 videos: total comments and how many different channels commented, ignoring deleted channels
-- how many users engaged in the comments
-- DISTINCT 
-- WHERE happens before grouping
-- common to group by something unique
-- columns need to be in the group by or in an aggregate function
SELECT 
  video_id,
  video, 
  count(*) AS comment_count,
  count(DISTINCT commenter) AS commenter_count
FROM comment_threads
WHERE commenter <> '(channel deleted)'
GROUP BY video_id, video
LIMIT 5;

-- FILTER filters per count
-- Total comments, top-level comments and replies across the whole site
-- simple filter example
-- count of all comments
-- count of comment replies
SELECT 
  count(*) AS comment_count,
  count(*) FILTER(WHERE parent_comment IS NULL) AS top_level_count,
  count(*) FILTER(WHERE parent_comment IS NOT NULL) AS reply_count 
FROM comment_threads;

-- Counting number of repeating video titles
-- Titles used by more than one video, and how many videos use each
-- WHERE runs BEFORE group by
-- HAVING run AFTER group by
SELECT title, COUNT(*) AS video_count
FROM videos
GROUP BY title
HAVING count(*) > 1
LIMIT 5;

-- LIKE and ILIKE 
-- Cooking titles (any case) used by more than one video
-- WHERE vs HAVING
/* so we might have a title with cooking but it 
doesnt get in the final result as it only has 1 video titled that
*/

SELECT title, COUNT(*) AS video_count
FROM videos
WHERE title ILIKE '%cooking%' -- this is what goes in to the count (filters rows)
GROUP BY title
HAVING count(*) > 1; -- this is what goes in to the final table result (filters the groups)


-- Ordering data
-- Comment and commenter counts per video, most comments first
SELECT 
  video_id,
  video, 
  count(*) AS comment_count,
  count(DISTINCT commenter) AS commenter_count
FROM comment_threads
WHERE commenter <> '(channel deleted)'
GROUP BY video_id, video
ORDER BY comment_count DESC, commenter_count ASC;

-- Skipping nulls
-- Top 5 videos by comments, with top-level and reply counts and a Hot/Warm/Cold label
-- replies 
-- CASE
SELECT 
  video_id,
  video, 
  count(*) AS comment_count,
  count(DISTINCT commenter) AS commenter_count,
  count(*) FILTER(WHERE parent_comment IS NULL) AS top_level_count,
  count(*) FILTER(WHERE parent_comment IS NOT NULL) AS reply_count,
  CASE
    WHEN count(*) >= 30 THEN 'Hot'
    WHEN count(*) >= 10 THEN 'Warm'
    ELSE 'Cold'
  END AS activity  
FROM comment_threads
WHERE commenter <> '(channel deleted)'
GROUP BY video_id, video
-- HAVING count(*) >= 30 filter by only groups that are hot (repeating case condition)
ORDER BY comment_count DESC, commenter_count ASC
LIMIT 5;

-- CTE
-- Same stats as above, named video_stats, then only the Hot videos
WITH video_stats AS (
SELECT 
  video_id,
  video, 
  count(*) AS comment_count,
  count(DISTINCT commenter) AS commenter_count,
  count(*) FILTER(WHERE parent_comment IS NULL) AS top_level_count,
  count(*) FILTER(WHERE parent_comment IS NOT NULL) AS reply_count,
  CASE
    WHEN count(*) >= 30 THEN 'Hot'
    WHEN count(*) >= 10 THEN 'Warm'
    ELSE 'Cold'
  END AS activity  
FROM comment_threads
WHERE commenter <> '(channel deleted)'
GROUP BY video_id, video
)
SELECT *
FROM video_stats
WHERE activity = 'Hot'
ORDER BY comment_count DESC, commenter_count ASC
LIMIT 5;

-- Activity over time
-- comments per day
-- The first 3 days and how many comments were posted on each
SELECT created_at::date AS day, count(*) AS comment_count
FROM comments
GROUP BY day
ORDER BY day
LIMIT 3;

-- comments per month
-- The first 3 months and how many comments were posted in each
SELECT date_trunc('month', created_at)::date AS month, count(*) AS comment_count
FROM comments
GROUP BY month
ORDER BY month
LIMIT 3;