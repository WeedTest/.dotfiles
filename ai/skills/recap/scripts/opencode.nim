## opencode sessions, from ~/.local/share/opencode/opencode.db.

import std/[json, os, tables, times]
import session

const edits = ["edit", "write", "patch", "multiedit"]

proc sessions*(since: Time): seq[Session] =
  let db = getHomeDir() / ".local/share/opencode/opencode.db"
  let cutoff = since.toUnix * 1000
  var found: OrderedTable[string, Session]
  for row in query(db, "select id, directory, coalesce(title, '') title, time_updated " &
                       "from session_v2 where parent_id is null and time_archived is null " &
                       "and time_updated >= " & $cutoff):
    found[row["id"].getStr] = Session(tool: Tool.opencode, id: row["id"].getStr,
      dir: row["directory"].getStr, title: row["title"].getStr,
      updated: fromUnix(row["time_updated"].getBiggestInt div 1000))
  if found.len == 0: return
  for row in query(db, "select m.session_id, m.type, m.data from session_message m " &
                       "join session_v2 s on s.id = m.session_id " &
                       "where s.parent_id is null and s.time_updated >= " & $cutoff &
                       " and m.type in ('user', 'assistant') order by m.session_id, m.seq"):
    let id = row["session_id"].getStr
    if id notin found: continue
    let data = try: parseJson(row["data"].getStr) except JsonParsingError: continue
    if row["type"].getStr == "user":
      let text = data{"text"}.getStr
      if text.len > 0: found[id].prompts.add text
      continue
    for part in data{"content"}.getElems:
      case part{"type"}.getStr
      of "text": found[id].replies.add part{"text"}.getStr
      of "tool":
        if part{"name"}.getStr in edits:
          let input = part{"state", "input"}
          found[id].addFile input{"filePath"}.getStr(input{"path"}.getStr)
      else: discard
  for one in found.values:
    if one.prompts.len > 0 and not one.prompts[0].isWorker: result.add one
