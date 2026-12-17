# Result cache

The result cache is a small SQLite file that holds finished responses in the
form the frontend receives them. A page can be drawn from it without the
catalog being read at all, which is what keeps pages responsive on first load
and while the service is busy.

It is separate from the catalog on purpose. The in-memory caches are empty
after a restart, and a cache stored in the catalog still needs a catalog
connection, which is the resource that runs out under load.

- Code: `internal/archive/result_cache.go` (the mechanism, all of it),
  `internal/archive/query_result_cache.go` (the first domain),
  `web/src/result-cache.ts` (the frontend's rules).
- File: `<support dir>/result-cache/<hash of the library's identity>.sqlite3`,
  on this Mac rather than the library's drive. Deleting it is always safe.

## One file per library

The cache is part of a library, even though it is not stored with it. Each
library has its own file, named for the library's id and instance from its
descriptor (`resultCacheIdentity`):

- Two libraries never share a file, including two that are opened at the
  same path at different times (one drive name, different drives).
- A library keeps its file when its drive is mounted somewhere else.
- A restored library is a new instance, so it starts with an empty cache
  rather than answers computed from the catalog it replaced.
- The file records whose it is. If a file is ever found holding another
  library's entries, they are deleted before anything is served.
- A library that cannot be identified (its descriptor is unreadable or says
  it is a copy) gets no cache at all: every request is computed.

A catalog that is not a library, as in development and tests, is known by
its path instead.

## The rules

**1. Only a request that names a policy uses the cache.** The request header
`X-Pharos-Cache` is `cached`, `fresh` or `live`. Without it a request is
computed as before and nothing is stored.

**2. An entry is one request's response.** Its key is the request without its
clock, so every page load of one card is the same entry. Each entry records
the *stamp* of the data it was computed from and when it was computed.

**3. An entry is added whenever a response is computed under a policy.** It
is written after the response has been sent. Errors are never stored. A
request whose browser gave up before its answer was computed is remembered
and computed in the background, so the next load of that view has an answer
however long its query takes.

**4. An entry is *fresh* while its stamp is the current one**, and, if its
request reads the clock (a window ending now), while it is younger than the
domain's maximum age. Otherwise it is *stale*. Stale entries are kept and can
still be served; nothing is deleted when data changes.

**5. The policy decides between the stored answer and a live one:**

| Stored entry | `cached` | `fresh` | `live` |
|---|---|---|---|
| fresh | serve it | serve it | compute |
| stale | serve it, queue a refresh | compute; if the service is busy or computing fails, serve it and queue a refresh | compute |
| none | compute | compute | compute |

An entry is stored with the scope its request read (the argument of the
domain's stamp). When a build changes which scope a request reads, the first
request for a stored entry moves it to the new scope, and it is rebuilt there.

The response header `X-Pharos-Cache` says what happened (`fresh`, `stale` or
`live`) and `X-Pharos-Cache-Built` says when the body was computed.

**6. Stale entries are refreshed when there is capacity.** One background
refresher recomputes them, two at a time, and starts one only while no
interactive query is running or waiting (its own queries are marked as
background and not counted). Entries stored under another domain version
are rebuilt the same way. Entries a request was just answered with go first, in
the order they were asked for; after those, entries asked for in the last
three days whose data has changed since they were computed (their stamp is
no longer the current one), but only those someone came back to (asked for
again an hour or more after they were first stored). A filter tried once is
stored, and refreshed if it is asked for again, but creates no standing
background work.

The sweep waits for the data to settle. It queues the entries of a scope only
once that scope's stamp has been the same for 15 minutes (`resultSettle`), and
every further change starts the wait again; a service that has just started
waits the same time before its first round. Any write to a table behind the
cached views makes every entry of its scope stale, and one round of rebuilds
is minutes of CPU, nearly all of it (97% measured) to store the answer that
was already there. Without the wait, a library gaining a few messages every
few minutes was rebuilt continuously, each round stale before anyone saw it.
Fifteen minutes is the default interval of the scheduled index: a round
starts once an index has come and gone without writing anything, which is
when its answers will last. This delays only work nobody asked for. An entry
a request is answered with is queued at once, ahead of the sweep's, whether
or not the data has settled.

A background build that fails (an error, or a query that runs past the
two-minute limit) leaves the stale entry as it is. The sweep does not queue
that entry again until its data changes again; a request for it still does.

An entry that is stale only by age (a window ending now, over data that has
not changed) is rebuilt when it is asked for and not before. Rebuilding it
unasked only moves its window, which three times in four gives the same
answer, and doing that every ten minutes for every such entry kept more than
a core busy on a library nobody was looking at. The first request for it
after any length of time is answered with the stored body as *stale*, with
the time it was computed, and queues it at the front; the page follows up
until the rebuilt answer arrives (see "How the frontend chooses"). A person
is never shown an aged window as if it were current.

Nothing is rebuilt while nobody is looking. A page that has been hidden, or
out of the focused window, for three minutes stops refreshing by itself
(`web/src/page-idle.ts`): refreshes announced meanwhile are held and happen
once when the person returns. Five minutes after the last data read by a
page the refresher stops too, and its queue waits. During a long index every
answer is stale again within seconds, and rebuilding them took about a
quarter of the service's CPU for a window nobody was watching. The derived
values keep being rebuilt while either a page or the menu bar is reading;
the Mac app's menu bar stops asking for usage after three minutes without
keyboard or pointer input.

The same refresher keeps the derived values behind the answers ready. Some
datasets are computed in memory before any query over them can run (the
Usage rows take seconds, and half a minute after a restart). Every few
seconds the refresher looks at the catalog and recomputes the derived values
requested in the last half hour, and after a restart the Usage rows, so that
a request for a filter nobody has asked for before waits only for its own
query. It does so only when all of these hold:

- The data those values read is the same at two looks in a row. Writes they
  do not read (label commits, for the Usage rows) do not count.
- No ingest or projection batch is running, and the library has not been
  stopped.
- Nobody is waiting for a query, which is asked again before each value. A
  request waiting for a value the refresher is computing counts as waiting.
- Under population execution, a CPU slot is free.

It runs as the maintenance pass's cache warming does, at background I/O
priority. A rebuild that fails or is interrupted is tried again at the next
look. This needs the result cache: a library that has none (rule under "One
file per library") relies on the maintenance pass alone.

Rebuilding a stored answer nobody asked for (an entry the sweep found) reads
derived values without counting as a request for them, so those rebuilds do
not keep values warm that no person has asked for in half an hour. An answer
rebuilt because a page was just shown it does count.

**7. Entries leave by disuse or size.** An entry nobody asks for in 14 days
is dropped, and the least recently used go first once the file holds more
than 256 MB of bodies. An entry stored under another domain version is not
served.

## How the frontend chooses

`web/src/result-cache.ts` is the whole rule:

- **A page loading or revalidating its content asks `cached`.** Whatever is
  stored is drawn at once. A stale answer is shown with its real age (the
  card's "Last updated") and marked as refreshing; the page asks again after
  5, 15, 45 and 120 seconds, which costs one stored-row read each time, until
  the answer is fresh. A hidden or idle tab waits until it is looked at.
- **A person pressing a page's Refresh asks `fresh`.** Stored answers are used
  only while current; the rest are computed now, unless the service is busy.
  So does a refresh of one dataset (a saved setting, a finished backfill):
  something the person did changed what it holds. A tab coming back into
  focus and a new day ask `cached` (`refreshPolicy` in `dataset-refresh.ts`).
- **Changing a filter or control asks `cached`.** A combination seen before is
  drawn at once with its age; a new one is computed.
- **A person asking for one thing again asks `live`** (a card's own Refresh).
- **Work that only prepares content nobody is looking at** (prewarming the
  Card Library) asks `cached` and does not follow up.

A stored answer echoes the clock it was computed at, and the frontend checks
it against the request as it was asked then.

## Domains

A domain is one kind of response. Today there is one:

| Domain | What it stores | Stamp | Maximum age for clock-relative requests |
|---|---|---|---|
| `query-v3` | `POST /api/query/{dataset}/query-v3` responses | the dataset's cached-view generation (core, events or all; see `queryDatasetGeneration`), the service's time zone and the running build (an update can change an answer without changing a row) the saved settings the service applies itself (`queryResultSettings`: the Parallelism and Habits settings), and for MCP calls the newest logged call (`queryResultLedgers`: the call log is outside the generation, so an agent's calls do not make other views stale) | 10 minutes |

Query requests are made independent of the clock in two ways. `now` is left
out of the key. A filter value that is an instant a whole number of hours
from `now` (a window the client computed from its page load, such as "the
last 37 days") is stored as that distance, and put back for the clock of
whoever computes it. Calendar bounds such as the start of today stay as they
are, so those entries turn over once a day.

Card requests from Home and the Card Library use the cache, including the
cards drawn by a dashboard's own code: the policy travels on the request's
abort signal (`resultScope`), so code that only passes a signal down joins
without knowing about it. A view that joins a query-v3 answer to one computed live elsewhere
(Thinking's time of day and Waiting overview, beside `/api/thinking`) asks
for it live with `liveScope`, whose answers still count toward the page's
readiness.

Dashboards opened as pages use it for their charts and summary numbers.
Their three loading hooks (`useAnalysisResult`, `useMetrics` and Session
Shape's `useLoad`) load through `loadFollowing`, which asks under a policy,
shows what was served and replaces a stale answer in place. The readiness
indicator beside a chart or summary number says how old a stale answer is
and that it is being updated. When the page stops asking (after the last
retry, or because the follow-ups failed) the indicator says the results are
saved ones and to refresh, rather than that an update is coming. A current
answer counts as checked when it was loaded, whenever it was computed.

**Tables are never stored.** Their pages are large, each is read once, and
they must agree with each other. Two things keep them out: the table grid
makes its own abort signals, so it never carries a policy; and the service
answers a row request live whatever it asks for, unless it is a first page
of at most 50 rows (a card's short list). Session Shape's list of sessions
to read is loaded live for the same reason.

Dashboard content that does not come from `query-v3` (Thinking's fitted
estimates, factors, compactions and traces; Habits, Parallelism, Usage
history) is not stored yet. Thinking's counts, percentiles, periods and curves
come from `query-v3` and are stored like any dashboard's.

## Adding a domain

1. Register it:

   ```go
   var things = registerResultDomain(&resultDomain{
       name: "things", version: "1", maxAge: 10 * time.Minute,
       stamp: func(ctx context.Context, s *Server, scope string) (string, error) { … },
       build: func(ctx context.Context, s *Server, replay []byte, now time.Time) ([]byte, error) { … },
       fail:  func(w http.ResponseWriter, err error) { writeError(w, err, 500) },
   })
   ```

   - `stamp` names the state of the data the response reads. It must change
     whenever the response could, must survive a restart, and should be
     cheap: it is read on every cached request. Return an error when the
     state cannot be named; the request is then answered live.
   - `build` computes the response from `replay` alone. The refresher calls
     it with no HTTP request, so everything the response depends on (URL
     parameters, settings) has to be in `replay`.
   - Bump `version` when the response's shape or meaning changes.

2. In the handler, turn the request into a `resultRequest` (`replay`, the
   `scope` passed to `stamp`, and whether it reads the `clock`) and call
   `s.serveResult(w, r, things, request)`.

3. In the frontend, send `resultPolicyHeaders(policy)` with the request and
   read `resultServed(response.headers)`; use `followStale` if the view
   should catch up by itself.

Do not name a policy on a read that spans several requests which must agree
with each other, such as paging through rows and checking that the total did
not move. Entries are refreshed one by one, so such a read could mix answers
computed at different times. The writing study on Home is read this way and
stays outside the cache.

Keep per-person or per-session state out of a domain unless it is part of
`replay`: an entry is served to every request with the same key.

## What it does not do

- It does not make a first-ever request faster: nothing is stored yet.
- A development catalog (no library descriptor) is known only by its path:
  replace one with an older copy and its generation can later reach a number
  seen before. Delete the file after doing that. Libraries are not affected,
  because a restore changes their instance.
- It does not keep a window ending now moving while nobody asks for it. A
  page opened after more than ten minutes away draws its clock-relative
  answers as they were last computed, marked with their age, and replaces
  them as the refresher rebuilds them.
- The refresher does not make the work cheaper. After a change that touches
  every card, Home's entries take a few minutes to catch up, in the
  background, only while the service is otherwise idle, and only once the
  data has been still for 15 minutes. A page opened before then draws the
  stored answers as stale and has them rebuilt first.
- A stamp is as wide as its scope: a write to any table behind the cached
  views makes every entry of the scope stale, although most answers do not
  read that table. Narrower stamps (per dataset, from the tables it reads)
  would avoid most rebuilds, but a table left out of a dataset's list would
  serve a wrong answer as fresh, so they wait for a checked declaration of
  what each dataset reads.
