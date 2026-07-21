# hardcover-mcp

[![CI](https://github.com/rickbassham/hardcover-mcp/actions/workflows/ci.yml/badge.svg)](https://github.com/rickbassham/hardcover-mcp/actions/workflows/ci.yml)
[![crates.io](https://img.shields.io/crates/v/hardcover-mcp.svg)](https://crates.io/crates/hardcover-mcp)
[![MIT licensed](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

An MCP (Model Context Protocol) server that lets AI assistants manage **your own** [Hardcover.app](https://hardcover.app) account: search the catalog, track reading statuses/ratings/progress, write reviews, manage lists, and keep a reading journal — all through the Hardcover GraphQL API.

## Install

### Quick install (recommended)

No developer tools required. The installer downloads the right pre-built binary for your machine, and can set up Claude Desktop for you (it will ask for your [API token](#getting-a-token)).

**macOS / Linux** — paste into Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/rickbassham/hardcover-mcp/main/scripts/install.sh | sh
```

**Windows** — paste into PowerShell:

```powershell
irm https://raw.githubusercontent.com/rickbassham/hardcover-mcp/main/scripts/install.ps1 | iex
```

Pre-built binaries for all platforms (macOS, Linux, Windows; x86_64 and arm64) are also attached to each [GitHub release](https://github.com/rickbassham/hardcover-mcp/releases).

### With cargo

```sh
cargo install hardcover-mcp
```

### From source

```sh
git clone https://github.com/rickbassham/hardcover-mcp.git
cd hardcover-mcp
cargo build --release
# binary at target/release/hardcover-mcp
```

## Getting a token

Generate an API token at [hardcover.app/account/api](https://hardcover.app/account/api). Tokens expire yearly and reset every January 1st — you'll need to regenerate and update it then. Treat the token like a password; keep it out of shell history and version control.

## Configuration

### Claude Code

```sh
claude mcp add hardcover --env HARDCOVER_API_TOKEN=YOUR_TOKEN -- hardcover-mcp
```

### Other MCP clients

```json
{
  "mcpServers": {
    "hardcover": {
      "command": "hardcover-mcp",
      "args": [],
      "env": {
        "HARDCOVER_API_TOKEN": "YOUR_TOKEN"
      }
    }
  }
}
```

## Tools

All parameters are required unless marked *optional*.

### Search & Catalog

| Tool | Parameters | Description |
| --- | --- | --- |
| `search` | `query`; `query_type` *(optional)*; `page` *(optional)*; `per_page` *(optional)* | Search Hardcover. `query_type` selects what to search: book (default), author, character, list, prompt, publisher, series, or user. |
| `get_book` | `id` *(optional)*; `slug` *(optional)* | Get a book's details (title, description, ratings, authors, series, genres/moods, cover, url) by Hardcover book id or slug. Provide exactly one of id or slug. |
| `get_book_editions` | `book_id` *(optional)*; `isbn` *(optional)*; `asin` *(optional)* | List editions of a book by book id, ISBN (10 or 13), or ASIN — ordered by popularity, up to 25 results. Provide exactly one of book_id, isbn, or asin. |
| `get_author` | `id` *(optional)*; `slug` *(optional)* | Get an author's details (name, bio, book count, birth/death year) and their top ~20 books by popularity, by Hardcover author id or slug. Provide exactly one of id or slug. |
| `get_series` | `id` *(optional)*; `slug` *(optional)* | Get a book series' details (name, author, book counts) and its books in series order, by Hardcover series id or slug. Provide exactly one of id or slug. |
| `get_trending_books` | `days` *(optional)*; `limit` *(optional)* | Get currently trending books on Hardcover over a look-back window in days (default 30). `limit` defaults to 10, max 25. |

### Your Library

| Tool | Parameters | Description |
| --- | --- | --- |
| `get_my_books` | `status` *(optional)*; `limit` *(optional)*; `offset` *(optional)* | List your library entries (newest first), optionally filtered by status. Returns a total count plus each book's status, rating, and latest reading progress. `limit` defaults to 20, max 100. |
| `set_book_status` | `book_id`; `status`; `rating` *(optional)*; `privacy` *(optional)* | Set a book's reading status in your library, creating the entry if it does not exist yet. Optionally set a rating (0-5 in 0.5 steps) and privacy. |
| `rate_book` | `book_id`; `rating` | Rate a book from 0 to 5 in 0.5 steps (e.g. 4.5). If the book is not yet in your library, a library entry is created with status "read". |
| `remove_book_from_library` | `book_id` | Remove a book from your library entirely, discarding its status, rating, progress, and review. |
| `update_reading_progress` | `book_id`; `pages` *(optional)*; `seconds` *(optional)*; `started_at` *(optional)*; `finished` *(optional)* | Update reading progress for a book already in your library: set pages read or audiobook seconds, optionally a start date (YYYY-MM-DD), and optionally mark it finished. Marking finished sets today as the finish date and moves the book to "read". |
| `write_review` | `book_id`; `review`; `contains_spoilers` *(optional)*; `rating` *(optional)* | Write or replace your review of a book, dated today. Blank lines separate paragraphs. Optionally flag spoilers or attach a rating. If the book is not yet in your library, a library entry is created with status "read". |

### Lists

| Tool | Parameters | Description |
| --- | --- | --- |
| `get_my_lists` | — | List your book lists (id, name, description, slug, privacy, ranked, book count). |
| `get_list` | `id` | Get a book list's details (name, description, privacy, ranked) and its books in order, by Hardcover list id. |
| `create_list` | `name`; `description` *(optional)*; `privacy` *(optional)*; `ranked` *(optional)* | Create a new book list. `privacy` defaults to public. `ranked` marks whether books on the list have an explicit order (default false). |
| `update_list` | `id`; `name` *(optional)*; `description` *(optional)*; `privacy` *(optional)*; `ranked` *(optional)* | Update a book list's name, description, privacy, or ranked setting. Provide at least one field to change. |
| `delete_list` | `id` | Permanently delete a book list. This does not affect the books themselves, only the list. |
| `add_book_to_list` | `list_id`; `book_id`; `position` *(optional)* | Add a book to a list. `position` is optional (leave unset to append). |
| `remove_book_from_list` | `list_id`; `book_id` | Remove a book from a list. |

### Journal

| Tool | Parameters | Description |
| --- | --- | --- |
| `get_journal_entries` | `book_id` *(optional)*; `limit` *(optional)* | List your reading journal entries (notes and quotes), newest first, optionally filtered to one book. `limit` defaults to 20, max 100. |
| `add_journal_entry` | `book_id`; `entry`; `kind` *(optional)*; `page` *(optional)*; `total_pages` *(optional)*; `privacy` *(optional)* | Add a reading journal entry (note or quote) for a book. `kind` defaults to note. `page`/`total_pages` optionally record reading progress at the time of the entry. |
| `delete_journal_entry` | `id` | Delete a reading journal entry by id. |

### Profile

| Tool | Parameters | Description |
| --- | --- | --- |
| `get_profile` | — | Get the authenticated user's Hardcover profile (id, username, name, book and follower counts, pro status). |

Status values: `want_to_read`, `currently_reading`, `read`, `paused`, `dnf`, `ignored`.
Privacy values: `public`, `followers`, `private`.
Ratings are 0–5 in 0.5 steps (e.g. 3.5).

## Notes

- The [Hardcover API](https://docs.hardcover.app) is in **beta** and rate-limited to **60 requests/minute**; batch related work and avoid tight loops.
- This server talks only to `api.hardcover.app` — no other network calls are made.
- Reviews are submitted as plain text (blank lines separate paragraphs) and converted internally to Hardcover's Slate JSON format.
- Every tool operates on the authenticated user's **own** account, per Hardcover's API access policy — there is no way to read or modify another user's data.

## Development

```sh
make help          # list all targets
make build          # cargo build
make test           # cargo test
make lint           # cargo clippy --all-targets -- -D warnings
make format          # cargo fmt
make format-check    # cargo fmt --check
./scripts/smoke.sh   # protocol smoke test (initialize + tools/list over stdio)
```

Releases are fully automated by [release-plz](https://release-plz.dev) via `.github/workflows/release.yml`: every merge to `main` updates a rolling release PR that bumps the version and changelog from conventional commits. Merging that release PR builds binaries for all six supported targets (macOS, Linux, Windows; x86_64 and arm64), runs tests, publishes to crates.io via [Trusted Publishing](https://crates.io/docs/trusted-publishing) (GitHub OIDC — no long-lived registry token), and creates the tag and GitHub release with the binaries attached. The install scripts in `scripts/` download from the latest release.

## License

MIT — see [LICENSE](LICENSE).
