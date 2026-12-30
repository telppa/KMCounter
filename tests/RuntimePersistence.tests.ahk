#NoEnv
#NoTrayIcon
#SingleInstance Off
SetBatchLines, -1

; Synthetic INIs only. No application startup, hooks, hotkeys, or GUI.
global IniPath, CounterStoreReady, SavedCounterDates, HistoryDates
global today, firstday, DataStorageDays, mouse, keyboard
global devicecaps := {w:300,h:200}, layout := {kw:52,kh:45,ks:2,khs:10,kvs:10}
global RuntimeReady, RuntimeSaving, RuntimePid, RuntimeDirtyDays, RuntimeRevision
global RuntimeSavedRevision, RuntimeEvents, RuntimeLogPath, RuntimeStatePath
global RuntimeLastSave, RuntimeLastHeartbeat, Checks:=0, TestDir
try
{
  parent := A_Args.Length() ? A_Args[1] : A_Temp
  if (!InStr(FileExist(parent),"D"))
    throw Exception("Test output parent must already exist")
  TestDir := parent "\KMCounter-runtime-tests-" A_Now "-" DllCall("GetCurrentProcessId") "-" A_TickCount
  if (FileExist(TestDir))
    throw Exception("Refusing to reuse test directory")
  FileCreateDir, %TestDir%
  if (ErrorLevel)
    throw Exception("Cannot create test directory")
  RunTests()
  RunIncrementalTests()
  FileAppend, % "PASS ALL " Checks " checks`nSynthetic fixtures: " TestDir "`n", *
}
catch e
{
  FileAppend, % "FAIL " e.Message " | " e.Extra " | line " e.Line "`n", *
  ExitApp, 1
}
ExitApp, 0

RunTests()
{
  global
  IniPath := TestDir "\history.ini"
  fixture := "[history]`r`nstorage=30`r`n[20240101]`r`nkeystrokes=4`r`nsc30=4`r`n"
    . "[total]`r`nkeystrokes=20`r`nsc30=20`r`n[custom]`r`nnote=保留 Unicode`r`n"
  f := FileOpen(IniPath,"w","UTF-16")
  f.Write(fixture), f.Close()
  RuntimeLogPath := TestDir "\runtime.log", RuntimeStatePath := TestDir "\runtime.state"
  ResetStore("20240131")
  base := keyboard.total.keystrokes
  CountPhysicalKey(30)
  CountPhysicalKey(30)
  Assert(SaveData("checkpoint"),"atomic checkpoint succeeds")
  Assert(IniRead(IniPath,today,"keystrokes",-1)=2,"live counts persisted")
  Assert(IniRead(IniPath,"custom","note","")="保留 Unicode","unknown Unicode configuration preserved")
  RuntimeEnsureDay("20240201")
  CountPhysicalKey(31)
  Assert(keyboard[20240131].keystrokes=2 and keyboard[today].keystrokes=1,"month boundary separates days")
  Assert(keyboard.total.keystrokes=base+3,"rollover retains lifetime total")
  Assert(SaveData("rollover"),"rollover checkpoint succeeds")
  Assert(IniRead(IniPath,"20240131","keystrokes",-1)=2 and IniRead(IniPath,"20240201","keystrokes",-1)=1,"both days persist")
  RuntimeEnsureDay("20240210")
  CountPhysicalKey(32)
  Assert(!SavedCounterDates.HasKey("20240205"),"sleep gap does not invent daily records")
  RuntimeEnsureDay("20240131")
  CountPhysicalKey(33)
  Assert(keyboard[today].keystrokes=3 and keyboard.total.keystrokes=base+5,"clock rollback resumes cached day")
  Assert(SaveData("backward_clock"),"backward clock save succeeds")
  total := keyboard.total.keystrokes
  ResetStore("20240210")
  Assert(keyboard.total.keystrokes=total and keyboard[today].keystrokes=1,"restart preserves totals and current day")
  RuntimeEnsureDay("20240101")
  CountPhysicalKey(30)
  Assert(keyboard[today].keystrokes=5,"clock rollback loads a previously uncached saved day")
  RuntimeEnsureDay("20241231")
  CountPhysicalKey(34)
  RuntimeEnsureDay("20250101")
  CountPhysicalKey(35)
  Assert(SaveData("year_boundary"),"year boundary persists without process replacement")
  RuntimeEnsureDay("20280228")
  CountPhysicalKey(36)
  RuntimeEnsureDay("20280229")
  CountPhysicalKey(37)
  RuntimeEnsureDay("20280301")
  CountPhysicalKey(38)
  Assert(SaveData("leap_boundary") and IniRead(IniPath,"20280229","keystrokes",-1)=1,"leap day survives save")
  FileRead, beforeFailure, %IniPath%
  lock := FileOpen(IniPath,"r-d","UTF-16")
  Assert(IsObject(lock),"only disposable destination is locked")
  CountPhysicalKey(39)
  Assert(!SaveData("locked_destination"),"replace failure is reported")
  lock.Close()
  FileRead, afterFailure, %IniPath%
  Assert(beforeFailure==afterFailure,"failed replace leaves the entire original unchanged")
  Assert(RuntimeDirtyDays.Count()>0,"failed save retains dirty counters")
  Assert(SaveData("retry"),"retry commits after unlocking")
  Assert(IniRead(IniPath,today,"sc39",-1)=1,"retry preserves unsaved counter")
  FileRead, previous, % IniPath ".previous"
  Assert(previous==beforeFailure,"previous checkpoint is exact previous text")
  FileRead, logText, %RuntimeLogPath%
  Assert(InStr(logText,"event=save_failed") and InStr(logText,"event=save_ok"),"save results are logged")
  FileGetTime, timeBefore, %IniPath%, M
  Sleep, 1100
  Assert(SaveData("idle",false),"idle tick succeeds")
  FileGetTime, timeAfter, %IniPath%, M
  Assert(timeBefore=timeAfter,"idle tick avoids writing")
  RuntimeEnsureDay("20280302")
  CountPhysicalKey(40)
  RuntimeLastSave := A_TickCount-60001
  RuntimeMaintenance("20280302")
  Assert(IniRead(IniPath,today,"sc40",-1)=1,"maintenance commits after interval or rollover")
  CountPhysicalKey(41)
  RuntimeLastSave := A_TickCount
  RuntimeMaintenance(today)
  Assert(IniRead(IniPath,today,"sc41",0)=0,"maintenance waits until the next checkpoint")
  RuntimeLastSave := A_TickCount-60001
  RuntimeMaintenance(today)
  Assert(IniRead(IniPath,today,"sc41",0)=1,"periodic checkpoint saves new counter")
  Assert(!FileExist(IniPath ".pending"),"small histories keep the single INI path")
  Assert(IniRead(IniPath,"20240101","keystrokes",0)=5,"old history survives all checkpoints")
  rejected := false
  try
    RuntimeEnsureDay("20230229")
  catch e
    rejected := true
  Assert(rejected and today="20280302","invalid date leaves current date unchanged")
  RuntimeSaving := true
  Assert(ExitFunc("Reload",9)=1,"exit during checkpoint is deferred")
  SetTimer, RuntimeDeferredExit, Off
  Assert(RuntimeDeferredReason="Reload" and RuntimeDeferredCode=9,"deferred exit retains reload intent and code")
  RuntimeSaving := false
  ; Read failure must not leave the caller in a new Critical state.
  IniWrite(-1,IniPath,"20230201","keystrokes")
  SavedCounterDates[20230201] := true
  criticalBefore := A_IsCritical, rejected := false
  try
    RuntimeEnsureDay("20230201")
  catch e
    rejected := true
  Assert(rejected and A_IsCritical=criticalBefore,"failed rollover restores caller's Critical state (rejected=" rejected ", before=" criticalBefore ", after=" A_IsCritical ")")
}

RunIncrementalTests()
{
  global
  IniPath := TestDir "\large.ini", pending := IniPath ".pending"
  fixture := "[history]`r`nview_days=7`r`n[extra]`r`nname=保留`r`n"
  Loop, 500
    fixture .= "[" EnvAdd("20210101",A_Index,"Days",1,8) "]`r`nkeystrokes=1`r`nsc30=1`r`nmove=1.25`r`n; data to preserve`r`nlbcount=1`r`n"
  fixture .= "[total]`r`nkeystrokes=700`r`nsc30=700`r`n"
  WriteFixture(IniPath,fixture)
  ResetStore("20240501")
  Assert(SaveData("startup"),"full base created")
  FileRead, baseText, %IniPath%
  CountPhysicalKey(30)
  mouse[today].move += 1.125, mouse.total.move += 1.125
  RuntimeMarkDirty()
  Assert(SaveData("periodic",false) and FileExist(pending),"large history uses a sidecar")
  FileRead, first, %pending%
  FileRead, current, %IniPath%
  Assert(current==baseText and StrLen(first)<StrLen(current)//10,"bounded checkpoint leaves base untouched")
  Assert(RuntimeSavedRevision=RuntimeRevision and RuntimeDirtyDays.HasKey(today),"saved date stays available for full merge")
  Assert(SaveData("periodic",false) and !FileExist(pending ".previous"),"idle tick does not rotate a checkpoint")
  CountPhysicalKey(30)
  Assert(SaveData("periodic",false),"next update replaces the checkpoint")
  FileRead, latest, %pending%
  FileRead, backup, % pending ".previous"
  Assert(backup==first and !(backup==latest),"previous checkpoint preserved")
  lock := FileOpen(pending,"r-r")
  Assert(IsObject(lock),"lock newest checkpoint for reading")
  rejected := false
  try
    ResetStore("20240502")
  catch e
    rejected := true
  lock.Close()
  FileRead, current, %IniPath%
  Assert(rejected and current==baseText and FileExist(pending),"sharing violation never silently falls back to older counts")
  ResetStore("20240502")
  Assert(keyboard.total.keystrokes=702 and keyboard.total.sc30=702,"restart recovers absolute lifetime counts")
  Assert(LoadCounterDay("20240501") and keyboard[20240501].sc30=2,"restart on another day restores the old day")
  Assert(mouse[20240501].move=1.125 and mouse.total.move=626.125,"decimal movement preserved")
  Assert(!FileExist(pending) and !FileExist(pending ".previous"),"successful merge removes checkpoints")
  Assert(IniRead(IniPath,"extra","name","")="保留" and DataStorageDays=7,"settings and extra sections survive recovery")
  FileRead, merged, %IniPath%
  Assert(InStr(merged,"; data") and IniRead(IniPath,"20210102","sc30",0)=1,"comments and old history survive recovery")
  ; Simulate a crash between replacing the main file and sidecar cleanup.
  WriteFixture(pending,first)
  ResetStore("20240501")
  FileRead, current, %IniPath%
  Assert(current==merged and keyboard.total.sc30=702 and FileExist(pending ".unmatched-*"),"stale checkpoint never rolls back newer data")
  WriteFixture(IniPath,baseText)
  WriteFixture(pending,SubStr(latest,1,-5))
  WriteFixture(pending ".previous",first)
  ResetStore("20240501")
  Assert(keyboard.total.sc30=701 and keyboard[today].sc30=1,"truncated file falls back to the prior valid checkpoint")
  Assert(FileExist(pending ".invalid-*"),"damaged checkpoint retained for inspection")
  WriteFixture(IniPath,baseText)
  ; Even with a correct checksum, a checkpoint cannot write settings,
  ; repeat fields, or introduce malformed or negative counters.
  for _,bad in ["[layout]`r`nkw=19","[20240231]`r`nmove=0`r`nkeystrokes=1","sc30=4","sc39=-1","sc39=1.5"]
  {
    payload := SubStr(latest,InStr(latest,"`r`n")+2) bad "`r`n"
    raw := "KMCounter-1 " RuntimeChecksum(payload) "`r`n" payload
    rejected := false
    try
      RuntimeParsePending(raw)
    catch e
      rejected := true
    Assert(rejected,"invalid checkpoint fields rejected independently of checksum")
  }
  WriteFixture(pending,StrReplace(latest,"sc30=702","sc30=802"))
  rejected := false
  try
    ResetStore("20240501")
  catch e
    rejected := true
  FileRead, current, %IniPath%
  Assert(rejected and current==baseText and FileExist(pending),"checksum mismatch blocks unsafe startup without overwriting evidence")
  WriteFixture(pending,latest)
  lock := FileOpen(IniPath,"r-d")
  rejected := false
  try
    ResetStore("20240501")
  catch e
    rejected := true
  lock.Close()
  Assert(rejected and FileExist(pending),"failed recovery retains the latest checkpoint")
  ResetStore("20240501")
  Assert(keyboard.total.sc30=702,"retry after failed recovery counts exactly once")
  Assert(SaveData("startup"),"base ready after recovery")
  Loop, 29
  {
    CountPhysicalKey(31)
    if (!SaveData("periodic",false))
      throw Exception("Periodic save failed",-1,A_Index)
  }
  Assert(IniRead(IniPath,today,"sc31",0)=0 and FileExist(pending),"first 29 ticks avoid full writes")
  CountPhysicalKey(31)
  Assert(SaveData("periodic",false) and !FileExist(pending) and IniRead(IniPath,today,"sc31",0)=30,"30th changed tick compacts all saved counts")
  CountPhysicalKey(32)
  Assert(SaveData("periodic",false),"new checkpoint after compaction")
  RuntimeEnsureDay("20240502")
  CountPhysicalKey(33)
  lock := FileOpen(IniPath,"r-d")
  Assert(!SaveData("rollover",false),"rollover blocked by a locked destination")
  Assert(SaveData("periodic",false),"periodic snapshot retains both days after failed rollover")
  lock.Close()
  ResetStore("20240502")
  Assert(keyboard[today].sc33=1 and IniRead(IniPath,"20240501","sc32",0)=1,"all unmerged days survive restart")
  Assert(SaveData("startup"),"new session saves normally")
  CountPhysicalKey(34)
  Assert(SaveData("periodic",false),"checkpoint created before lock tests")
  lock := FileOpen(IniPath,"r-d"), sideLock := FileOpen(pending,"r-d")
  CountPhysicalKey(35)
  Assert(!SaveData("periodic",false) and RuntimeSavedRevision!=RuntimeRevision,"both writes blocked retain unsaved revision")
  lock.Close()
  Assert(SaveData("periodic",false) and IniRead(IniPath,today,"sc35",0)=1,"full save recovers from sidecar failure")
  sideLock.Close()
  Assert(SaveData("exit_Exit") and !FileExist(pending),"exit cleans up after lock release")
  ResetStore("20240502")
  Assert(keyboard.total.keystrokes=736,"restart preserves all recovered and merged totals")
  Assert(SaveData("startup"),"start new series of checkpoints")
  RuntimeBase.count := 29
  lock := FileOpen(IniPath,"r-d")
  CountPhysicalKey(36)
  Assert(SaveData("periodic",false) and FileExist(pending) and RuntimeBase.count=30,"blocked compaction still leaves a durable checkpoint")
  CountPhysicalKey(36)
  Assert(SaveData("periodic",false) and RuntimeReadPending(pending).sections.total.sc36=2,"further ticks update pending data while the INI is busy")
  lock.Close()
  CountPhysicalKey(36)
  Assert(SaveData("periodic",false) and !FileExist(pending) and IniRead(IniPath,today,"sc36",0)=3,"next changed tick retries compaction")
  Assert(!FileExist(IniPath "*.writing-*") and !FileExist(IniPath "*.previous-writing-*"),"failed writes leave no temporary files")
  CountPhysicalKey(37)
  snap := RuntimeSnapshot()
  CountPhysicalKey(38)
  RuntimeCommitHistory(IniPath,snap)
  Assert(RuntimeDirtyDays.HasKey(today) and IniRead(IniPath,today,"sc38",0)=0,"input after a snapshot is not marked merged")
  Assert(SaveData("periodic",false) and RuntimeReadPending(pending).sections.total.sc38=1,"following checkpoint includes concurrent input")
  ; A copied portable directory has different file IDs, but the same content.
  copy := TestDir "\portable.ini"
  FileCopy, %IniPath%, %copy%
  FileCopy, %pending%, % copy ".pending"
  IniPath := copy
  ResetStore("20240502")
  Assert(keyboard.total.keystrokes=741 and keyboard[today].sc38=1,"matching copied files recover without file-ID dependency")
  FileRead, beforeEdit, %IniPath%
  WriteFixture(IniPath,beforeEdit "; external edit`r`n")
  Assert(!SaveData("startup"),"external edit before startup commit is protected")
  FileRead, afterEdit, %IniPath%
  Assert(InStr(afterEdit,"; external edit"),"refused commit leaves the external change intact")
}

WriteFixture(path,text)
{
  f := FileOpen(path,"w","UTF-16")
  if (!IsObject(f))
    throw Exception("Cannot write fixture")
  f.Write(text), f.Close()
}

ResetStore(day)
{
  global
  today:=day, CounterStoreReady:=false, SavedCounterDates:={}, HistoryDates:=[]
  mouse:={}, keyboard:={}, RuntimeDirtyDays:={}, RuntimeRevision:=0
  RuntimeSavedRevision:=-1, RuntimeSaving:=false, RuntimeReady:=true, RuntimeEvents:=[]
  RuntimePid:=DllCall("GetCurrentProcessId"), RuntimeLastSave:=A_TickCount, RuntimeLastHeartbeat:=A_TickCount
  InitializeCounterStore()
  LoadCounterDay(today)
}

Assert(condition,label)
{
  global Checks
  Checks += 1
  if (!condition)
    throw Exception(label)
  FileAppend, % "PASS " Checks " " label "`n", *
}

#Include %A_ScriptDir%\..\lib\CounterStore.ahk
#Include %A_ScriptDir%\..\lib\RuntimePersistence.ahk
