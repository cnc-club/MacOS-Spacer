import SwiftUI
import AppKit

let processDescriptions = [
"kernel_task":"The macOS kernel manages hardware, memory and temperature.",
"launchd":"Starts applications and system services.",
"WindowServer":"Draws windows. Close unneeded windows and tabs if usage stays high.",
"Finder":"Manages files and the desktop.",
"Dock":"Displays the Dock and manages desktops.",
"loginwindow":"Manages the user session.",
"mds":"Indexes files for Spotlight search.",
"mds_stores":"Maintains the Spotlight search index.",
"mdworker_shared":"Extracts file metadata for Spotlight search.",
"backupd":"Creates Time Machine backups.",
"bird":"Synchronizes iCloud Drive files.",
"cloudd":"Exchanges data with iCloud.",
"coreaudiod":"Provides audio recording and playback.",
"powerd":"Manages power and sleep.",
"photoanalysisd":"Analyzes photos for search and grouping.",
"photolibraryd":"Maintains the Photos library.",
"trustd":"Checks certificate trust.",
"secd":"Maintains Keychain services.",
"logd":"Maintains system logs.",
"runningboardd":"Manages application state and resources.",
"fseventsd":"Tracks file system changes.",
"bluetoothd":"Maintains Bluetooth connections.",
"distnoted":"Delivers notifications between processes.",
"sysmond":"Collects system statistics.",
"softwareupdated":"Checks and downloads macOS updates.",
"Safari":"Web browser. Close resource-heavy tabs when no longer needed.",
"Google Chrome":"Web browser. Tabs and extensions run in separate processes.",
"Firefox":"Web browser for viewing websites.",
"Codex":"Coding assistant. Wait for active tasks to finish before quitting.",
"ChatGPT":"AI chat. Check active requests and downloads before quitting.",
"Terminal":"Runs commands. Quitting can interrupt them.",
"Code":"Visual Studio Code editor with extensions and terminals.",
"Xcode":"Development environment. Check for active builds.",
"Mail":"Receives and sends email.",
"Music":"Plays music.",
"Photos":"Manages photos and videos.",
"Preview":"Views and edits images and PDF files.",
"Notes":"Edits notes.",
"Messages":"Messaging application.",
"Telegram":"Messaging, calls and file downloads.",
"Slack":"Workplace chats and calls.",
"Spotify":"Plays music and podcasts.",
"Dropbox":"Synchronizes files. Quitting pauses synchronization.",
"Pulse":"Shows application and process resource usage."
]
struct ProcessItem: Identifiable {
 let id:Int32, uid:UInt32, path:String
 var cpu:Double, kb:Int
 var app:NSRunningApplication?
 var count=1
 var exe:String { (path as NSString).lastPathComponent }
 var name:String { app?.localizedName ?? exe }
 var bundle:String? { path.components(separatedBy:".app/").count>1 ? (path.components(separatedBy:".app/")[0] as NSString).lastPathComponent : nil }
 var system:Bool { uid != getuid() || path.hasPrefix("/System/") || path.hasPrefix("/usr/") || path.hasPrefix("/sbin/") || path.hasPrefix("/bin/") }
 var allowed:Bool {
 guard let a=app, a.activationPolicy == .regular, uid==getuid(), id != getpid(), a.bundleIdentifier != "com.apple.finder", let dir=a.bundleURL?.path else{return false}
 return path.hasPrefix(dir+"/") && (!system || dir.hasPrefix("/System/Applications/"))
 }
 var status:String { allowed ? T("Quit if unused") : system || id==getpid() ? T("Keep running") : T("Review first") }
 var color:Color { allowed ? .teal : system || id==getpid() ? .secondary : .orange }
 var purpose:String {
 if let d=processDescriptions[exe] {return T(d)}
 if path.contains("WebKit") {return T("Loads or displays web content for applications.")}
 if app == nil, let b=bundle {return T("Component of %@. Exact purpose unknown.", b)}
 return app?.bundleURL.flatMap{Bundle(url:$0)?.object(forInfoDictionaryKey:"CFBundleGetInfoString") as? String} ?? T("Exact purpose unknown. Check the name and path before quitting.")
 }
 var memory:String { bytes(Int64(kb) * 1024) }
 var usage:String {String(format:"%.1f%%",cpu)}
}
func readProcessItems() throws -> [ProcessItem] {
 let p=Process(), pipe=Pipe()
 p.executableURL=URL(fileURLWithPath:"/bin/ps")
 p.arguments=["-Aww","-o","pid=,uid=,%cpu=,rss=,comm="]
 p.environment=["LC_ALL":"C"]
 p.standardOutput=pipe
 try p.run()
 let data=pipe.fileHandleForReading.readDataToEndOfFile()
 p.waitUntilExit()
 guard p.terminationStatus == 0 else { throw CocoaError(.fileReadUnknown) }
 let rows:[ProcessItem]=String(decoding:data,as:UTF8.self).split(separator:"\n").compactMap { line in
 let f=line.split(maxSplits:4,whereSeparator:{$0.isWhitespace})
 guard f.count==5,let pid=Int32(f[0]),pid != p.processIdentifier,let uid=UInt32(f[1]),let cpu=Double(f[2]),let kb=Int(f[3]) else{return nil}
 return ProcessItem(id:pid,uid:uid,path:String(f[4]).trimmingCharacters(in:.whitespaces),cpu:cpu,kb:kb)
 }
 if rows.isEmpty {throw CocoaError(.fileReadUnknown)}
 return rows
}
@MainActor final class ProcessMonitor:ObservableObject {
 @Published var rows=[ProcessItem](); @Published var apps=[ProcessItem](); @Published var stamp=""; @Published var failed=false
 var busy=false
 func refresh(){
 if CommandLine.arguments.contains("--demo") {
     rows = [
         ProcessItem(id: 0, uid: 0, path: "/System/Library/kernel_task", cpu: 6.2, kb: 184320),
         ProcessItem(id: 101, uid: 0, path: "/System/Library/WindowServer", cpu: 4.1, kb: 262144),
         ProcessItem(id: 102, uid: getuid(), path: "/Applications/Example Browser.app/Contents/MacOS/Example Browser", cpu: 24.8, kb: 1048576),
         ProcessItem(id: 103, uid: getuid(), path: "/Applications/Example Editor.app/Contents/MacOS/Example Editor", cpu: 3.2, kb: 524288),
         ProcessItem(id: 104, uid: 0, path: "/sbin/launchd", cpu: 0.1, kb: 20480)
     ]
     apps = []
     stamp = ""
     return
 }
 guard !busy else{return}
 busy=true
 Task {
 defer{busy=false}
 do{
 var list=try await Task.detached(priority:.utility){try readProcessItems()}.value
 var programs=[Int32:ProcessItem]()
 for a in NSWorkspace.shared.runningApplications where a.activationPolicy == .regular {
 guard let i=list.firstIndex(where:{$0.id==a.processIdentifier}) else{continue}
 list[i].app=a
 programs[a.processIdentifier]=list[i]
 }
 var paths=[String:[Int32]]()
 for a in programs.values where a.uid==getuid(){
 if let dir=a.app?.bundleURL?.path { paths[dir+"/", default: []].append(a.id) }
 }
 for r in list where r.app==nil && r.uid==getuid(){
 if let match=paths.filter({r.path.hasPrefix($0.key)}).max(by:{$0.key.count < $1.key.count}), match.value.count == 1, let id=match.value.first {
 programs[id]?.cpu += r.cpu
 programs[id]?.kb += r.kb
 programs[id]?.count += 1
 }
 }
 rows=list
 apps=Array(programs.values)
 failed=false
 stamp=Date().formatted(date:.omitted,time:.standard)
 }catch{failed=true}
 }
 }
}
struct ProcessDashboard:View {
 let active: Bool
 @StateObject private var m=ProcessMonitor()
 @State private var all=CommandLine.arguments.contains("--demo"); @State private var ram=false; @State private var paused=false
 @State private var search=""; @State private var message=""
 @State private var selection:Int32? = CommandLine.arguments.contains("--demo") ? 0 : nil
 @State private var pending:ProcessItem?
 let timer=Timer.publish(every:4,on:.main,in:.common).autoconnect()
 var filtered:[ProcessItem] {
 (all ? m.rows:m.apps).filter{search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || String($0.id)==search || $0.path.localizedCaseInsensitiveContains(search)}.sorted{
 let a=ram ? Double($0.kb):$0.cpu,b=ram ? Double($1.kb):$1.cpu
 return a==b ? $0.id<$1.id:a>b
 }
 }
 var body:some View{
 let items=filtered
 VStack(spacing:0){
 HStack{
 Picker("",selection:$all){Text(T("Applications")).tag(false);Text(T("Processes")).tag(true)}.labelsHidden().pickerStyle(.segmented).frame(width:240)
 Spacer()
 TextField(T("Search by name or PID"),text:$search).textFieldStyle(.roundedBorder).frame(width:220)
 Button{paused.toggle();if !paused{m.refresh()}}label:{Image(systemName:paused ? "play.fill":"pause.fill")}.help(T("Pause or resume"))
 Button{m.refresh()}label:{Image(systemName:"arrow.clockwise")}.keyboardShortcut("r")
 }.padding()
 Divider()
 HStack(spacing:0){
 VStack(spacing:0){
 HStack{
 Text(all ? T("Process"):T("Application"))
 Spacer()
 Button(T("CPU")+(ram ? "":" ↓")){ram=false}.frame(width:80,alignment:.trailing)
 Button(T("Memory")+(ram ? " ↓":"")){ram=true}.frame(width:100,alignment:.trailing)
 Text(T("Quit advice")).frame(width:115,alignment:.trailing)
 }.buttonStyle(.plain).font(.headline).padding(.horizontal,22).padding(.vertical,12)
 List(items,selection:$selection){ r in
 HStack{
 if let icon=r.app?.icon {Image(nsImage:icon).resizable().frame(width:28,height:28)}
 else{Image(systemName:"gearshape.2").frame(width:28).foregroundStyle(.secondary)}
 VStack(alignment:.leading){Text(r.name).lineLimit(1);Text("PID \(String(r.id))").font(.caption).foregroundStyle(.secondary)}
 Spacer()
 Text(r.usage).frame(width:80,alignment:.trailing)
 Text(r.memory).frame(width:100,alignment:.trailing)
 Text(r.status).foregroundStyle(r.color).frame(width:115,alignment:.trailing)
 }.monospacedDigit().padding(.vertical,5).contentShape(Rectangle()).tag(r.id)
 }.listStyle(.inset)
 }
 Divider()
 ScrollView{
 if let r=items.first(where:{$0.id==selection}) { detail(r) }
 else{Text(items.isEmpty ? T("No matches") : T("Select a row to see its purpose and quit advice.")).padding()}
 }.frame(width:290)
 }
 Divider()
 HStack{Text(T("Showing %@", String(items.count)));Spacer();Text(T("100% CPU = one core · RSS memory · ")+(paused ? T("Paused") : CommandLine.arguments.contains("--demo") ? T("Sample data — no processes can be closed") : m.failed ? T("Unable to read processes") : m.stamp.isEmpty ? T("Updating…") : m.stamp))}.font(.callout).foregroundStyle(.secondary).padding(12)
 }.frame(minWidth:880,minHeight:510).onAppear{if active {m.refresh()}}.onChange(of:active){ value in if value && !paused {m.refresh()} }.onReceive(timer){_ in if active && !paused && pending==nil{m.refresh()}}
 .onChange(of:all){ _ in selection=nil;message=""}.onChange(of:selection){ _ in message=""}
 .alert(item:$pending){r in Alert(title:Text(T("Quit %@?", r.name)),message:Text(T("Save your work. Downloads, calls and background tasks may be interrupted.")),primaryButton:.destructive(Text(T("Quit"))){
 if let a=r.app,r.allowed,!a.isTerminated,a.terminate(){message=T("Request sent. The application may ask you to save changes.")}else{message=T("Unable to send the request. Refresh the list.")}
 m.refresh()
 },secondaryButton:.cancel(Text(T("Cancel"))))}
 }
 func detail(_ r:ProcessItem)->some View{
 VStack(alignment:.leading,spacing:15){
 Text(r.name).font(.title2.bold()).textSelection(.enabled)
 Text(r.purpose).fixedSize(horizontal:false,vertical:true)
 Divider()
 Label(r.status,systemImage:r.allowed ? "checkmark.circle":"info.circle").foregroundStyle(r.color).font(.headline)
 Text(r.allowed ? T("Save your work and check background tasks. If the application is not needed, you can request a normal quit.") : T("Keep this process running. If it belongs to an application, quit that application from its menu after saving your work."))
 if r.allowed {Button(T("Quit application…")){pending=r}.controlSize(.large)}
 if !message.isEmpty{Text(message).foregroundStyle(.secondary)}
 Divider()
 Text(T("Executable")).bold()
 Text(r.path).font(.caption).textSelection(.enabled)
 if !all{Text(T("Processes included: %@. Helpers inside the app bundle are included. Shared memory may be counted more than once.", String(r.count)))}
 Text(T("Watch sustained CPU usage over several refreshes. High memory use alone does not mean an application is slowing down your Mac.")).foregroundStyle(.secondary)
 }.frame(maxWidth:.infinity,alignment:.leading).padding(20)
 }
}
