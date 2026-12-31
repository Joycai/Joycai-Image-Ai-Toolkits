# Prompt Assistant: context management

How the Prompt Assistant decides what to send the model, when to summarize, and
how much of a knowledge file it may read at once.

This is the map and the rules. The reasoning for each individual constant and
branch lives in the dartdoc next to it — that is deliberate, so it cannot drift
away from the code it explains. What is written here is what the code *cannot*
say locally: how the pieces fit, which invariants span more than one file, and
which alternatives were tried and rejected (so they don't get "fixed" back in).

## Where it lives

The public entry point is `prompt_optimizer_agent.dart`. It retains the call
signatures, constants and session types that the UI and queue consume. The
actual turn runs in a fresh `AssistantTurnRunner` for every invocation. Lower
level libraries never import this facade.

| File | Responsibility |
|---|---|
| `execution/assistant_turn_policy.dart` | Image and delegate eligibility, round budgets, and which tools the model may see on each request |
| `execution/assistant_turn_runner.dart` | Per-turn state, delivery-time cancellation checks, reply classification and the loop over tool batches |
| `execution/assistant_request.dart` | Shared request boundary for rounds and compaction, including the test override |
| `assistant_turn.dart` | History repair, edit outcome reporting, persistence, and compaction before the first request |
| `assistant_round.dart` | Sending a round, recording provider replies and pairing tool results before pause or cancellation |
| `assistant_context_window.dart` | Occupancy, budget and compaction boundaries, read caps, liveness and reversible elision |
| `context/assistant_context_compactor.dart` | Summary requests, carried prompt preservation and replacing compacted history |
| `assistant_toolset.dart`, `assistant_tool_calls.dart` | Tool schemas and selection, enforcement of the exact offered set, image and knowledge operations |
| `tools/assistant_delegate.dart` | Knowledge and drafting sub-agents, note storage and paging |
| `assistant_system_prompts.dart` | Mode-specific prompts, distillation and delegate instructions |
| `assistant_messages.dart`, `assistant_chat_entries.dart` | Message classification, feedback wire markers, reference attachments, and transcript types |
| `prompt_optimizer_session.dart` | Session state and restoration. Its two parts, `assistant_history_repair.dart` and `assistant_session_actions.dart`, share private state for pairing and resolving staged questions and edits |
| `persistence/assistant_session_persistence.dart` | Title, incremental history writes, retention and generated image storage and cleanup |

The facade exports the session and chat types without exporting the
`AssistantSessionUpdates` extension used by executors. Edit authorization
comes from `session.canWriteKnowledge` at turn start. A distillation prompt
by itself grants no write capability. A cancelled turn always clears its
running flag, even if setup throws before it reaches the first model request.

The session repository and agent share `models/assistant_mode.dart`. The agent
re-exports the enum for callers. User-role messages persist a local
`userOrigin` in their JSON, outside the wire format. Only explicit
`kbDistill` turns can enable distillation. Untagged histories still recover
summaries, image results, feedback and edit outcomes by prefix. A legacy
distill marker restores its request card and wrap-up for review, but requires a
fresh distill action to enable edits. New typed text always stays a user bubble,
even if the user pastes an entire distillation request.

## The shape

Two layers and one gate. All three measure the same way, with
`PromptOptimizerAgent.occupiedChars`.

| | When it runs | Lossy? | Code |
|---|---|---|---|
| **Layer 1 — elide** | Before every request | No — the outgoing copy only; the DB keeps the original | `trimForSend` / `elide` |
| **Layer 2 — compact** | Once per turn, *outside* the tool loop | Yes — history is really replaced by an LLM summary | `maybeCompact` |
| **Gate — read cap** | Before every `read_knowledge_file` call | n/a — it bounds what enters | `readCapNow` → `ContextBudget.readCapChars` |

Layer 1 protects the last `_keepRecentTurns` **user** turns and stubs out bulky
knowledge reads before them. Layer 2 folds the turns before that boundary into
a summary — and, when size tripped the trigger, further: toward a retention
target below the trigger (0.45/0.7 of the budget), never keeping fewer than
two turns, and not at all when the head is just an earlier summary plus one
turn (`compactionBoundary`, standard 10 §3.1). The gap between trigger and
target is what stops a long turn from re-summarizing — and invalidating the
prompt cache — on every turn that follows it. The gate is what keeps a single turn from overflowing on its own,
because neither layer can help mid-loop (see *Accepted limits*).

**Layer 1 runs two windows, not one.** Image attachments leave after
`_keepAttachmentTurns` (2) where everything else gets `_keepRecentTurns` (6),
because they are not the same kind of cost. A knowledge read costs its
characters once; an attachment costs a re-upload and a fresh image-token bill
on *every request of every turn* it survives into — a dozen or more times per
turn in an agent loop, which is how one session came to upload 55 MB
(`docs/plans/2026-08-assistant-timeout.md`). Eliding early is cheap precisely
because it is reversible: liveness is derived (invariant 4), so the model can
call `view_image` again and pay for the picture only in the turn that needs it.

Inside that window a request still carries at most the newest `_maxLiveImages`
(3) images (standard 07 §3.6): one turn can view every reference, and the
window alone would re-upload all of them on every request of that turn. With
the per-model force-view-all flag the current turn keeps all of its images —
the flag promises the model saw every one before `submit_prompt` — and the cap
applies to older rounds only. Window and cap are one rule,
`_liveAttachmentIndices`.

Both boundaries come from `_boundaryOf`, and **`elide` and `liveViewedPaths`
must read the same one** — see invariant 4.

Per turn, in order: build the system prompt once → warn if it is oversized →
persist → maybe compact → loop { trim, request, calibrate, execute tools }.

## The window tri-state

`llm_models.context_window` is one nullable int encoding three states.
[`ContextBudget`](../../lib/services/llm/context_budget.dart) is the **only**
place that decodes it — two unrelated consumers (this agent, and image batching
in `web_scraper_service.dart`) must not drift on what `null` or `0` mean.

| Stored | Means | Set by |
|---|---|---|
| `null` | unset — assume a conservative default | never picking the control |
| `<= 0` | user asserts no practical limit | "unlimited" |
| `> 0` | an explicit token count | the 9-notch preset slider |

Use `ContextBudget.modeOf` / `.store` rather than comparing to `0` by hand.

### The pre-send size check is a backstop, not a third layer (2026-09-14)

`LLMService.request` / `requestStream` refuse a request with a typed
`LLMContextSizeError(estimatedTokens, contextWindow)` before sending it, because
local servers (Ollama's default `num_ctx`, llama.cpp) answer an oversized prompt
by silently dropping its head — system prompt first — and returning 200. The
window reaches the service as `LLMModelConfig.contextWindow` via the resolver;
the decision is `ContextBudget.estimateRequestTokens` + `exceedsWindow`.

It is built so that it **cannot fire on a turn this agent budgeted**:

- only a `specified` window is checked — unset and unlimited never are;
- the estimate divides by `preflightCharsPerToken` = 6.0, the most permissive
  ratio `calibrate` accepts, counts images at 258 tokens (the lowest provider
  cost) — a floor, the opposite bias of `charsPerToken`, which is right for
  budgeting and wrong for a hard refusal;
- it fires only past the window × `preflightMargin` (1.1).

Occupancy is kept under `window × perToken` chars by layer 2 and the read cap,
with `perToken ≤ 6`, so the estimate of any request the agent assembled stays
at or below the window. What it catches is what no budget produced: an
oversized single prompt from a refine/rename task, or a system prompt already
past the window (invariant 7 still only *warns* about a large one — the check
fires only when it is clearly beyond the whole window).

## Why characters, not tokens

Budgets are computed in the character domain and converted with
`ContextBudget.charsPerToken`. **The conversion is not a safety factor — a
larger value is more permissive** (`budget = tokens × ratio × charsPerToken`).
The pre-3.5 threshold implicitly assumed ~4 chars/token (an English figure);
against a Chinese knowledge base that let the budget run several times past the
real window, and requests failed before compaction ever fired.

When the provider reports `usage`, `ContextBudget.calibrate` divides the chars
actually sent by the tokens actually billed and the session switches to that
measured ratio. When it doesn't, the conservative default stands.

## The usage readout

The 上下文占用 card in the assistant's right panel shows the same accounting the
budget runs on, so the user can see a turn approaching compaction instead of
discovering it afterwards. `PromptOptimizerAgent.measureContext` builds it;
`ContextUsageSnapshot` (`services/assistant/assistant_context_usage.dart`) carries it; the
card is presentational and does no arithmetic beyond formatting — and turning
the snapshot's characters back into tokens with the ratio the snapshot carries.
The window is configured in tokens; printing characters made a 1M-token model
read `1.8M` once a session calibrated to ~1.7 chars/token.

Three things about it are load-bearing:

1. **It measures `trimForSend(history)`, not `history`.** Layer 1 is what the
   provider actually receives. A readout over the raw history keeps charging for
   every elided knowledge read the session ever did and never comes back down —
   the number would only ever grow, which is precisely the question the card is
   there to answer.
2. **Tool schemas are counted for display and *not* for the budget.**
   `occupiedChars` excludes them, and it is both the compaction basis and
   `calibrate`'s divisor — widening it would move the trigger for every existing
   session and re-scale every calibrated ratio. So `toolSchemaChars` is measured
   separately. The consequence is deliberate: the card's total is slightly
   larger than the number `shouldCompact` compares, and that direction is the
   safe one (the user sees the fuller figure). The bias partly cancels itself —
   `calibrate` divides a tools-free char count by a tokens count that includes
   them, so the observed ratio comes out low and the budget conservative.
3. **The system prompt and the tool schemas are *recorded*, not derived.**
   Neither is reconstructible from the session: the prompt is assembled per turn
   from a mode, a preset and (in knowledge mode) a file read off disk, and the
   tool list shrinks mid-turn when `read_knowledge_file` is withdrawn.
   `recordRequestBasis` writes both immediately before each request, which is
   why the readout tracks a turn as it runs rather than only at the end of it.
   Until the first request they are **absent from `slices`, not zero** — a
   session restored from the database knows its history exactly and knows
   nothing about the next system prompt, and the card draws that as '—'.

The window itself is the same tri-state, decoded by `ContextBudget.modeOf` and
converted with the session's calibrated ratio when it has one:

| Stored | Bar drawn against | Card says |
|---|---|---|
| `> 0` | `tokens × charsPerToken` | the fraction, plainly |
| `null` | `defaultWindowTokens × charsPerToken` | "no window set — this is the default assumption" |
| `<= 0` | nothing | the spend, and `Unlimited` in place of a denominator |

The unset row is not a cop-out: that assumption is what actually budgets the
turn, so drawing it shows what the app does. What the caption prevents is
presenting it as a measurement of *this* model.

## Invariants

Each of these is load-bearing, and breaking any of them fails *silently* —
nothing throws, the numbers just quietly stop meaning what they claim.

1. **`occupiedChars` includes the system prompt.** It is both the budget basis
   and the divisor in `calibrate`, so it must measure the same request the
   provider billed. It also counts attachments and tool-call argument JSON: a
   content-only tally misses a staged `write_knowledge_file` body entirely and
   over-grants the read budget by exactly that much.
2. **The read cap is recomputed per tool call, never per turn.** One assistant
   message routinely carries several `read_knowledge_file` calls. Computed once,
   every call in the batch claims the same remaining window — an *n*-fold
   overflow. Reading occupancy from `session.history` makes this fall out for
   free: each result is appended before the next call runs.
3. **Page size is determined by the file, not by the call.** Page numbers are
   cache keys (see invariant 4), so the same page must always mean the same
   bytes. A file that fits comes back whole as `1/1`; one that doesn't uses the
   constant `KnowledgeBaseService.pageSize`. Making the page size track the
   remaining window would make page 1 mean different things at different times.
   **One deliberate exception**: when the remaining window cannot hold even one
   full page (`maxChars < pageSize`, i.e. a cap in [2000, 8000)), the page
   shrinks to the cap rather than refusing small-window models any paged read
   at all. In that regime page numbers are *not* stable across reads — the
   worst consequence is a redundant re-read or a stale "already in context"
   note near exhaustion, both self-correcting on the next turn. Accepted, not
   an oversight.
4. **"Already read?" is derived from history, never tracked in a set.** It scans
   tool **results**, not the assistant's tool **calls** — the assistant message
   is appended to history *before* its calls execute, so matching on calls finds
   the read currently being executed and reports every read as a cache hit.
   Results also make failed reads (no `content` key) correctly not count.
   **The same rule now governs image re-views** (`liveViewedPaths`): a
   `view_image` request is only refused while the earlier attachment still sits
   inside the recent window — once layer 1 elides it (or compaction folds it),
   the model may view the image again. `viewedImagePaths` survives only as the
   UI's "has been looked at" badge and gates nothing the model asks for.
   **`elide` and `liveViewedPaths` must use the same boundary**
   (`_liveAttachmentIndices` — the attachment window and the image cap — never `recentBoundary`) — they are two halves of one
   rule: one decides whether the attachment is still in the request, the other
   whether the model may ask for it again. Point them at different windows and
   the model is refused a re-view of a picture it can no longer see, which is
   this deadlock rebuilt out of two correct-looking halves. Pinned directly by
   *liveness agrees with what is actually sent, at every distance* in
   `optimizer_image_liveness_test.dart`.
5. **Compaction measures the trimmed history**, not the raw one, or layer 1 is
   pointless.
6. **The unlimited budget is a constant, not derived.** `0 × ratio == 0`, so a
   derived ratio trigger would fire on every single turn.
7. **An oversized system prompt warns, it does not throw.** The window is a
   preset off a slider; a hard failure line would break setups that work today.
8. **Every tool call gets a paired result before the turn ends — except a valid
   `ask_user` call, which is the *one* deliberate exception.** Its result IS the
   user's answer, so the turn returns with the call dangling and the pending
   state is derived from that dangling call (invariant 4's philosophy:
   `pendingAskUser` is a history scan, never a flag). This is safe only because
   nothing sends the history while it dangles, and every path back into a turn
   pairs it first: `answerAskUser`, `resolvePendingAskUserAsFreeText` (free text
   typed while pending), or the self-healing cancel guard at the top of
   `runTurn`. Add a new way to start a turn and skip that guard, and the first
   request 400s on both providers.
9. **Only tool results may follow a suspended `ask_user` call's owning
   assistant message.** The turn loop gives the first valid, offered question
   priority and pairs every sibling call as deferred, without executing it.
   This preserves the original provider-signed message and shows the card even
   when a model batches tools. Siblings must be reissued after the answer if
   still needed. Their results carry `status: deferred`; restoration and
   compaction skip those calls when reconstructing prompts, edits, or questions.
   `canStageAskUser` remains a solo-dispatch guard: the loop passes
   only the priority question to the dispatcher. In particular, no `view_image`
   attachment may be appended while suspended, or the history would read
   `assistant(tool_calls) → tool → user → tool`. Providers reject that
   (docs/api/tools.md §3). `_pairDanglingAskUser` also checks adjacency at pairing
   time and, for a history written before this rail existed, strips the call
   rather than appending a misplaced tool message.
10. **A replayed history is repaired before it is trusted.** Stored rows can be
    dropped one by one (corrupt JSON, an unknown role — `loadMessages` skips
    both) and a crash can land between an assistant message and its results.
    `repairToolCallPairing` stubs every unanswered call with a `[not run]`
    result at the end of its batch, drops tool messages that answer nothing in
    their batch, strips empty-id calls and drops an assistant message left
    empty. It runs in `fromStored` and at the top of `runTurn` (after the
    ask_user guard, so invariant 8's own repair still decides that case), and
    exempts exactly one call: a valid `ask_user` at the very end of the
    history. The repair is deterministic, so the stored rows keep their old
    shape and every restore derives the same list; `persistedCount` is rebased
    to the first message that was never persisted.
11. **Edit outcomes reach the model as a record, once.** Staged
    `write_knowledge_file` cards do not block the turn, so the model cannot see
    what the user did with them. At the start of each turn `runTurn` appends one
    synthetic user message marked `[kb_edit_outcomes]` listing the edits decided
    since the last report — applied, rejected, or failed and why. It is
    persisted, so later requests keep the same prefix, and it states facts
    rather than giving instructions, so it cannot harden into a standing
    directive (standard 08 §3.6, 11 §21). It is not a real user turn
    (`isRealUserTurn` excludes this origin): boundaries, titles and the distill
    escalation ignore it, and restore does not render it as a chat line. Edits
    applied with confirmation off are marked reported at once — their tool
    result already said what happened. Which edits were reported is tracked in
    memory; a restored session's cards are inert chips, so nothing is left to
    report after a restart.

12. **A reply cut at the output limit runs none of its tool calls.** See
    *The output side*. Break it and a `write_knowledge_file` cut mid-content
    stages half a file with only the card's shrink check between it and disk.
13. **The compaction summary never contains a prompt the model re-typed.**
    The app appends the latest delivery itself, and carries an earlier
    summary's appended copy forward when no newer call exists. See *The
    output side*.

## The output side (2026-09-16)

Everything above budgets what the model is *sent*. What it may *say back*
is a second limit, and until 2026-09 the assistant had no answer to it: ①②③
sent no cap (a relay's default is often 4k–8k), ④ sent a fixed 8192 that
thinking shares, and one `submit_prompt` measures 6–8K tokens. The cap
itself is now per-model configuration, resolved in the protocol layer
(`llm-three-layer.md` → 输出上限). What lives here is what the agent does
around it:

- **A reply cut at the output limit runs none of its tool calls**
  (invariant 12). `finish_reason == 'length'` with tool calls used to execute
  the cut call with the empty arguments its half JSON decoded to —
  `submit_prompt` answered "prompt must not be empty", the model redid the
  analysis, and was cut in the same place until the round limit. Now every
  cut call is paired (the history must stay sendable) with
  `truncatedToolResult` — directed: answer with the call alone, tighten, do
  not restart — and a second cut in a row ends the turn with
  `truncationStopNoticeToken`, whose card jumps to the model's editor. A cut
  plain-text reply is kept as what the model said, marked `truncated` on its
  entry (narration beside cut calls too); a cut reply with *nothing* in it —
  thinking spent the whole cap, ③ with a small `maxOutputTokens` does this —
  counts toward the stop like a cut call, or the user would see nothing at
  all. Entries record `modelDbId`, so the card's jump opens the editor of
  the model that produced the reply, not whatever the picker shows now. Both
  survive a restart: the agent stamps them on the stored assistant message
  (`LLMMessage.truncated` / `modelDbId`, host bookkeeping no protocol reads,
  written to the JSON only when set) and `fromStored` reads them back.
  `LLMMessage.deliverable` rides the same way: under an analysis preset
  (`PresetOutputKind.analysis`, A3e) the text reply that closes a turn *is*
  the result, and the flag is how the transcript knows which reply to offer
  for copying — never the final round's status report, never a knowledge
  session. The
  sub-agent loop applies the same rule (`maxTruncatedRounds`, in
  `sub_agent_runner.dart` because the agent library imports it, not the
  reverse). Pinned by `optimizer_truncation_test.dart`.
- **The summary never asks the model to re-type a prompt** (invariant 13).
  The summarizer used to be told to keep "the LATEST submitted prompt in
  full" — a 6–8K-token document re-typed by a non-streaming call whose
  deadline assumed 4096. Prompt bodies are now omitted from its input (the
  notes stay; they are what distinguished the versions), and the app appends
  the latest delivery under `latestPromptMarker` when the fold takes it.
  Four rules make that hold: a delivery still in the kept tail is not
  duplicated (the next fold that takes it appends it then); once the call
  itself has been folded away the only copy is the one appended to the
  earlier summary, so `_latestSubmittedPrompt` carries that forward — and
  `_serializeForSummary` strips it from the earlier summary's text so the
  summarizer never sees it; a cut call (empty arguments, invariant 12) is
  skipped, as restore skips it, so it cannot hide the accepted version
  before it; and `compactionBoundary` projects the carried prompt's size
  into the fold (`carriedPromptChars`), or a 6–8K-token document would land
  on top of the retention target every time. Restore reads the summary's
  `[Latest submitted prompt] vN` back into `refinedPrompt` and the version
  counter, so a session folded and reopened does not number its next
  delivery v1 under prose about v3. Pinned by
  `optimizer_compaction_test.dart` (the re-compaction and cut-call cases
  are the ones review found).
- **The one delivery is the only place its text goes.** Every mode's prompt
  ends with `_terseDeliveryNote`; the sub-agent prompts bound their answers
  (~1500 / ~800 words) because the parent reads an 800-char summary anyway.
- **Knowledge writes send one section, stage the whole file.**
  `write_knowledge_file` takes `mode` (`replace_file` | `replace_section` |
  `append`) and `section` (a heading line as the file spells it);
  `KnowledgeBaseService.spliceSection` splices the section into the file the
  model already read, and `_stageKbEdit` gets the spliced whole file — so
  the diff card, the read-before-write rail and `suspiciousShrink` are
  untouched. A heading not in the file is a tool error listing the file's
  headings, never an append beside the old rule. Three rails the section
  modes needed on top of the whole-file one: a second section edit to the
  same file in one turn chains on the still-pending card's content
  (`_pendingKbEditContent`), so applying the cards in order applies both
  and applying the second alone conflicts audibly; on a paged file the page
  holding the heading must be a live read (`_sectionOnUnreadPage` — a
  whole-file read covers everything), or a section on an unread page would
  be rewritten from a guess; and `section` with no `mode` means the section
  mode, because the default is the one destructive choice. Pinned by
  `knowledge_base_splice_test.dart`.

## What about a session may change (2026-09-20, `A3d`)

`session.mode` has two halves, and only one of them is fixed.

- **What the session works from — a task preset or the knowledge base — is
  fixed for its lifetime.** The two histories cannot continue each other: a
  preset conversation has no file map in its system prompt and no knowledge
  reads to build on, and a knowledge conversation's reads mean nothing to a
  preset. That switch is `WorkbenchUIState.newOptimizerSession`.
- **What a knowledge session is used for — `knowledgeBase` (write prompts) or
  `knowledgeEdit` (maintain the base) — may change mid-conversation**, through
  `PromptOptimizerSession.switchKnowledgeUse`. Nothing in the history depends
  on which of the two it was: both read the same files through the same tools,
  and the write tools already came and went inside one session before this —
  a distill request attaches them for a turn (`hasPendingKbDistill`). The
  system prompt and the tool list are rebuilt per turn from `session.mode`
  (`runTurn` reads `usesKnowledgeBase` and `canWriteKnowledge` once, at its
  top), so the switch lands on the next question.

What keeps it safe:

- **Refused while a turn runs.** The turn read the mode when it started; the
  write executor re-checks `canWriteKnowledge` per call, and a mode flipped
  under it would have that gate answer for a different turn than the one
  asking. The panel locks the switch during a turn and
  `_handleAssistantModeChange` checks the queue as well; the session's own
  refusal is the gate that holds if both are wrong — and
  `WorkbenchUIState.setAssistantMode` drops a refused switch rather than
  falling through to a new session.
- **Staged edits outlive the switch.** `applyStagedKbEdit` is the user's act,
  gated on the card's state and never on the mode, and `_drainKbEditOutcomes`
  runs in every mode — invariant 11 holds after 维护 → 出词.
- **The divider is not history.** `switchKnowledgeUse` appends a transcript
  notice (`kbUseMaintainNoticeToken` / `kbUseWriteNoticeToken`) and nothing to
  `history`: it is a fact about the interface, and the model learns the change
  from the next request's prompt and tools. A restored session therefore does
  not replay it — the same trade a restored `kbEdit` card makes. Two switches
  with nothing said between them leave one divider (replaced, never removed:
  the transcript only grows, and the chat keys rows by index).
- **The stored mode follows.** `upsertSession` now writes `mode` on update as
  well as insert, and `setSessionMode` records a switch at once so that
  quitting before the next turn does not restore into the mode that was left.

Pinned by `test/screens/workbench/assistant/assistant_kb_use_switch_test.dart`.

## Accepted limits

- **No mid-loop compaction, structurally.** `maybeCompact` runs outside the
  tool loop, `recentBoundary` counts only user messages (so the current turn's
  tool results are always inside the protected window), and `compactionBoundary`
  never folds the last two turns anyway. **A single turn can pin the context at
  `window − reserve` until it ends.** The read cap and dropping
  `read_knowledge_file` from the tool list once exhausted are the only brakes.
- **Compaction can never rescue the system prompt** — it only folds history. The
  file map lives in the system prompt and is re-sent in full every request, so
  past ~half the window the turn is doomed and the warning is the only signal.
- `charsPerToken` is a heuristic, and the first request of a session has no
  calibration yet. A very large single-shot read of pure CJK can still overflow.

## Rejected, and why

- **Reading token counts from provider metadata as the occupancy basis.**
  `usage` is optional in the OpenAI-compatible response; llama.cpp, LM Studio
  and various proxies omit it, which reads as *zero* occupancy — on exactly the
  small local models that overflow first. It is used opportunistically for
  calibration, never as the basis.
- **Offset-based cache keys / range-containment checks.** Only needed if page
  size were dynamic; invariant 3 removes the dynamism instead, at the cost of a
  20K file paging as 3 pages rather than 2. No new correctness surface.
- **One window for everything layer 1 protects.** Attachments and knowledge
  reads were on the same six-turn boundary until 2026-08. It reads as
  symmetry, but the two costs are not comparable — see *The shape* — and the
  symmetric version meant every request of a six-turn conversation re-uploaded
  every picture the session had ever looked at.
- **A `Set` of read pages.** This was the pre-3.5 implementation and it
  deadlocked: nothing invalidated the key when `elide` or `maybeCompact`
  removed the content it pointed at, so the model was told "already in the
  conversation — refer to the earlier result" about content that no longer
  existed, with no way to recover. Restarting the app fixed it (restore rebuilt
  the set from surviving rows), which is why it was hard to reproduce. Deriving
  liveness means there is nothing to invalidate. **The image-view path kept the
  old `Set` pattern until 2026-08** — `viewedImagePaths` gated re-views without
  anything invalidating it — and exhibited exactly this deadlock before moving
  to the same derivation (`liveViewedPaths`).
- **Continuing a cut tool call.** No family can resume a `tool_use` mid
  argument, and ④ 4.6+ removed assistant prefill; the directed retry of
  invariant 12 is the most the loop can do, and the cap is the user's to
  raise. A fixed default cap for ①③ was rejected for the same reason the
  timeout round rejected it: it 400s on a model whose ceiling is lower, and
  the user has nowhere to switch it off — a per-model number has neither
  problem.
- **Hard truncation as the compaction fallback.** Until 2026-09 a failed or
  empty summary replaced everything before the recent window with a one-line
  "earlier conversation was truncated" note, and flagged the rows compacted.
  One network blip permanently discarded the early context. A failed summary
  now changes nothing (standard 10 §3.4): the turn runs uncompacted, layer 1
  still elides, and the trigger fires again next turn. Pinned by
  `optimizer_compaction_test.dart`.
- **History indexes as markers.** `knowledgeStaleAt` stored the history length
  at each write until 2026-09. Compaction shrinks the history and the pairing
  repair (invariant 10) inserts stubs, and neither rebased the index — after
  one compaction it pointed past the end of the history, no re-read of that
  file ever counted again, and the read-before-write rail refused the file for
  the rest of the session. The marker is now the message object itself
  (standard 10 §3.2); a marker no longer in the history was folded away, so
  every surviving read came after the write. `maybeCompact` holds its
  boundary message across the summary `await` for the same reason.

## Cancellation (what the stop button actually stops)

Stopping is cooperative — nothing is forcibly killed — but the thing that made
it ineffective was the *granularity* of the checkpoints, not their nature. The
agent loops checked a flag between turns and between tool calls, and **a turn
is one long request**, so essentially all of the waiting happened at a point
nothing was watching. Pressing stop left the in-flight request running to
completion, let the retry loop re-send it up to `retryCount` more times, and
then wrote the answer into the conversation as if nothing had happened.

`LLMService.request` takes an `isCancelled` hook and polls it at three points:

| Point | What it buys |
|---|---|
| before each attempt | a stopped turn opens no new connection — the retry loop stops extending it |
| between stream chunks | leaving the `await for` cancels the subscription: **the only real interruption available** |
| after the reply is complete | a withdrawn caller is never handed the answer (throws `LLMCancelled`) |

**Both aborts are real (2026-09-14).** The HTTP client is pooled per endpoint
(`LLMModelConfig.createClient`) and its `close()` only releases a lease —
closing the inner one would tear down every other request sharing that
connection. So instead of closing anything, `LLMService` gives each attempt an
abort trigger in its options (`llmAbortTriggerKey`), and the protocols'
non-streaming sends go through `sendJsonRequest`, an abortable request wired to
it. A 250 ms watcher completes the trigger when the hook (chained with any
probe the caller put in the options — never replacing it) turns true, and the
attempt's `finally` completes it whenever the attempt ends, which is what
stops a timed-out non-streaming request from running on upstream. An aborted
attempt is never retried; aborted by a cancel it surfaces as `LLMCancelled`.
The streaming abort is unchanged: leaving the `await for` cancels the
subscription.

`LLMCancelled` is its own type because three places must tell it apart from a
failure: `isRetryable` has to answer false (otherwise a cancel buys two more
requests), a caller must not raise an error card for it (nobody needs to be
told the button they pressed worked), and it must be distinguishable from "the
model returned nothing" — only one of those may be written into a
conversation.

**The delivery-time check is not redundant with the hook.** A reply can arrive
complete a moment before stop is pressed; the hook cannot catch that. Whether
the answer was *generated* after the press or merely *delivered* after it, "I
pressed stop and it answered anyway" is the same bug — so `runTurn` asks again
after the `await` returns and before anything reaches history.

Usage accounting happens **before** the cancellation check: whatever streamed
was really generated and really billed, so it belongs in the usage table even
though the half-received reply must not enter the conversation.

The same hook is threaded through `SubAgentRunner` (a delegate turn is part of
the parent turn from the user's side of the button) and `AiRenameAgent` (the
same bug, the same one line). The sub-agent converts `LLMCancelled` into
`SubAgentResult(cancelled: true)` — letting it escape would surface a stop as
a failed delegation.

**Consequence for the UI.** The chat view hides the stop button once the task
leaves `pending`/`processing`, so a session whose `isRunning` outlived its
task used to show a spinner with no way to stop it. That state was the
symptom, not the disease: the turn now returns at the next chunk boundary, so
it resolves on its own rather than needing a "stopping…" affordance.

## Tests

Pure functions are pinned directly; prefer adding to these over end-to-end runs.

| File | Covers |
|---|---|
| `test/services/assistant/execution/assistant_turn_policy_test.dart` | Round budgets, reference capabilities, write authorization, tool withdrawal and the hosted image cutoff |
| `test/services/llm/context_budget_test.dart` | tri-state, ratio math, reserve scaling, `budgetChars < window` for every preset |
| `test/services/assistant/optimizer_context_budget_test.dart` | `shouldCompact`, `occupiedChars`, per-call cap, exhaustion |
| `test/services/assistant/optimizer_compaction_boundary_test.dart` | fold to the retention target, the two-turn floor, the summary-plus-one skip, no re-compaction the next turn, the `compaction` usage tag |
| `test/services/assistant/optimizer_compaction_test.dart` | a failed or empty summary leaves the history untouched; the next turn retries |
| `test/services/assistant/optimizer_context_usage_test.dart` | the readout: role split, trimmed-not-raw history, window tri-state, unmeasured slices |
| `test/screens/workbench/assistant/optimizer_context_card_test.dart` | the card's four states (unmeasured / configured / assumed / unlimited) at both panel widths |
| `test/services/assistant/optimizer_kb_liveness_test.dart` | the three deadlock scenarios (elided / compacted / in-flight) |
| `test/services/assistant/optimizer_history_repair_test.dart` | invariant 10: stubs, orphan/duplicate drops, empty ids, the trailing ask_user exemption, idempotence, restore |
| `test/services/assistant/knowledge_base_paging_test.dart` | boundary snapping, determinism, degenerate input |
| `test/services/assistant/knowledge_base_read_cap_test.dart` | whole-file vs paged, undersized windows |
| `test/services/assistant/optimizer_image_liveness_test.dart` | image re-view liveness: fresh / elided / compacted; the two windows' different sizes; `elide` and `liveViewedPaths` agreeing at every distance |
| `test/services/assistant/optimizer_image_cap_test.dart` | the newest-three cap across turns; re-view after the cap drops an image; force-view-all keeping the current turn; cap and liveness agreeing at every count |
| `test/services/llm/llm_cancellation_test.dart` | `LLMCancelled` classification, and the sub-agent turning it into a cancelled result rather than a failure |
| `test/services/llm/openai_chat_payload_test.dart` | reasoning echo-back, inline `<think>` split (sync + cross-chunk), in-body error envelopes |
| `test/services/assistant/optimizer_truncation_test.dart` | invariant 12: a cut call is not run, its result shape, two cuts end the turn, a whole reply resets the count, a cut text reply is marked; the sub-agent's two cases |
| `test/services/assistant/knowledge_base_splice_test.dart` | section modes: span to the next same-or-higher heading, nested headings go with their parent, first of duplicate headings, fenced code ignored, CRLF kept, not-found lists headings, append into a section / the file / an empty file |

**Not covered end-to-end:** the model dialog's tri-state control and the
Settings summary-ratio dropdown have never been driven through a real UI run.
