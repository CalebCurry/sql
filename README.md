# SQL

SQL examples from my videos.

## postgres-beginner

A small video platform database: channels upload videos, and channels comment on videos (with replies).

| File | What it does |
| --- | --- |
| `db.sql` | Creates the tables, a view and an index. Drops the old ones first, so it deletes any existing data. |
| `seed.sql` | Fills the tables with sample channels, videos and comments. |
| `dml.sql` | The queries from the video: joins, filtering, grouping, `HAVING`, `CASE`, a CTE and activity over time. |

Run them in order from `psql`, inside the `postgres-beginner` folder:

```
\i db.sql
\i seed.sql
\i dml.sql
```

Tested on PostgreSQL 19.
