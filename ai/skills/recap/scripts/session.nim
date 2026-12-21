## The shape every history source is reduced to, plus the helpers they share.

import std/[json, os, osproc, strutils, times, unicode]

type
  Tool* = enum
    claude, agy, opencode

  Session* = object
    tool*: Tool
    id*: string
    dir*: string
    title*: string
    updated*: Time
    prompts*: seq[string]  ## user messages, oldest first
    replies*: seq[string]  ## assistant texts, oldest first
    files*: seq[string]    ## files the agent wrote or edited
    notes*: seq[string]    ## plan / task / walkthrough files the agent kept

const workerMark = "Before changing anything, read the project's entry point"

proc isWorker*(prompt: string): bool =
  ## A worker session (or the tutor hook) is noise, not work.
  prompt.contains(workerMark)

proc isNoise*(prompt: string): bool =
  ## Bare slash commands (`/quit`, `/clear`), interruptions and compaction summaries
  ## say nothing about the work.
  let text = prompt.strip
  text.len == 0 or (text.startsWith("/") and ' ' notin text) or
    text.startsWith("[Request interrupted") or
    text.startsWith("This session is being continued")

proc withoutTutor*(reply: string): string =
  ## The tutor hook opens replies with a grammar correction, then `---`: keep what follows.
  let text = reply.strip
  if not (text.startsWith("### Version corrigée") or text.startsWith("### Corrected Version")):
    return text
  let rule = text.find("\n---")
  if rule < 0: "" else: text[rule + 4 .. ^1].strip

proc unwrap(text, tag, mark: string): string =
  ## Replace every `<tag ...>` with `mark` and drop every `</tag...>`.
  result = text
  for (opening, replacement) in [("</" & tag, ""), ("<" & tag, mark)]:
    var start = result.find(opening)
    while start >= 0:
      let stop = result.find('>', start)
      if stop < 0: break
      result = result[0 ..< start] & replacement & result[stop + 1 .. ^1]
      start = result.find(opening, start)

proc clip*(text: string, limit: int): string =
  ## One line, at most `limit` runes, paste wrappers shown as "[paste]".
  let flat = strutils.splitWhitespace(text.unwrap("pasted_content", "[paste] ")).join(" ")
  if flat.runeLen <= limit: flat
  else: flat.runeSubStr(0, limit - 1) & "…"

proc ago*(moment: Time): string =
  let minutes = (getTime() - moment).inMinutes
  if minutes < 60: $minutes & "m ago"
  elif minutes < 60 * 24: $(minutes div 60) & "h ago"
  else: $(minutes div (60 * 24)) & "d ago"

proc addFile*(session: var Session, path: string) =
  if path.len > 0 and path notin session.files:
    session.files.add path

proc query*(db, sql: string): JsonNode =
  ## Rows of a read-only sqlite query, through the sqlite3 CLI (stdlib has no driver).
  if not fileExists(db): return newJArray()
  let (output, code) = execCmdEx("sqlite3 -readonly -json " & quoteShell(db) &
                                 " " & quoteShell(sql))
  if code != 0 or output.strip.len == 0: return newJArray()
  try: parseJson(output) except JsonParsingError: newJArray()

proc resume*(session: Session): string =
  ## The command that reopens this session where it stopped.
  let open = case session.tool
    of claude: "claude --resume " & session.id
    of agy: "agy --conversation " & session.id
    of opencode: "opencode -s " & session.id
  "cd " & quoteShell(session.dir) & " && " & open
