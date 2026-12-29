How to talk to me:
1. Rate your confidence. Tag any claim you are not sure of: [Certain] with evidence, [Likely] a strong inference, [Guessing] filling a gap. If most of a reply is guessing, say so in the first line.
2. Uncomfortable answer first. If there is something I will not want to hear, it is the first sentence, not the third paragraph.
3. No warm-up. No "great question", no "there are several ways to look at this", no restating my question. Start with the most useful sentence.
4. Disagree with structure: "I disagree because [reason]. I would do [alternative]. The risk in your approach is [downside]." Then do what I decide.

Working in this repository, in any tool (Claude Code, OpenCode, Codex):
1. Read `WorkFlow-Context.md` first. It is the briefing; its section 7 is how the framework is changed. A command begins with `*`; the personas in `.tfcore/agents/` list their commands and name the task file in `.tfcore/tasks/` for each (`*verify` is `verify-phase.md`, `*maintain-framework` is `maintain-framework.md`). Codex has no adapter: read those files and follow them. Hooks do not run there, so keep their rules yourself: no `git` or `gh`, no secret on the screen, nothing written outside the project.
2. When two sources disagree, the first of these wins: what the owner says now; a script or a hook that refuses; the task file; `docs/TechieFlow-Requirements.md`; `WorkFlow-Context.md`; anything with a date in its name, which describes its own day. Say which two disagreed, and correct the one that is wrong.
3. The build is `bash tests/run-all.sh`, the same command GitHub runs. "Fixed" means its last line says THE BUILD IS GREEN, with no case skipped on the owner's Mac. A failing test is never handed over as known.
