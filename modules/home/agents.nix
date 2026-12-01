{ config, pkgs, lib, ... }:

let
  # dot_codex/modify_private_config.toml と同一の11キー。ローカルキーは保持される
  codexSharedKeys = ''
    .model = "gpt-6-astra"
    | .model_reasoning_effort = "medium"
    | .default_subagent_model = "gpt-5.6-luna"
    | .default_subagent_reasoning_effort = "max"
    | .service_tier = "default"
    | .approvals_reviewer = "auto_review"
    | .approval_policy = "on-request"
    | .sandbox_mode = "workspace-write"
    | .features.context_management.experimental_mode = true
    | .marketplaces.ponytail.source_type = "git"
    | .marketplaces.ponytail.source = "https://github.com/DietrichGebert/ponytail.git"
    | .plugins."ponytail@ponytail".enabled = true'';
  ompSharedSettings = {
    symbolPreset = "nerd";
    composer.shape = "band";
    theme.dark = "dark-solarized";
    memory.backend = "mnemopi";
    mnemopi = {
      scoping = "per-project-tagged";
      embeddingVariant = "multilingual";
      autoRecall = true;
    };
    edit.mode = "hashline";
    astGrep.enabled = true;
    github.enabled = true;
    security.enabled = true;
    checkpoint.enabled = true;
    plan.defaultOnStartup = false;
    statusLine = {
      transparent = false;
      compactThinkingLevel = true;
      showHookStatus = true;
    };
    hideThinkingBlock = false;
    interruptMode = "immediate";
    dev = {
      autoqaConsent = "denied";
      autoqa = false;
    };
    task = {
      eager = "default";
      enableEffort = false;
      disabledAgents = [ "codex-rescue" ];
    };
    colorBlindMode = false;
    skillful = true;
    compaction.methodOrder = [ "remote" "snapcompact" "handoff" "shake" "soft" ];
    lsp.formatOnWrite = false;
    tools = {
      xdev = true;
      xdevDocs = "catalog";
    };
  };
in
{
  xdg.configFile."omp/shared.yml".source =
    (pkgs.formats.yaml { }).generate "omp-shared.yml" ompSharedSettings;
  programs.zsh.sessionVariables.PI_CONFIG_FILES = "${config.xdg.configHome}/omp/shared.yml";

  home.file.".agents/AGENTS.md".source = ../../config/agents/AGENTS.md;

  # 全ホスト・全 cwd で効く omp の常時適用ルール(global sticky)。
  # 同内容の repo .omp/RULES.md を単一ソースとして ~/.omp/agent/ へ deploy する
  home.file.".omp/agent/RULES.md".source = ../../.omp/RULES.md;
  home.file.".omp/agent/WATCHDOG.md".source = ../../config/agents/WATCHDOG.md;
  home.file.".omp/agent/lsp.json".text = builtins.toJSON {
    servers.gopls = {
      command = "${pkgs.mise}/bin/mise";
      args = [ "exec" "--" "gopls" ];
      rootMarkers = [ "go.work" "go.mod" ".git" ];
    };
  };

  home.file.".codex/AGENTS.md".text = builtins.readFile ../../config/agents/AGENTS.md + ''

    # Codex-specific instructions

    <!-- context7 -->
    Use the `ctx7` CLI to fetch current documentation whenever the user asks about a library, framework, SDK, API, CLI tool, or cloud service -- even well-known ones like React, Next.js, Prisma, Express, Tailwind, Django, or Spring Boot. This includes API syntax, configuration, version migration, library-specific debugging, setup instructions, and CLI tool usage. Use even when you think you know the answer -- your training data may not reflect recent changes. Prefer this over web search for library docs.

    Do not use for: refactoring, writing scripts from scratch, debugging business logic, code review, or general programming concepts.

    ## Steps

    1. Resolve library: `npx ctx7@latest library <name> "<user's question>"` — use the official library name with proper punctuation (e.g., "Next.js" not "nextjs", "Customer.io" not "customerio", "Three.js" not "threejs")
    2. Pick the best match (ID format: `/org/project`) by: exact name match, description relevance, code snippet count, source reputation (High/Medium preferred), and benchmark score (higher is better). If results don't look right, try alternate names or queries (e.g., "next.js" not "nextjs", or rephrase the question)
    3. Fetch docs: `npx ctx7@latest docs <libraryId> "<user's question>"`
    4. Answer using the fetched documentation

    You MUST call `library` first to get a valid ID unless the user provides one directly in `/org/project` format. Use the user's full question as the query -- specific and detailed queries return better results than vague single words. Do not run more than 3 commands per question. Do not include sensitive information (API keys, passwords, credentials) in queries.

    If a project or question specifies a version, pass that version or range to `ctx7 docs` with `--tag`. Context7 may return the closest indexed documentation rather than an exact match.

    If a command fails with a quota error, inform the user and suggest `npx ctx7@latest login` or setting `CONTEXT7_API_KEY` env var for higher limits. Do not silently fall back to training data.
    Run Context7 CLI requests outside Codex's default sandbox. If a Context7 CLI command fails with DNS or network errors such as ENOTFOUND, host resolution failures, or fetch failed, rerun it outside the sandbox instead of retrying inside the sandbox.
    <!-- context7 -->
  '';

  home.file.".local/bin/agent-skills-sync" = {
    source = ../../config/agent-skills-sync;
    executable = true;
  };

  # 既存 ~/.codex/config.toml に共有11キーのみ上書きマージする (chezmoi modify-template 相当)
  home.activation.codex-merge = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    conf="$HOME/.codex/config.toml"
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    if [[ -f "$conf" ]]; then
      if ! ${pkgs.remarshal}/bin/remarshal -f toml -t json < "$conf" \
          | ${lib.getBin pkgs.jq}/bin/jq '${codexSharedKeys}' \
          | ${pkgs.remarshal}/bin/remarshal -f json -t toml > "$tmp"; then
        echo "codex-merge: failed to merge shared keys into $conf" >&2
        exit 1
      fi
    else
      # 新規ホスト: 共有キーのみの config をシードする (chezmoi modify_ と同挙動)
      if ! printf '{}' | ${lib.getBin pkgs.jq}/bin/jq '${codexSharedKeys}' \
          | ${pkgs.remarshal}/bin/remarshal -f json -t toml > "$tmp"; then
        echo "codex-merge: failed to seed $conf" >&2
        exit 1
      fi
    fi
    $DRY_RUN_CMD mv "$tmp" "$conf"
  '';

  # init/run_after_90_sync_agent_skills.sh.tmpl 相当
  # activation PATH には per-user profile が含まれないため、mise を明示的に解決する
  home.activation.skills-sync = lib.hm.dag.entryAfter [ "codex-merge" ] ''
    export PATH="/etc/profiles/per-user/''${USER:-$USER}/bin:$HOME/.nix-profile/bin:$HOME/.local/bin:$PATH"
    # apm は GitHub の公開リポジトリを git(HTTPS)で取得する。global gitconfig の
    # insteadOf(HTTPS→SSH 書換え)が鍵未配置・agent 未ロードの非対話 activation を
    # 壊すため、global 設定を切る。private な skill source はこの隔離の下では
    # activation 中に認証できない
    export GIT_CONFIG_GLOBAL=/dev/null
    if command -v mise >/dev/null 2>&1; then
      $DRY_RUN_CMD mise install apm uv
      $DRY_RUN_CMD mise exec -- uv run --script "$HOME/.local/bin/agent-skills-sync"
    else
      echo "skills-sync: mise not found on activation PATH; skipping" >&2
    fi
  '';
}
