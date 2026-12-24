import Foundation
import SQLite3
import Darwin

/// Reads metadata only. No writes, migrations, message bodies, log parsing, or title matching.
struct SessionReader {
    let home: URL
    init(home: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")) {
        self.home = home
    }

    enum Failure: Error { case notFound, busy, schema }

    private func path(_ name: String) -> URL { home.appendingPathComponent(name) }

    // This desktop build publishes active_chat_turns. Check the latest turn as well:
    // old interrupted turns can stay "inProgress" after the app is killed.
    static let query = """
        WITH live(thread_id) AS (
          SELECT thread_id FROM desk.active_chat_turns
          UNION
          SELECT id FROM state.threads WHERE source = 'cli' AND archived = 0
        )
        SELECT t.id
          FROM live a
          CROSS JOIN state.threads t ON t.id = a.thread_id
          CROSS JOIN main.thread_turns h ON h.thread_id = a.thread_id
            AND h.rollout_ordinal = (
              SELECT last.rollout_ordinal FROM main.thread_turns last
              WHERE last.thread_id = a.thread_id ORDER BY last.rollout_ordinal DESC LIMIT 1
            )
        WHERE t.archived = 0
          AND t.thread_source IN ('user', 'agent_forked_thread', 'agent_created_thread')
          AND t.source IN ('vscode','cli','{"custom":"chatgpt"}','{"custom":"atlas"}')
          AND h.status = 'inProgress' AND h.completed_at IS NULL
          AND NOT EXISTS (SELECT 1 FROM desk.automation_runs r WHERE r.thread_id = t.id)
          AND NOT EXISTS (SELECT 1 FROM desk.local_heartbeat_runs b
                          WHERE b.thread_id = t.id AND b.turn_id = h.turn_id)
        """

    /// A writer lock is held while the local Codex worker owns a thread. Check it only
    /// after finding an active turn, since idle chat tabs can retain their locks.
    private func hasWriter(_ id: String) -> Bool {
        guard UUID(uuidString: id) != nil else { return false }
        let fd = open(path("thread-writer-locks/\(id).lock").path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        if flock(fd, LOCK_SH | LOCK_NB) == 0 {
            flock(fd, LOCK_UN)
            return false
        }
        return errno == EWOULDBLOCK
    }

    func count() throws -> Int {
        let history = path("thread_history_1.sqlite")
        let state = path("state_5.sqlite")
        let desktop = path("sqlite/codex.db")
        guard [history, state, desktop].allSatisfy({ FileManager.default.fileExists(atPath: $0.path) })
        else { throw Failure.notFound }
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        func check(_ rc: Int32) throws {
            if rc == SQLITE_BUSY || rc == SQLITE_LOCKED { throw Failure.busy }
            if rc != SQLITE_OK { throw Failure.schema }
        }
        try check(sqlite3_open_v2(history.path, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_NOMUTEX, nil))
        sqlite3_busy_timeout(db, 160)
        try check(sqlite3_exec(db, "PRAGMA trusted_schema=OFF; PRAGMA query_only=ON;", nil, nil, nil))
        for (name, url) in [("state", state), ("desk", desktop)] {
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            try check(sqlite3_prepare_v2(db, "ATTACH DATABASE ?1 AS \(name)", -1, &stmt, nil))
            let uri = url.absoluteString + "?mode=ro"
            try check(sqlite3_bind_text(stmt, 1, uri, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self)))
            let rc = sqlite3_step(stmt)
            if rc != SQLITE_DONE { try check(rc) }
            guard sqlite3_db_readonly(db, name) == 1 else { throw Failure.schema }
        }
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        try check(sqlite3_prepare_v2(db, Self.query, -1, &statement, nil))
        var result = 0
        while true {
            let rc = sqlite3_step(statement)
            if rc == SQLITE_DONE { return result }
            guard rc == SQLITE_ROW else { try check(rc); throw Failure.schema }
            if let value = sqlite3_column_text(statement, 0), hasWriter(String(cString: value)) {
                result += 1
            }
        }
    }
}
