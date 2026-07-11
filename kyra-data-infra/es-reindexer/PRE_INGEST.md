# Analytics Index Setup

This document describes the steps required to prepare the analytics index used for reporting and dashboards.

The process consists of four stages:

1. Create the destination index.
2. Create the enrich policy.
3. Build the ingest pipeline.
4. Execute the enrich policy and reindex the data.
   1. This step is executed by the *sch-reindex* docker image.

The reindex process uses the following configuration values:

| Environment Variable | Value |
|----------------------|-------|
| `CATALOG_ENRICH_POLICY` | `catalog_policy` |
| `SOURCE_INDEX` | `trackers` |
| `DEST_INDEX` | `book_trackers_extended` |
| `TRACKERS_INGEST_PIPELINE` | `book_trackers_ext_ingest` |

---

# 1. Create the Analytics Index

Delete the destination index if it already exists.

```http
DELETE /book_trackers_extended
```

Create the index with the desired mappings.

```http
PUT /book_trackers_extended
{
  "mappings": {
    "dynamic": true,
    "properties": {
      "trackerId": { "type": "keyword" },
      "username": { "type": "keyword" },
      "format": { "type": "keyword" },
      "status": { "type": "keyword" },
      "rating": { "type": "integer" },
      "startDate": { "type": "date" },
      "dropDate": { "type": "date" },
      "dropInDays": { "type": "integer" },
      "finishDate": { "type": "date" },
      "finishInDays": { "type": "integer" },
      "loveRating": { "type": "integer" },
      "plotRating": { "type": "integer" },
      "endingRating": { "type": "integer" },
      "reaction": { "type": "keyword" },
      "favouriteCharacter": { "type": "keyword" },
      "favouriteShipCharA": { "type": "keyword" },
      "favouriteShipCharB": { "type": "keyword" },
      "favouriteChapters": { "type": "keyword" },
      "created": { "type": "date" },
      "modified": { "type": "date" },
      "bookId": { "type": "keyword" },
      "bookISBN": { "type": "keyword" },
      "bookTitle": { "type": "keyword" },
      "bookGenres": { "type": "keyword" },
      "bookTropes": { "type": "keyword" },
      "bookAuthors": { "type": "keyword" }
    }
  }
}
```

---

# 2. Create the Enrich Policy

The enrich policy allows Elasticsearch to enrich tracker documents with book metadata stored in the `catalog` index.

Create the policy:

```http
PUT /_enrich/policy/catalog_policy
{
  "match": {
    "indices": "catalog",
    "match_field": "bookId",
    "enrich_fields": [
      "bookId",
      "isbn",
      "title",
      "genres",
      "tropes",
      "authors"
    ]
  }
}
```

## Verify the source mapping

Before executing the policy, verify that the source index contains the expected fields.

```http
GET /catalog/_mapping
```

## Build the enrich index

After creating or modifying the policy, execute it.

```http
POST /_enrich/policy/catalog_policy/_execute
```

> **Important**
>
> Every time the `catalog` index changes, the enrich policy must be executed again so that Elasticsearch rebuilds the internal enrich index.
> 
> This is the first step from the script inside the sch-reindex docker image.
---

# 3. Create the Ingest Pipeline

The ingest pipeline enriches each tracker document and transforms it into a flattened analytics document.

Its responsibilities are:

- Enrich tracker documents with book information.
- Flatten nested book properties.
- Flatten rating information.
- Normalize favourite ships.
- Calculate reading durations.

Create the pipeline:

```http
PUT _ingest/pipeline/book_trackers_ext_ingest
{
  "description": "Enrich trackers with book details and property flattening",
  "processors": [
    {
      "enrich": {
        "policy_name": "catalog_policy",
        "field": "bookId",
        "target_field": "book"
      }
    },
    {
      "script": {
        "source": """
          // Flatten book information
          if (ctx.book != null) {
            ctx.bookId = ctx.book.bookId;
            ctx.bookISBN = ctx.book.isbn;
            ctx.bookTitle = ctx.book.title;
            ctx.bookGenres = ctx.book.genres;
            ctx.bookTropes = ctx.book.tropes;
            ctx.bookAuthors = ctx.book.authors;
            ctx.remove('book');
          }

          // Flatten ratings
          if (ctx.criteriaRatings != null) {
            ctx.loveRating = ctx.criteriaRatings.love;
            ctx.plotRating = ctx.criteriaRatings.plot;
            ctx.endingRating = ctx.criteriaRatings.ending;
            ctx.remove('criteriaRatings');
          }

          // Normalize favourite ship
          def a = null;
          def b = null;

          if (ctx.favouriteShip != null) {
            a = ctx.favouriteShip.characterA;
            b = ctx.favouriteShip.characterB;
          }

          ctx.remove('favouriteShip');

          if (a != null && b != null) {
            if (a.compareTo(b) <= 0) {
              ctx.favouriteShipCharA = a;
              ctx.favouriteShipCharB = b;
            } else {
              ctx.favouriteShipCharA = b;
              ctx.favouriteShipCharB = a;
            }
          } else {
            ctx.favouriteShipCharA = a;
            ctx.favouriteShipCharB = b;
          }

          // Calculate reading duration
          def start = ctx.startDate != null ? Instant.parse(ctx.startDate).toEpochMilli() : null;
          def finish = ctx.finishDate != null ? Instant.parse(ctx.finishDate).toEpochMilli() : null;
          def drop = ctx.dropDate != null ? Instant.parse(ctx.dropDate).toEpochMilli() : null;

          def DAY = 86400000;
          
          // Time finish - start
          if (start != null && finish != null) {
            ctx.finishInDays = (finish - start) / DAY;
          }
      
          // Time drop - start
          if (start != null && drop != null) {
            ctx.dropInDays = (drop - start) / DAY;
          }
        """
      }
    }
  ]
}
```

---

# 4. Execute the Reindex

Once the destination index, enrich policy and ingest pipeline have been created, reindex the tracker data.

```http
POST /_reindex
{
  "source": {
    "index": "trackers"
  },
  "dest": {
    "index": "book_trackers_extended",
    "pipeline": "enrich_trackers_extended"
  }
}
```

The ingest pipeline will automatically:

- enrich each document using the catalog index,
- flatten nested structures,
- calculate derived fields,
- write the transformed document into the analytics index.

> **Important**
>
> This is the second and final step from the script inside the sch-reindex docker image.
---


---

# Verification

## Verify the source mapping

```http
GET /trackers/_mapping
```

## Verify the source data

```http
POST /trackers/_search
```

## Verify the analytics index content

```http
POST /book_trackers_extended/_search
```

---