#NoEnv
#NoTrayIcon
#SingleInstance Off
SetBatchLines, -1

; Optional, synthetic benchmark. Copy this file into tests/ on the baseline
; revision to measure exactly the same workload. No GUI or input hooks.
global today:="20241231", IniPath, CounterStoreReady:=false
global SavedCounterDates:={}, HistoryDates:=[], firstday, DataStorageDays
global mouse:={}, keyboard:={}, devicecaps:={w:300,h:200}
global layout:={kw:52,kh:45,ks:2,khs:10,kvs:10}
global RuntimePid:=DllCall("GetCurrentProcessId"), RuntimeReady:=true
global RuntimeRevision:=0, RuntimeSavedRevision:=-1, RuntimeDirtyDays:={}
global RuntimeLogPath, RuntimeSaving:=false

try
{
  parent := A_Args.Length() ? A_Args[1] : A_Temp
  dir := parent "\KMCounter-benchmark-" A_Now "-" RuntimePid
  if (!InStr(FileExist(parent),"D") or FileExist(dir))
    throw Exception("Specify an existing parent for a new benchmark directory")
  FileCreateDir, %dir%
  IniPath := dir "\synthetic.ini", RuntimeLogPath := dir "\runtime.log"
  f := FileOpen(IniPath,"w","UTF-16")
  if (!IsObject(f))
    throw Exception("Cannot create synthetic history")
  Loop, 800
  {
    day := EnvAdd(today,A_Index-800,"Days",1,8)
    block := "[" day "]`r`nkeystrokes=128000`r`nlbcount=42`r`nmove=12.25`r`n"
    Loop, 128
      block .= "sc" A_Index "=1000`r`n"
    f.Write(block)
  }
  f.Close()
  InitializeCounterStore()
  LoadCounterDay(today)
  if (!SaveData("startup"))
    throw Exception("Cannot write initial history")
  FileGetSize, bytes, %IniPath%
  DllCall("QueryPerformanceFrequency","Int64P",frequency)
  FileAppend, % "base_bytes=" bytes "`ntick,elapsed_ms,process_write_bytes,pending_bytes`n", *
  Loop, 60
  {
    CountPhysicalKey(30)
    before := ProcessBytesWritten()
    DllCall("QueryPerformanceCounter","Int64P",start)
    if (!SaveData("periodic",false))
      throw Exception("Checkpoint failed",-1,A_Index)
    DllCall("QueryPerformanceCounter","Int64P",finish)
    written := ProcessBytesWritten()-before
    size := 0
    if (FileExist(IniPath ".pending"))
      FileGetSize, size, % IniPath ".pending"
    FileAppend, % A_Index "," Round((finish-start)*1000/frequency,3) "," written "," size "`n", *
  }
  if (IniRead(IniPath,today,"sc30",0)!=1060 or IniRead(IniPath,"total","sc30",0)!=800060)
    throw Exception("Unexpected final counters")
}
catch e
{
  FileAppend, % "FAIL " e.Message " | line " e.Line "`n", *
  ExitApp, 1
}
ExitApp, 0

ProcessBytesWritten()
{
  VarSetCapacity(io,48,0)
  if (!DllCall("GetProcessIoCounters","Ptr",DllCall("GetCurrentProcess","Ptr"),"Ptr",&io))
    throw Exception("Cannot read process I/O counters")
  return NumGet(io,32,"Int64")
}

#Include %A_ScriptDir%\..\lib\CounterStore.ahk
#Include %A_ScriptDir%\..\lib\RuntimePersistence.ahk
