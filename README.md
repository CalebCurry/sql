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

### Run it in Docker

From the `postgres-beginner` folder, this starts Postgres 19 and loads `db.sql` and `seed.sql` the first time it starts:

```bash
docker run -d --name postgres-beginner -e POSTGRES_PASSWORD=postgres \
  -v "$PWD/db.sql:/docker-entrypoint-initdb.d/1-db.sql" \
  -v "$PWD/seed.sql:/docker-entrypoint-initdb.d/2-seed.sql" \
  -v "$PWD:/sql" postgres:19
```

Then open `psql` inside it and run the queries:

```bash
docker exec -it -w /sql postgres-beginner psql -U postgres
```

```
\i dml.sql
```

On Windows PowerShell, use `${PWD}` instead of `$PWD`, and put the command on one line.

Delete the container (and its data) when you're done:

```bash
docker rm -f postgres-beginner
```
