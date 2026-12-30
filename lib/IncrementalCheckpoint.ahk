; A single replaceable snapshot of the counters not yet merged into the INI.
; All values are absolute. Settings are still saved by the full reload/exit path.
RuntimeChecksum(ByRef text)
{
  ; Detect torn/corrupt UTF-16 text. Prefix the hex so AHK compares strings.
  crc := DllCall("ntdll\RtlComputeCrc32","UInt",0,"Ptr",&text,"UInt",StrLen(text)*2,"UInt")
  return Format("c{:08X}-{}",crc,StrLen(text))
}

RuntimeHistoryStamp(path)
{
  ; Check for an external replacement without reading the history every minute.
  VarSetCapacity(info,36,0)
  if (!DllCall("GetFileAttributesExW","WStr",path,"Int",0,"Ptr",&info))
    throw Exception("Cannot stat the history file",-1,A_LastError)
  return NumGet(info,20,"Int64") "/" NumGet(info,28,"Int64")
}

RuntimeWritePending(path, base, sections)
{
  if (RuntimeHistoryStamp(path)!=base.stamp)
    throw Exception("History changed since last full save")
  body := ""
  for section,values in sections
    if (section="total" or IsCounterDate(section))
      body := RuntimePatchSection(body,section,values)
  payload := base.id "`r`n" body
  RuntimeAtomicWrite("KMCounter-1 " RuntimeChecksum(payload) "`r`n" payload,path ".pending")
  base.count += 1
}

RuntimeParsePending(ByRef raw)
{
  header := InStr(raw,"`r`n")
  payload := SubStr(raw,header+2)
  if (!header or !(SubStr(raw,1,header-1) == "KMCounter-1 " RuntimeChecksum(payload)))
    throw Exception("Invalid checkpoint checksum or version")
  lines := StrSplit(payload,"`n","`r")
  id := lines.RemoveAt(1), sections := {}, section := ""
  if (!RegExMatch(id,"^c[0-9A-F]{8}-\d+$"))
    throw Exception("Invalid history identifier")
  for _,line in lines
  {
    if (line="")
      continue
    if (RegExMatch(line,"^\[([^\]]+)\]$",m))
    {
      section := m1
      if ((section!="total" and !IsCounterDate(section)) or sections.HasKey(section))
        throw Exception("Invalid or duplicate checkpoint section")
      sections[section] := {}
      continue
    }
    if (section="" or !RegExMatch(line,"^([^=]+)=(.+)$",m)
      or !IsCounterField(m1) or sections[section].HasKey(m1))
      throw Exception("Invalid or duplicate checkpoint field")
    CounterNumber(m2,m1)
    sections[section,m1] := m2
  }
  if (!sections.HasKey("total") or sections.Count()<2)
    throw Exception("Missing checkpoint sections")
  for section,values in sections
    if (!values.HasKey("keystrokes") or !values.HasKey("move"))
      throw Exception("Incomplete checkpoint section")
  return {id:id, sections:sections}
}

RuntimeReadPending(path)
{
  ; A sharing violation is not evidence of corruption. Do not fall back to
  ; older counts if the newest file is merely inaccessible.
  f := FileOpen(path,"r","UTF-16")
  if (!IsObject(f))
    throw Exception("Cannot read pending checkpoint",-1,A_LastError)
  try
  {
    size := f.Length, raw := f.Read()
    if (f.Pos!=size)
      throw Exception("Incomplete read of pending checkpoint")
  }
  finally
    f.Close()
  try
  {
    if (size!=2+StrLen(raw)*2)
      throw Exception("Invalid checkpoint size")
    return RuntimeParsePending(raw)
  }
  catch e
    RuntimeLog("checkpoint_invalid",e.Message)
}

RuntimeClearPending(path)
{
  ; Remove the older copy first. If interrupted, the base checksum still
  ; prevents a pre-merge checkpoint from replacing newer counters.
  for _,suffix in [".pending.previous",".pending"]
    if (FileExist(path suffix) and !DllCall("DeleteFileW","WStr",path suffix))
      RuntimeLog("checkpoint_cleanup_failed","code=" A_LastError)
}

RuntimeRecoverPending(path, ByRef text)
{
  global RuntimeBase
  ; Guard even the first full save against a changed or deleted history.
  RuntimeBase := {path:path, id:RuntimeChecksum(text), chars:0}
  latest := path ".pending", prior := latest ".previous"
  if (!FileExist(latest) and !FileExist(prior))
    return
  if (text="")
    throw Exception("Missing base history for pending checkpoint")
  stamp := RuntimeHistoryStamp(path)
  if (FileExist(latest))
    snap := RuntimeReadPending(latest)
  if (!IsObject(snap) and FileExist(prior))
  {
    snap := RuntimeReadPending(prior)
    if (IsObject(snap))
    {
      ; Keep the damaged copy for inspection. A transient read error above
      ; aborts recovery instead of discarding a potentially newer checkpoint.
      if (FileExist(latest))
      {
        FileMove, %latest%, % latest ".invalid-" A_Now
        if (ErrorLevel)
          throw Exception("Cannot set aside damaged checkpoint")
      }
      RuntimeLog("checkpoint_fallback","using_previous_copy")
    }
  }
  if (!IsObject(snap))
    throw Exception("No valid pending checkpoint; history left unchanged")
  if (!(snap.id == RuntimeBase.id))
  {
    ; A full commit may have completed just before a crash, or the user
    ; restored a different INI. Keep both files for inspection, never replay.
    for _,file in [prior,latest]
      if (FileExist(file))
      {
        FileMove, %file%, % file ".unmatched-" A_Now
        if (ErrorLevel)
          throw Exception("Cannot set aside mismatched checkpoint")
      }
    RuntimeLog("checkpoint_base_mismatch","saved_unmatched_files")
    return
  }
  for section,values in snap.sections
    text := RuntimePatchSection(text,section,values)
  RuntimeAtomicWrite(text,path,stamp)
  RuntimeBase.id := RuntimeChecksum(text)
  RuntimeClearPending(path)
  RuntimeLog("checkpoint_recovered")
}
