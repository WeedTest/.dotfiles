## Claude Code sessions, from ~/.claude/projects/<slug>/<session>.jsonl.

import std/[json, os, strutils, times]
import session

proc promptOf(content: JsonNode): string =
  ## The words the user typed, or "" for meta, command output and tool results.
  if content.kind == JString:
    let text = content.getStr
    if text.startsWith("<command-name>"):
      let name = text.split("<command-name>")[1].split("</command-name>")[0]
      let args = if "<command-args>" in text:
          text.split("<command-args>")[1].split("</command-args>")[0] else: ""
      return (name & " " & args).strip
    if text.startsWith("<") or text.startsWith("Caveat:"): return ""
    return text
  if content.kind == JArray:
    for part in content:
      if part{"type"}.getStr == "text" and not part{"text"}.getStr.startsWith("<"):
        return part{"text"}.getStr
  ""

proc worth(line: string): bool =
  ## Cheap substring test so the big records (tool output, progress) are never parsed.
  if "-title\"" in line: return true
  if "\"type\":\"user\"" in line: return "\"tool_result\"" notin line
  if "\"type\":\"assistant\"" in line:
    return "\"type\":\"text\"" in line or "\"file_path\"" in line
  false

proc load(path: string): Session =
  result = Session(tool: Tool.claude, id: path.splitFile.name,
                   updated: getLastModificationTime(path))
  for line in lines(path):
    if not line.worth: continue
    let record = try: parseJson(line) except JsonParsingError: continue
    if record{"entrypoint"}.getStr == "sdk-cli": return Session()  # a delegated worker
    if result.dir.len == 0: result.dir = record{"cwd"}.getStr
    case record{"type"}.getStr
    of "ai-title", "custom-title":
      result.title = record{"customTitle"}.getStr(record{"aiTitle"}.getStr)
    of "user":
      if record{"isMeta"}.getBool or record{"isSidechain"}.getBool: continue
      let prompt = promptOf(record{"message", "content"})
      if prompt.len > 0: result.prompts.add prompt
    of "assistant":
      if record{"isSidechain"}.getBool: continue
      for part in record{"message", "content"}.getElems:
        case part{"type"}.getStr
        of "text": result.replies.add part{"text"}.getStr
        of "tool_use":
          if part{"name"}.getStr in ["Edit", "Write", "MultiEdit", "NotebookEdit"]:
            result.addFile part{"input", "file_path"}.getStr
        else: discard
    else: discard
  if result.prompts.len == 0 or result.prompts[0].isWorker: return Session()

proc sessions*(since: Time): seq[Session] =
  let current = getEnv("CLAUDE_CODE_SESSION_ID")
  for path in walkPattern(getHomeDir() / ".claude/projects/*/*.jsonl"):
    if getLastModificationTime(path) < since: continue
    if path.splitFile.name == current: continue
    let found = load(path)
    if found.dir.len > 0: result.add found
