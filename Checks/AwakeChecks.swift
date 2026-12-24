import Foundation
import Darwin
import SQLite3

private var checks = 0
func expect(_ value: Bool, _ message: String) {
    if !value { FileHandle.standardError.write(Data("FAIL — \(message)\n".utf8)); exit(1) }
    checks += 1
}

final class FakePower: PowerSwitch {
    var disabled: Bool? = false
    var marked = false
    var writes = [Bool]()
    var failToMark = false
    var failToRestore = false
    var failToStart = false
    func mark() -> Bool { marked = !failToMark; return marked }
    func unmark() -> Bool { marked = false; return true }
    func setDisabled(_ value: Bool) -> Bool {
        expect(marked,"successful journal before changing power")
        writes.append(value)
        if (failToRestore && !value) || (failToStart && value) { return false }
        disabled = value
        return true
    }
}

func testLid() {
    let power = FakePower()
    let a = UUID(), b = UUID()
    let state = LidState(power)
    expect(power.writes.isEmpty, "no writes at boot")
    expect(state.request(true,from:a,now:0) == .held && power.marked,"start")
    expect(state.request(true,from:b,now:1) == .held && power.writes == [true],"second client")
    expect(state.request(false,from:a,now:2) == .held,"second client remains")
    expect(state.request(false,from:b,now:3) == .idle && power.writes == [true,false] && !power.marked,"last exit")
    _ = state.request(true,from:a,now:5)
    _ = state.request(true,from:a,now:20)
    expect(state.reconcile(now:38) == .held,"renewal")
    expect(state.reconcile(now:46) == .idle && power.disabled == false && !power.marked,"expired if UI hung")
    power.disabled = true
    let writes = power.writes.count
    expect(state.request(true,from:a,now:50) == .external,"external app")
    expect(state.request(false,from:a,now:51) == .idle && power.writes.count == writes && power.disabled == true,"external preserved")
    power.marked = true
    let restarted = LidState(power)
    expect(!power.marked && power.disabled == false,"crash recovery")
    power.failToMark = true
    expect(restarted.request(true,from:a,now:60) == .failure && power.disabled == false,"cannot journal")
    power.failToMark = false
    power.failToStart = true
    expect(restarted.request(true,from:a,now:61) == .failure && !power.marked,"cannot enable")
    power.failToStart = false
    _ = restarted.request(true,from:a,now:62)
    power.failToRestore = true
    expect(restarted.request(false,from:a,now:63) == .failure && power.marked,"retry marker")
    power.failToRestore = false
    expect(restarted.reconcile(now:64) == .idle && !power.marked && power.disabled == false,"recovered")
    power.disabled = nil
    expect(restarted.request(true,from:a,now:66) == .failure && !power.marked,"unknown initial setting")
    print("✓ Lid service, expiry, recovery, external state")
}

func testPolicy() {
    var screen = DisplayPolicy()
    func panel(_ shut:Bool,_ active:Bool,_ external:Bool,_ lit:Bool,_ time:Double) -> Bool {
        screen.request(closed:shut,active:active,hasExternal:external,panelLit:lit,now:time)
    }
    expect(!panel(false,true,false,true,0),"open lid")
    expect(!panel(true,false,false,true,1),"inactive")
    expect(!panel(true,true,true,true,2),"external display")
    expect(!panel(true,true,false,false,3),"panel already asleep")
    expect(panel(true,true,false,true,4),"closed lid, built-in only")
    expect(!panel(true,true,false,true,5),"no repeated requests")
    expect(!panel(false,true,false,true,6) && panel(true,true,false,true,7),"re-arm on reopening")
    func mode(_ jobs: Int, _ phone: Bool, _ timed: Bool = false, _ usb: Bool = true, _ enabled: Bool = true, _ power: BatteryInfo = BatteryInfo()) -> GuardReason {
        GuardReason.choose(enabled:enabled, sessions:jobs, phoneEnabled:usb, detected:phone, timed:timed, battery:power)
    }
    expect(mode(0,false) == .idle,"idle")
    expect(mode(2,false) == .work,"sessions")
    expect(mode(2,true) == .both,"combined")
    expect(mode(0,true) == .usb,"last task finished with phone")
    expect(mode(0,false,true) == .usb,"charge-only cable")
    expect(mode(0,true,true,false) == .idle,"phone toggle")
    expect(mode(3,true,true,false) == .work,"phone switch independent")
    expect(mode(1,true,true,true,false) == .off,"master")
    expect(mode(1,true,false,true,true,BatteryInfo(percent:10)) == .lowBattery,"battery safety")
    expect(mode(2,true,false,true,true,BatteryInfo(percent:5,plugged:true)) == .both,"on AC")
    expect(mode(1,true,false,true,true,BatteryInfo(criticalHeat:true)) == .hot,"thermal safety")
    expect(pluralSessions(1) == "1 сессия" && pluralSessions(11) == "11 сессий" && pluralSessions(22) == "22 сессии","RU")
    func android(_ vendor: Int, _ id: Int, _ name: String, _ labels: [String] = [], _ adb: Bool = false) -> Bool {
        PhoneDevice(vendor:vendor,product:id,name:name,interfaces:labels,adb:adb).isAndroid
    }
    expect(android(0x18d1,0x4ee1,""),"Pixel")
    expect(android(0x04e8,0x6860,""),"Samsung")
    expect(android(0x2717,12,"Redmi Note 11"),"Redmi")
    expect(android(0x22b8,12,"XT",["MTP"]),"MTP")
    expect(android(0x1234,0,"",[],true),"USB interface")
    expect(!android(0x04e8,0x1234,"Samsung Portable SSD T7"),"Samsung SSD")
    expect(!android(0x05ac,0x12a8,"iPhone"),"iPhone")
    expect(!android(0x2717,0x1234,"Xiaomi USB Hub"),"USB hub")
    expect(!android(0x1234,1,"Generic webcam"),"camera")
    print("✓ Sessions, phone, switches, timers, battery and heat")
}

func testReader() throws {
    let fm = FileManager.default, dir = fm.temporaryDirectory.appendingPathComponent("RedEyes test \(UUID())")
    let locks = dir.appendingPathComponent("thread-writer-locks")
    try fm.createDirectory(at:locks, withIntermediateDirectories:true)
    try fm.createDirectory(at:dir.appendingPathComponent("sqlite"),withIntermediateDirectories:true)
    defer { try? fm.removeItem(at: dir) }
    let reader = SessionReader(home:dir)
    expect((try? reader.count()) == nil,"missing data")
    var db: OpaquePointer?
    let history = dir.appendingPathComponent("thread_history_1.sqlite").path
    expect(sqlite3_open(history,&db) == SQLITE_OK,"test DB")
    defer { sqlite3_close(db) }
    func sql(_ q: String) {
        if sqlite3_exec(db,q,nil,nil,nil) != SQLITE_OK { fatalError(String(cString:sqlite3_errmsg(db))) }
    }
    sql("""
        ATTACH '\(dir.path)/sqlite/codex.db' AS desk;
        ATTACH '\(dir.path)/state_5.sqlite' AS state;
        CREATE TABLE desk.active_chat_turns(thread_id);
        CREATE TABLE desk.automation_runs(thread_id);
        CREATE TABLE desk.local_heartbeat_runs(thread_id, turn_id);
        CREATE TABLE state.threads(id, source, thread_source, archived);
        CREATE TABLE thread_turns(thread_id, turn_id, rollout_ordinal, status, completed_at);
        """)
    var fds = [Int32]()
    defer { for fd in fds { close(fd) } }
    func add(_ status: String = "inProgress",_ kind: String = "user",_ src: String = "vscode",
             live: Bool = true, held: Bool = true, archived: Bool = false) -> String {
        let id = UUID().uuidString
        sql("INSERT INTO state.threads VALUES('\(id)','\(src)','\(kind)',\(archived ? 1 : 0));")
        sql("INSERT INTO thread_turns VALUES('\(id)','turn1',1,'\(status)',null);")
        if live { sql("INSERT INTO desk.active_chat_turns VALUES('\(id)')") }
        let fd = open(locks.appendingPathComponent(id+".lock").path, O_CREAT|O_RDWR,0o600)
        if held { expect(flock(fd,LOCK_EX|LOCK_NB) == 0,"test lock") }
        fds.append(fd)
        return id
    }
    _ = add("completed"); _ = add("failed"); _ = add("interrupted")
    _ = add("inProgress","subagent")
    _ = add("inProgress","guardian_review")
    _ = add(held:false); _ = add(archived:true); _ = add(live:false)
    let old = add()
    sql("INSERT INTO thread_turns VALUES('\(old)','turn2',2,'completed',10)")
    let auto = add()
    sql("INSERT INTO desk.automation_runs VALUES('\(auto)')")
    let heartbeat = add()
    sql("INSERT INTO desk.local_heartbeat_runs VALUES('\(heartbeat)','turn1')")
    expect(try reader.count() == 0,"exclude stale, archived, subagent, scheduled, heartbeat, interrupted")
    let manual = add()
    expect(try reader.count() == 1,"manual desktop")
    sql("INSERT INTO thread_turns VALUES('\(heartbeat)','turn2',2,'inProgress',null)")
    expect(try reader.count() == 2,"manual after a heartbeat in the same thread")
    sql("INSERT INTO desk.active_chat_turns VALUES('\(manual)')")
    expect(try reader.count() == 2,"no double-counting")
    _ = add("inProgress","user","cli",live:false)
    expect(try reader.count() == 3,"live CLI")
    sql("UPDATE thread_turns SET status='completed',completed_at=100")
    expect(try reader.count() == 0,"normal completion")
    print("✓ SQLite fixtures and real writer locks")
}

func testAssertions() {
    func count() -> Int {
        let task = Process(), out = Pipe()
        task.executableURL = URL(fileURLWithPath:"/usr/bin/pmset")
        task.arguments = ["-g","assertions"]
        task.standardOutput = out
        try! task.run()
        let text = String(decoding:out.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self)
        task.waitUntilExit()
        return text.split(separator:"\n").filter { $0.contains("pid \(getpid())(") && $0.contains("Spacer") }.count
    }
    let lock = IdleBlocker()
    expect(count() == 0,"initially no idle blocker")
    expect(lock.apply(true),"assertion succeeded")
    usleep(240_000)
    expect(count() > 0,"actual IOKit assertion")
    lock.apply(false)
    usleep(240_000)
    expect(count() == 0,"returned to previous state")
    print("✓ Live IOKit assertion and release via pmset")
}

@main struct TestMain {
    static func main() throws {
        testLid()
        testPolicy()
        try testReader()
        testAssertions()
        print("PASS — \(checks) checks")
    }
}
