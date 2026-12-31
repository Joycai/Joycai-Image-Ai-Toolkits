/// Operating mode of the prompt assistant.
///
///  * [systemPrompt] — classic behavior: the user picks a system-prompt
///    preset (or writes a custom one) that steers the optimization.
///  * [knowledgeBase] — the assistant works as an agent over the user's local
///    knowledge base folder: it reads rule/template files on demand
///    (progressive disclosure) and builds prompts according to them. Uses a
///    built-in system prompt; user presets do not apply.
///  * [knowledgeEdit] — maintenance mode: everything [knowledgeBase] can do,
///    plus proposing edits to the knowledge files themselves. Edits are staged
///    for the user to preview and approve; the agent never writes to disk.
///
/// Persisted by name with a fallback, so adding a value stays backward
/// compatible — an older build restoring a newer row degrades to
/// [systemPrompt] rather than failing.
enum AssistantMode { systemPrompt, knowledgeBase, knowledgeEdit }
