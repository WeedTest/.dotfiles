## Antigravity sessions, from ~/.gemini/antigravity-cli (summaries db, prompt history)
## and the brain/<conversation>/*.md files both the CLI and the IDE keep.

import std/[json, os, strutils, tables, times]
import session

proc stamp(text: string): Time =
  ## "2026-11-22 10:26:42.543+00:00" -> Time (the db stores UTC).
  try: parse(text[0 ..< 19], "yyyy-MM-dd HH:mm:ss", utc()).toTime
  except CatchableError: fromUnix(0)

proc workspace(uris: string): string =
  let list = try: parseJson(uris) except JsonParsingError: newJArray()
  if list.len == 0: return ""
  list[0].getStr.replace("file://", "")

proc notes(id: string): seq[string] =
  for root in [".gemini/antigravity/brain", ".gemini/antigravity-cli/brain"]:
    for path in walkFiles(getHomeDir() / root / id / "*.md"):
      result.add path

proc sessions*(since: Time): seq[Session] =
  let base = getHomeDir() / ".gemini/antigravity-cli"
  let db = base / "conversation_summaries.db"
  let cutoff = since.utc.format("yyyy-MM-dd HH:mm:ss")
  var found: OrderedTable[string, Session]
  for row in query(db, "select conversation_id, title, workspace_uris, " &
                       "max(last_user_input_time, last_modified_time) at " &
                       "from conversation_summaries where killed = 0 " &
                       "and parent_conversation_id = '' and at >= '" & cutoff & "'"):
    let id = row["conversation_id"].getStr
    found[id] = Session(tool: Tool.agy, id: id, title: row["title"].getStr,
      dir: workspace(row["workspace_uris"].getStr), updated: stamp(row["at"].getStr),
      notes: notes(id))
  if found.len == 0: return

  let history = base / "history.jsonl"
  if fileExists(history):
    for line in lines(history):
      let record = try: parseJson(line) except JsonParsingError: continue
      let id = record{"conversationId"}.getStr
      if id in found: found[id].prompts.add record{"display"}.getStr

  # The search index keeps the agent's text, one chunk per span of steps.
  for row in query(db, "select c0 id, c13 user, c14 agent from conversations_fts_content " &
                       "order by c0, c1"):
    let id = row["id"].getStr
    if id notin found: continue
    if found[id].prompts.len == 0:
      for line in row["user"].getStr.splitLines:
        if line.strip.len > 0: found[id].prompts.add line
    let agent = row["agent"].getStr.strip
    if agent.len > 0: found[id].replies.add agent

  for one in found.values:
    if one.dir.len > 0 and (one.prompts.len + one.replies.len + one.notes.len > 0) and
       not (one.prompts.len > 0 and one.prompts[0].isWorker):
      result.add one
