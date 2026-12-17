package archive

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"

	qt "github.com/Pythia-Software/query-table/backends/go"
)

// cachedCall is apiCall naming a result-cache policy.
func cachedCall(t *testing.T, server *Server, token, path, policy string, body any) *httptest.ResponseRecorder {
	t.Helper()
	payload, err := json.Marshal(body)
	if err != nil {
		t.Fatal(err)
	}
	request := queryFixtureHTTPRequest(http.MethodPost, path, bytes.NewReader(payload))
	request.Header.Set("Authorization", "Bearer "+token)
	if policy != "" {
		request.Header.Set(resultCacheHeader, policy)
	}
	w := httptest.NewRecorder()
	server.ServeHTTP(w, request)
	return w
}

// The rules of docs/result-cache.md, on a domain whose data state and
// failures the test sets.
func TestResultCachePolicies(t *testing.T) {
	catalog, config := testCatalog(t)
	server := testServer(t, config, catalog)
	stamp, builds, broken := "1", 0, false
	domain := registerResultDomain(&resultDomain{name: "test", version: "1", maxAge: time.Hour,
		stamp: func(_ context.Context, _ *Server, scope string) (string, error) {
			return stamp + strings.TrimPrefix(scope, "all"), nil
		},
		build: func(ctx context.Context, _ *Server, replay []byte, _ time.Time) ([]byte, error) {
			if err := ctx.Err(); err != nil {
				return nil, err
			}
			if broken {
				return nil, errors.New("cannot compute")
			}
			builds++
			return fmt.Appendf(nil, `{"request":%q,"build":%d}`, replay, builds), nil
		},
		fail: func(w http.ResponseWriter, err error) { writeError(w, err, 500) }})
	t.Cleanup(func() { delete(resultDomains, "test") })
	ask := func(policy, replay string, clock bool) (string, string) {
		t.Helper()
		r := httptest.NewRequest(http.MethodPost, "/test", nil)
		if policy != "" {
			r.Header.Set(resultCacheHeader, policy)
		}
		w := httptest.NewRecorder()
		server.serveResult(w, r, domain, resultRequest{replay: []byte(replay), scope: "all", clock: clock})
		if w.Code != 200 {
			return "", fmt.Sprint(w.Code)
		}
		var body struct{ Build int }
		if err := json.Unmarshal(w.Body.Bytes(), &body); err != nil {
			t.Fatal(err, w.Body.String())
		}
		return w.Header().Get(resultCacheHeader), fmt.Sprint(body.Build)
	}
	expect := func(what, policy, replay, state, build string) {
		t.Helper()
		if gotState, gotBuild := ask(policy, replay, false); gotState != state || gotBuild != build {
			t.Fatalf("%s: policy %q answered %s from build %s, want %s from build %s", what, policy, gotState, gotBuild, state, build)
		}
	}
	// No policy: computed, and nothing is stored.
	expect("no policy", "", "a", "live", "1")
	expect("nothing stored", resultCached, "a", "live", "2")
	// Stored and fresh: every policy but live serves it.
	expect("fresh", resultCached, "a", "fresh", "2")
	expect("fresh", resultFresh, "a", "fresh", "2")
	expect("live", resultLive, "a", "live", "3")
	expect("another request", resultFresh, "b", "live", "4")
	// The data changed: cached serves the stale entry and queues a refresh,
	// fresh computes.
	stamp = "2"
	expect("stale", resultCached, "a", "stale", "3")
	if !server.refreshResult(t.Context()) || builds != 5 {
		t.Fatalf("refresher did not rebuild the entry a request was answered with: %d builds", builds)
	}
	expect("refreshed", resultCached, "a", "fresh", "5")
	expect("stale", resultFresh, "b", "live", "6")
	// Under load, or when computing fails, fresh falls back to the stale entry.
	stamp = "3"
	held := make([]func(), 0, heavyQueries.limit)
	for range heavyQueries.limit {
		release, err := heavyQueries.acquire(t.Context())
		if err != nil {
			t.Fatal(err)
		}
		held = append(held, release)
	}
	expect("busy", resultFresh, "a", "stale", "5")
	for _, release := range held {
		release()
	}
	broken = true
	expect("failing", resultFresh, "b", "stale", "6")
	if state, code := ask(resultFresh, "never stored", false); state != "" || code != "500" {
		t.Fatalf("a failure with nothing stored answered %s %s", state, code)
	}
	broken = false
	// The sweep finds stale entries no request has queued since, but only
	// those someone came back to: "b" was asked for only when first stored.
	for server.refreshResult(t.Context()) {
	}
	override(t, &resultReturnAfter, 0)
	override(t, &resultSettle, 0)
	if state, _ := ask(resultCached, "a", false); state != "fresh" {
		t.Fatal(state)
	}
	stamp = "4"
	server.sweepResults(t.Context(), time.Now())
	// Nothing is rebuilt once pages have stopped reading; the queue waits
	// for the next read.
	server.viewers.page.Store(time.Now().Add(-resultIdleAfter).UnixNano())
	if before := builds; server.refreshResult(t.Context()) || builds != before {
		t.Fatalf("refreshed for nobody: %d builds", builds-before)
	}
	server.viewers.page.Store(time.Now().UnixNano())
	before := builds
	for server.refreshResult(t.Context()) {
	}
	if builds != before+1 {
		t.Fatalf("sweep refreshed %d entries, want the one returned to", builds-before)
	}
	// A request that reads the clock goes stale by age alone.
	if state, _ := ask(resultCached, "clock", true); state != "live" {
		t.Fatal(state)
	}
	override(t, &domain.maxAge, -time.Second)
	if state, _ := ask(resultCached, "clock", true); state != "stale" {
		t.Fatalf("aged clock entry is %s", state)
	}
	expect("no clock", resultCached, "a", "fresh", fmt.Sprint(builds-1))
	// Age alone is no reason to rebuild an entry nobody is asking for: the
	// sweep leaves it, and the next request for it is answered with it, told
	// that it is stale, and has it rebuilt.
	for server.refreshResult(t.Context()) {
	}
	before = builds
	if server.sweepResults(t.Context(), time.Now()); server.refreshResult(t.Context()) || builds != before {
		t.Fatalf("the sweep queued an entry that had only aged: %d builds", builds-before)
	}
	if state, build := ask(resultCached, "clock", true); state != "stale" || build != fmt.Sprint(before) {
		t.Fatalf("an aged clock entry was served as %s from build %s", state, build)
	}
	if !server.refreshResult(t.Context()) || builds != before+1 {
		t.Fatalf("a request for an aged clock entry did not have it rebuilt: %d builds", builds-before)
	}
	if state, build := ask(resultFresh, "clock", true); state != "live" || build != fmt.Sprint(before+2) {
		t.Fatalf("a refresh of an aged clock entry answered %s from build %s", state, build)
	}
	// Data that keeps changing is not chased. The sweep queues what a change
	// left behind only once the data has stayed the same for resultSettle,
	// and each further change starts the wait again; an entry someone asks
	// for meanwhile is rebuilt at once.
	override(t, &resultSettle, time.Hour)
	changed := time.Now()
	swept := func(after time.Duration) int {
		t.Helper()
		server.sweepResults(t.Context(), changed.Add(after))
		before := builds
		for server.refreshResult(t.Context()) {
		}
		return builds - before
	}
	stamp = "5"
	if n := swept(0); n != 0 {
		t.Fatalf("the sweep rebuilt %d entries as soon as the data changed", n)
	}
	if state, _ := ask(resultCached, "a", false); state != "stale" || !server.refreshResult(t.Context()) {
		t.Fatalf("an entry asked for while the data settles was %s and not rebuilt", state)
	}
	stamp = "6"
	if n := swept(50*time.Minute) + swept(100*time.Minute); n != 0 {
		t.Fatalf("the sweep rebuilt %d entries within the wait a second change started", n)
	}
	if n := swept(111 * time.Minute); n != 2 {
		t.Fatalf("the sweep rebuilt %d entries once the data had settled, want the two returned to", n)
	}
	if n := swept(112 * time.Minute); n != 0 {
		t.Fatalf("the sweep rebuilt %d entries that were current", n)
	}
	// A build that fails is not tried again by every sweep: the entry waits
	// for a request, or for its data to change again.
	stamp, broken = "7", true
	tried := func(after time.Duration) (tries int) {
		t.Helper()
		server.sweepResults(t.Context(), changed.Add(after))
		for server.refreshResult(t.Context()) {
			tries++
		}
		return tries
	}
	if first, again := tried(4*time.Hour)+tried(6*time.Hour), tried(7*time.Hour); first != 2 || again != 0 {
		t.Fatalf("the sweep tried %d failing builds, then %d again with nothing changed", first, again)
	}
	if state, _ := ask(resultCached, "a", false); state != "stale" || !server.refreshResult(t.Context()) {
		t.Fatalf("a request for an entry whose build failed was %s and not queued", state)
	}
	stamp, broken = "8", false
	if n := swept(8*time.Hour) + swept(10*time.Hour); n != 2 {
		t.Fatalf("the sweep rebuilt %d entries after another change, want the two whose builds had failed", n)
	}
	// An entry stored when its request read another scope (by a build that
	// scoped it differently) is rebuilt for the scope the request reads now.
	narrowed := func() string {
		t.Helper()
		r := httptest.NewRequest(http.MethodPost, "/test", nil)
		r.Header.Set(resultCacheHeader, resultCached)
		w := httptest.NewRecorder()
		server.serveResult(w, r, domain, resultRequest{replay: []byte("scoped"), scope: "narrow"})
		return w.Header().Get(resultCacheHeader)
	}
	if state, _ := ask(resultCached, "scoped", false); state != "live" {
		t.Fatal(state)
	}
	if first, rebuilt, then := narrowed(), server.refreshResult(t.Context()), narrowed(); first != "stale" || !rebuilt || then != "fresh" {
		t.Fatalf("an entry stored under another scope was %s, then %s after its rebuild", first, then)
	}
	override(t, &resultSettle, 0)
	// The file outlives the process, and another version's entries are not served.
	_, stored := ask(resultCached, "a", false)
	catalog.closeResults()
	catalog.resultsOnce, catalog.resultStore = sync.Once{}, nil
	expect("reopened", resultCached, "a", "fresh", stored)
	override(t, &domain.version, "2")
	expect("new version", resultCached, "b", "live", fmt.Sprint(builds+1))
	// The sweep rebuilds the other version's entries, which no longer count
	// as stale, so that they are ready before they are asked for.
	server.sweepResults(t.Context(), time.Now())
	for server.refreshResult(t.Context()) {
	}
	expect("rebuilt for the new version", resultCached, "a", "fresh", fmt.Sprint(builds))
	// A build its request gave up on is finished when there is capacity:
	// nothing was stored to refresh, so the request itself is remembered.
	gone, cancel := context.WithCancel(t.Context())
	cancel()
	abandoned := httptest.NewRequest(http.MethodPost, "/test", nil).WithContext(gone)
	abandoned.Header.Set(resultCacheHeader, resultCached)
	server.serveResult(httptest.NewRecorder(), abandoned, domain, resultRequest{replay: []byte("slow"), scope: "all"})
	if !server.refreshResult(t.Context()) {
		t.Fatal("an abandoned build was not queued")
	}
	expect("abandoned, then built", resultCached, "slow", "fresh", fmt.Sprint(builds))
	// A wake-up is passed on only while entries wait, so idle refreshers sleep.
	cache := server.results()
	select {
	case <-cache.wake:
	default:
	}
	if cache.woke(); len(cache.wake) != 0 {
		t.Fatal("a refresher with nothing queued woke the next one")
	}
	cache.refreshSoon(domain.name, "a", true)
	<-cache.wake
	if cache.woke(); len(cache.wake) != 1 {
		t.Fatal("a refresher did not pass on a wake-up with entries waiting")
	}
	<-cache.wake
	server.refreshResult(t.Context())
	// Refreshes do not count as work someone is waiting for.
	release, err := heavyQueries.acquire(backgroundQuery(t.Context()))
	if err != nil || heavyQueries.interactive() != 0 {
		t.Fatal(err, heavyQueries.interactive())
	}
	asked, err := heavyQueries.acquire(t.Context())
	if err != nil || heavyQueries.interactive() != 1 {
		t.Fatal(err, heavyQueries.interactive())
	}
	release()
	asked()
	if heavyQueries.interactive() != 0 {
		t.Fatal(heavyQueries.interactive())
	}
	// The file belongs to one library: each has its own, and a file found
	// holding another library's entries is emptied rather than served.
	if own, other := resultCachePath(resultCacheIdentity(config)), resultCachePath("library:other:instance"); own == other || own != server.results().path {
		t.Fatalf("cache files: %s for this catalog, %s for another library", own, other)
	}
	if _, err := server.results().db.Exec(`UPDATE library SET identity='library:other:instance'`); err != nil {
		t.Fatal(err)
	}
	catalog.closeResults()
	catalog.resultsOnce, catalog.resultStore = sync.Once{}, nil
	expect("another library's file", resultCached, "b", "live", fmt.Sprint(builds+1))
	expect("stored again", resultCached, "b", "fresh", fmt.Sprint(builds))
	// Entries are dropped least recently used first once over the size limit.
	override(t, &resultCacheBytes, 1)
	server.results().trim()
	var left int
	if err := server.results().db.QueryRow(`SELECT COUNT(*) FROM entries`).Scan(&left); err != nil || left != 0 {
		t.Fatalf("%d entries left over the size limit, %v", left, err)
	}
}

// The Usage rows are rebuilt for a request to find ready, but only once the
// catalog is at rest and nobody is waiting.
func TestDerivedValuesAreRebuiltOnceAChangeSettles(t *testing.T) {
	catalog, config := libraryFixture(t)
	server := testServer(t, config, catalog)
	// current reports whether the Usage rows are computed for the catalog as it is.
	current := func() bool {
		t.Helper()
		if _, err := catalog.catalogVersion(t.Context()); err != nil {
			t.Fatal(err)
		}
		cache := &catalog.derived
		cache.mu.Lock()
		defer cache.mu.Unlock()
		for key, entry := range cache.entries {
			if strings.HasPrefix(key, "usage:") {
				return entry.version == cache.versions.generations.of(derivedKeyGeneration(key))
			}
		}
		return false
	}
	change := func(statement string) {
		t.Helper()
		if _, err := catalog.DB.Exec(statement); err != nil {
			t.Fatal(err)
		}
	}
	const rows, labels = `UPDATE workspaces SET title=title||'.' WHERE id='c'`, `UPDATE query_cache_generation SET value=value+1 WHERE id=1; UPDATE query_cache_domains SET value=value+1 WHERE name='labels'`
	var follower derivedFollower
	busy, free := func() bool { return false }, func() bool { return true }
	look := func(idle func() bool, want bool, what string) {
		t.Helper()
		if server.rebuildDerivedAfterChange(t.Context(), &follower, idle); current() != want {
			t.Fatalf("%s: Usage rows current = %v, want %v", what, !want, want)
		}
	}
	look(free, false, "first look after starting")
	look(busy, false, "a query is waiting")
	look(free, true, "at rest after starting")
	change(rows)
	look(free, false, "a change that has not settled")
	// An ingest repeats the version from before it began, which is not rest.
	catalog.ingestRuns.Add(1)
	look(free, false, "an ingest is running")
	look(free, false, "an ingest is still running")
	catalog.ingestRuns.Add(-1)
	look(free, false, "first look after the ingest")
	// Writes the rows do not read (labels) never hold them back.
	change(labels)
	look(free, true, "settled, while labels keep changing")
	// A stopped library is left alone.
	change(rows)
	look(free, false, "another change")
	catalog.catchUp.mu.Lock()
	catalog.catchUp.stopped = true
	catalog.catchUp.mu.Unlock()
	look(free, false, "the library is stopped")
	catalog.catchUp.mu.Lock()
	catalog.catchUp.stopped = false
	catalog.catchUp.mu.Unlock()
	look(free, true, "the library runs again")
	// A request waiting for a derived value counts as waiting, whoever builds it.
	attended := heavyQueries.attend()
	if heavyQueries.interactive() != 1 {
		t.Fatal(heavyQueries.interactive())
	}
	if attended(); heavyQueries.interactive() != 0 {
		t.Fatal(heavyQueries.interactive())
	}
}

func TestQueryResultStampNamesZoneAndBuild(t *testing.T) {
	at := time.Date(2026, 11, 10, 12, 0, 0, 0, time.UTC)
	zones := map[string]string{}
	for _, name := range []string{"America/Denver", "America/Phoenix", "Europe/London", "UTC"} {
		zone, err := time.LoadLocation(name)
		if err != nil {
			t.Skip(err)
		}
		override(t, &time.Local, zone)
		id := localZoneIdentity(at)
		if id != localZoneIdentity(at.AddDate(0, 5, 0)) {
			t.Fatalf("%s is another zone in summer: %s", name, id)
		}
		if other, taken := zones[id]; taken {
			t.Fatalf("%s and %s are both %s", name, other, id)
		}
		zones[id] = name
	}
	if buildIdentity() == "" || buildIdentity() == "unknown" {
		t.Fatal("the running program has no identity")
	}
}

// A card's query is one entry however often the page loads, is served
// without touching the catalog, and is recomputed after the data changes.
func TestQueryResultsAreCached(t *testing.T) {
	catalog, config := libraryFixture(t)
	server := testServer(t, config, catalog)
	request := func(now time.Time) qt.QueryRequestV3 {
		q := ungroupedRowsRequest(now)
		q.Result.Select = []string{"id", "title"}
		q.Result.OrderBy = []qt.OrderBy{{Field: "id", Dir: "asc"}}
		return q
	}
	const path = "/api/query/library/query-v3"
	first := cachedCall(t, server, config.APIToken, path, resultCached, request(time.UnixMilli(1_800_000_000_000)))
	if first.Code != 200 || first.Header().Get(resultCacheHeader) != "live" {
		t.Fatal(first.Code, first.Header(), first.Body.String())
	}
	again := cachedCall(t, server, config.APIToken, path, resultCached, request(time.UnixMilli(1_800_000_060_000)))
	if again.Header().Get(resultCacheHeader) != "fresh" || again.Body.String() != first.Body.String() || again.Header().Get(resultCacheBuiltHeader) == "" {
		t.Fatalf("second load: %v %s", again.Header(), again.Body.String())
	}
	// Without a policy the cache is neither read nor written.
	plain := cachedCall(t, server, config.APIToken, path, "", request(time.UnixMilli(1_800_000_120_000)))
	var result qt.QueryResultV3
	if err := json.Unmarshal(plain.Body.Bytes(), &result); err != nil || result.Now != 1_800_000_120_000 || len(result.Rows) == 0 {
		t.Fatalf("uncached request: %v %s", err, plain.Body.String())
	}
	if _, err := catalog.DB.Exec(`UPDATE workspaces SET title='Renamed' WHERE id='c'`); err != nil {
		t.Fatal(err)
	}
	stale := cachedCall(t, server, config.APIToken, path, resultCached, request(time.Now()))
	if stale.Header().Get(resultCacheHeader) != "stale" || stale.Body.String() != first.Body.String() {
		t.Fatalf("after a change: %v %s", stale.Header(), stale.Body.String())
	}
	if !server.refreshResult(t.Context()) {
		t.Fatal("nothing queued for refresh")
	}
	fresh := cachedCall(t, server, config.APIToken, path, resultCached, request(time.Now()))
	if fresh.Header().Get(resultCacheHeader) != "fresh" || !bytes.Contains(fresh.Body.Bytes(), []byte("Renamed")) {
		t.Fatalf("after the refresh: %v %s", fresh.Header(), titlesOf(fresh.Body.Bytes()))
	}
	// A table's pages are never stored: a long page, or one further in.
	for _, page := range [][2]int{{int(queryResultRows) + 1, 0}, {3, 3}} {
		table := request(time.Now())
		table.Result.Limit, table.Result.Offset = page[0], page[1]
		for range 2 {
			if w := cachedCall(t, server, config.APIToken, path, resultCached, table); w.Code != 200 || w.Header().Get(resultCacheHeader) != "live" {
				t.Fatalf("table page %v: %d %v", page, w.Code, w.Header())
			}
		}
	}
	// Errors are reported as before and never stored.
	bad := request(time.Now())
	bad.Result.Select = []string{"no_such_field"}
	for range 2 {
		if w := cachedCall(t, server, config.APIToken, path, resultCached, bad); w.Code == 200 || w.Header().Get(resultCacheHeader) != "" {
			t.Fatalf("invalid query: %d %v", w.Code, w.Header())
		}
	}
	// A saved setting the service applies itself is part of what an answer
	// was computed from: changing it leaves stored answers stale, and a
	// request for current ones computes.
	if _, err := catalog.DB.Exec(`INSERT INTO ui_preferences(key,value) VALUES(?,'{"gap":15,"counting":"agent"}')`, parallelismSettingsKey); err != nil {
		t.Fatal(err)
	}
	for _, want := range [][2]string{{resultCached, "stale"}, {resultFresh, "live"}, {resultCached, "fresh"}} {
		if w := cachedCall(t, server, config.APIToken, path, want[0], request(time.Now())); w.Header().Get(resultCacheHeader) != want[1] {
			t.Fatalf("after a saved setting, %s answered %s, want %s", want[0], w.Header().Get(resultCacheHeader), want[1])
		}
	}
	// A dataset read from a log outside the generation is stale once the
	// log gains a row, and nothing else is.
	calls := func() *httptest.ResponseRecorder {
		return cachedCall(t, server, config.APIToken, "/api/query/mcp_calls/query-v3", resultCached, ungroupedRowsRequest(time.Now()))
	}
	logCall := func() {
		if _, err := catalog.DB.Exec(`INSERT INTO mcp_calls(called_at,tool_name,arguments_json,status,duration_ms,response_bytes,estimated_output_tokens,truncated) VALUES(?,'search_conversations','{}','ok',1,1,1,0)`, time.Now().UTC().Format(time.RFC3339Nano)); err != nil {
			t.Fatal(err)
		}
	}
	logCall()
	for _, want := range []string{"live", "fresh"} {
		if w := calls(); w.Code != 200 || w.Header().Get(resultCacheHeader) != want {
			t.Fatalf("MCP calls: %d %v %s, want %s", w.Code, w.Header(), w.Body.String(), want)
		}
	}
	logCall()
	if w := calls(); w.Header().Get(resultCacheHeader) != "stale" {
		t.Fatalf("after an MCP call, the stored answer is %s", w.Header().Get(resultCacheHeader))
	}
	if w := cachedCall(t, server, config.APIToken, path, resultCached, request(time.Now())); w.Header().Get(resultCacheHeader) != "fresh" {
		t.Fatalf("an MCP call made Library answers %s", w.Header().Get(resultCacheHeader))
	}
	// A window relative to now is the same entry at any clock, and says so.
	for i, want := range []string{"live", "fresh"} {
		rolling := request(time.Now().Add(time.Duration(i) * time.Minute))
		rolling.Source.Where = []qt.WhereTerm{{Field: "activity_at", Op: ">=", Value: "-3650d"}}
		if w := cachedCall(t, server, config.APIToken, path, resultCached, rolling); w.Header().Get(resultCacheHeader) != want {
			t.Fatalf("rolling window, load %d: %d %v %s", i, w.Code, w.Header(), w.Body.String())
		}
	}
	// A window the client computed from its page load is one entry too, and
	// is computed for the clock of whoever builds it.
	var keys [2]string
	for i := range keys {
		now := time.UnixMilli(1_800_000_000_123 + int64(i)*61_000).UTC()
		body := fmt.Sprintf(`{"now":%d,"source":{"where":[{"field":"activity_at","op":">=","value":%q},{"field":"activity_at","op":"<","value":%q},{"field":"activity_at","op":">=","value":"2026-10-04T06:00:00.000Z"}]}}`,
			now.UnixMilli(), now.Add(-37*24*time.Hour).Format(clockInstantLayout), now.Format(clockInstantLayout))
		r, err := queryResultRequest("library", nil, []byte(body))
		if err != nil || !r.clock {
			t.Fatalf("page-load window: %+v %v", r, err)
		}
		keys[i] = r.key()
		var stored queryReplay
		var fields map[string]any
		if json.Unmarshal(r.replay, &stored) != nil || json.Unmarshal(stored.Body, &fields) != nil {
			t.Fatal(string(r.replay))
		}
		clockInstants(fields, now, false)
		restored, _ := json.Marshal(fields["source"])
		var original map[string]any
		_ = json.Unmarshal([]byte(body), &original)
		if want, _ := json.Marshal(original["source"]); string(restored) != string(want) {
			t.Fatalf("restored %s, want %s", restored, want)
		}
	}
	if keys[0] != keys[1] {
		t.Fatal("two page loads of one window are two entries")
	}
	if r, err := queryResultRequest("library", nil, []byte(`{"now":5,"source":{"where":[{"field":"activity_at","op":">=","value":"-7d"}]}}`)); err != nil || !r.clock || r.now.UnixMilli() != 5 {
		t.Fatalf("relative window: %+v %v", r, err)
	}
}

func titlesOf(body []byte) []any {
	var result qt.QueryResultV3
	_ = json.Unmarshal(body, &result)
	titles := []any{}
	for _, row := range result.Rows {
		titles = append(titles, row["id"], row["title"])
	}
	return titles
}
