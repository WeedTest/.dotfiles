## recap: what was I working on, in which workspace, and how do I get back to it.
##
##   recap list [--days 14] [--tool claude|agy|opencode]
##   recap show <workspace-or-fragment> [--days 60] [--sessions 3] [--tail 12]

import std/[algorithm, os, osproc, parseopt, sequtils, strutils, tables, times]
import session
import claude as claudeHistory, agy as agyHistory, opencode as opencodeHistory

const budget = 10_000  ## characters `show` may print, so the reader never drowns

type
  Command = enum
    list, show

  Options = object
    command: Command
    target: string
    days: int
    tools: set[Tool]
    sessions: int
    tail: int

  Workspace = object
    dir: string
    sessions: seq[Session]  ## newest first

proc usage() =
  quit("usage: recap list [--days N] [--tool claude|agy|opencode]\n" &
       "       recap show <workspace> [--days N] [--sessions N] [--tail N]", 2)

proc options(): Options =
  result = Options(days: 0, tools: {Tool.low .. Tool.high}, sessions: 3, tail: 12)
  var picked: set[Tool]
  for kind, key, value in getopt(shortNoVal = {'h'}, longNoVal = @["help"]):
    case kind
    of cmdArgument:
      if key == "list": result.command = list
      elif key == "show": result.command = show
      else: result.target = key
    of cmdLongOption, cmdShortOption:
      try:
        case key
        of "days": result.days = value.parseInt
        of "sessions": result.sessions = value.parseInt
        of "tail": result.tail = value.parseInt
        of "tool": picked.incl parseEnum[Tool](value)
        else: usage()
      except ValueError: usage()
    of cmdEnd: discard
  if picked.card > 0: result.tools = picked
  if result.days == 0: result.days = (if result.command == list: 14 else: 60)
  if result.command == show and result.target.len == 0: usage()

proc collect(opts: Options): seq[Workspace] =
  let since = getTime() - initDuration(days = opts.days)
  var all: seq[Session]
  if Tool.claude in opts.tools: all.add claudeHistory.sessions(since)
  if Tool.agy in opts.tools: all.add agyHistory.sessions(since)
  if Tool.opencode in opts.tools: all.add opencodeHistory.sessions(since)
  var byDir: OrderedTable[string, seq[Session]]
  for one in all.mitems:
    if one.dir.startsWith("/tmp"): continue
    one.prompts = one.prompts.filterIt(not it.isNoise)
    one.replies = one.replies.mapIt(it.withoutTutor).filterIt(it.len > 0)
    one.files = one.files.filterIt(not it.startsWith("/tmp/"))
    byDir.mgetOrPut(one.dir.normalizedPath, @[]).add one
  for dir, group in byDir:
    result.add Workspace(dir: dir,
      sessions: group.sortedByIt(-it.updated.toUnix))
  result.sort(proc (a, b: Workspace): int =
    cmp(b.sessions[0].updated, a.sessions[0].updated))

proc short(dir: string): string =
  let home = getHomeDir().strip(leading = false, chars = {'/'})
  if dir.startsWith(home): "~" & dir[home.len .. ^1] else: dir

proc topic(one: Session): string =
  if one.title.len > 0: one.title
  elif one.prompts.len > 0: one.prompts[0]
  else: "(no prompt)"

proc printList(spaces: seq[Workspace]) =
  if spaces.len == 0:
    echo "No session in that window. Widen it with --days."
    return
  for space in spaces:
    let last = space.sessions[0]
    let tools = space.sessions.mapIt($it.tool).deduplicate.join("+")
    echo "## ", space.dir.short, "  ·  ", tools, "  ·  ", last.updated.ago,
         "  ·  ", space.sessions.len, " session(s)"
    echo "- topic: ", last.topic.clip(100)
    let recent = last.prompts[max(0, last.prompts.len - 3) .. ^1]
    if recent.len > 0:
      echo "- last asks: ", recent.mapIt("\"" & it.clip(80) & "\"").join(" / ")
    echo "- resume: `", last.resume, "`"
    echo ""

proc pick(spaces: seq[Workspace], target: string): Workspace =
  ## Exact path, then last path segment, then any path containing the fragment.
  let wanted = target.expandTilde.normalizedPath.toLowerAscii
  let needle = target.toLowerAscii
  for space in spaces:
    if space.dir.toLowerAscii == wanted: return space
  for space in spaces:
    if space.dir.lastPathPart.toLowerAscii == needle: return space
  let near = spaces.filterIt(needle in it.dir.toLowerAscii)
  if near.len == 0:
    quit("No workspace matches \"" & target & "\". Run `recap list --days 90`.", 1)
  if near.len > 1:
    echo "> ", near.len, " workspaces match; showing the most recent. Others: ",
         near[1 .. ^1].mapIt(it.dir.short).join(", ")
    echo ""
  near[0]

proc git(dir, args: string): string =
  if not dirExists(dir / ".git") and execCmdEx("git -C " & quoteShell(dir) &
     " rev-parse --git-dir").exitCode != 0: return ""
  execCmdEx("git -C " & quoteShell(dir) & " " & args).output.strip

proc relative(path, dir: string): string =
  if path.startsWith(dir & "/"): path[dir.len + 1 .. ^1] else: path.short

proc renderShow(space: Workspace, opts: Options): string =
  var text = "# " & space.dir.short & "\n\n"
  for one in space.sessions[0 ..< min(opts.sessions, space.sessions.len)]:
    text.add "## " & $one.tool & " · " & one.updated.ago & " · " & one.topic.clip(90) & "\n"
    text.add "resume: `" & one.resume & "`\n\n"
    let asks = one.prompts[max(0, one.prompts.len - opts.tail) .. ^1]
    if asks.len < one.prompts.len:
      text.add "(" & $(one.prompts.len - asks.len) & " earlier asks omitted)\n"
    for ask in asks: text.add "- user: " & ask.clip(300) & "\n"
    let replies = one.replies[max(0, one.replies.len - 3) .. ^1]
    for index, reply in replies:
      let room = if index == replies.high: 1500 else: 300  # the last word matters most
      text.add "- agent: " & reply.clip(room) & "\n"
    if one.files.len > 0:
      let shown = one.files[max(0, one.files.len - 15) .. ^1]
      let more = if shown.len < one.files.len: " (+" & $(one.files.len - shown.len) & " earlier)" else: ""
      text.add "- files touched: " & shown.mapIt(it.relative(space.dir)).join(", ") & more & "\n"
    for note in one.notes:
      text.add "\n### " & note.lastPathPart & "\n" & readFile(note).strip.clip(1200) & "\n"
    text.add "\n"
  let status = git(space.dir, "status -s")
  let log = git(space.dir, "log --oneline -5")
  if status.len > 0 or log.len > 0:
    text.add "## git\n```\n" & (if status.len > 0: status else: "(clean)") &
             "\n---\n" & log & "\n```\n"
  if text.len > budget:
    text = text[0 ..< budget] & "\n… (cut at " & $budget & " chars; lower --sessions or --tail)\n"
  text

when isMainModule:
  let opts = options()
  let spaces = collect(opts)
  case opts.command
  of list: printList(spaces)
  of show: stdout.write renderShow(spaces.pick(opts.target), opts)
