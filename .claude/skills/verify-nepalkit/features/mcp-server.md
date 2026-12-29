# MCP server

`nepalkit-mcp` is a stdio Model Context Protocol server bundled at `Contents/Helpers/nepalkit-mcp`. Assistants call its tools to convert dates, count and add days, find festivals and holidays, and get tithis, from the same data as the app. It needs no running app and reads no user data, so the store-less copy answers as the release does. *Proven 2026-12-29.*

## Sub-features

- `mcp-initialize` negotiates the protocol version and returns server info and instructions.
- `mcp-tools-list` lists `ad_to_bs`, `bs_to_ad`, `today_bs`, `days_between`, `add_days`, `festival_date`, `upcoming_festivals`, `tithi` and `next_tithi`.
- `mcp-convert` converts in both directions.
- `mcp-calendar-tools` counts and adds days, finds festivals, and gives tithis.
- `mcp-range` rejects dates outside 1975–2084 BS with a tool error, not a crash.

## How to get to it (user POV)

- `claude mcp add --scope user nepalkit -- /Applications/NepalKit.app/Contents/Helpers/nepalkit-mcp`, then ask Claude.
- An entry in Claude Desktop's `claude_desktop_config.json`.

## Driving it with nkv

Preconditions:

- A current run, because `$N mcp` uses that copy's helper. The helper never touches the app or its data.

- **List.** Run `$N mcp '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'`. Line 1 has `protocolVersion` "2025-06-18" and `serverInfo` `{"name":"nepalkit","version":"1.0.0"}`; line 2 lists the nine tools in the order above.
- **AD to BS.** Run `$N mcp '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"ad_to_bs","arguments":{"date":"2027-01-15"}}}'`. The `content[0].text` JSON has `bs.formatted` "1 Magh 2083" and `weekday` "Friday".
- **BS to AD.** Run the same with `"name":"bs_to_ad","arguments":{"date":"2083-10-01"}`. `ad.formatted` is "15 January 2027".
- **Today.** `today_bs` `{}` gives today with `time_zone` "Nepal Time (UTC+05:45)". On a day with observances, conversions add `festivals` and `public_holidays`. Converting a 2084 date adds `provisional` true and a `note`; the calendar tools give only `isProvisional`.
- **Calendar tools.** Send several requests in one call, one JSON argument each:
  - `days_between` `{"from":"2026-12-16","to":"2027-01-15","calendar":"ad"}` gives `{"days" : 30}`.
  - `add_days` `{"date":"2083-09-04","days":10}` gives `bikramSambatText` "14 Poush 2083".
  - `festival_date` `{"name":"Maghe Sankranti"}` gives "1 Magh 2083" while that day is ahead. So does the gazette's spelling, `माघे सङ्क्रान्ति`.
  - `tithi` `{"date":"2027-01-15","calendar":"ad"}` gives the same day as `{"date":"2083-10-01"}`.
  - `upcoming_festivals` `{"count":2}` and `next_tithi` `{"paksha":"shukla","day":15,"count":2}` each give an array of two days.
- **Out of range.** `ad_to_bs` `{"date":"1900-01-01"}` gives `isError` true and "1900-01-01 AD is outside the supported range, 1975–2084 BS (1918-04-13 to 2028-04-12 AD)." `tithi` `{"date":"2090-01-01"}` gives "NepalKit's calendar covers 1975 through 2084 BS."
- **Proof.** Pipe the output to `tee build/verify/evidence/<run>/mcp.jsonl`. Exit code 0 and one reply per request with an `id`.

## Gotchas

- `days_between`, `add_days` and `tithi` read dates as Bikram Sambat unless you pass `"calendar":"ad"`. `ad_to_bs` and `bs_to_ad` take no such argument.
- The first reply line is always `initialize`. Read from line 2.
- The tool's result is JSON inside a string (`content[0].text`). Parse it twice. Conversion tools use snake_case keys (`bs.formatted`); the calendar tools use camelCase (`bikramSambatText`).
- Every tool's "today" is Nepal Time, whatever the Settings time zone. If the copy's Settings follow the Mac's time zone, its menu bar can differ from `today_bs` around midnight.
- The copy's helper is ad-hoc signed and unsandboxed, unlike the release's sandboxed one. It opens no files, so answers match, but this can't prove the release helper's sandbox.
- The helper in `/Applications/NepalKit.app` is the release build. Drive the copy's helper (`$N mcp`) to prove a change in this checkout.
