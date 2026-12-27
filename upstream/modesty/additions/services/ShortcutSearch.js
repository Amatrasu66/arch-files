.pragma library

var STOPWORDS = {
    "a": 1, "about": 1, "all": 1, "also": 1, "am": 1, "an": 1, "and": 1,
    "any": 1, "are": 1, "around": 1, "as": 1, "at": 1, "be": 1, "bind": 1,
    "binds": 1, "bouncing": 1, "by": 1, "can": 1, "computer": 1, "could": 1,
    "did": 1, "do": 1, "does": 1, "every": 1, "everywhere": 1, "for": 1,
    "from": 1, "get": 1, "give": 1, "has": 1, "have": 1, "help": 1, "here": 1,
    "hotkey": 1, "hotkeys": 1, "how": 1, "i": 1, "if": 1, "im": 1, "in": 1,
    "into": 1, "is": 1, "it": 1, "its": 1, "just": 1, "key": 1, "keybind": 1,
    "keybinds": 1, "keys": 1, "laptop": 1, "like": 1, "look": 1, "looking": 1,
    "make": 1, "many": 1, "me": 1, "more": 1, "much": 1, "my": 1, "need": 1, "of": 1,
    "on": 1, "one": 1, "or": 1, "pc": 1, "place": 1, "please": 1, "see": 1,
    "shortcut": 1, "shortcuts": 1, "should": 1, "shows": 1, "some": 1,
    "something": 1, "tell": 1, "that": 1, "the": 1, "then": 1, "there": 1,
    "this": 1, "to": 1, "trying": 1, "turn": 1, "use": 1, "used": 1, "using": 1,
    "want": 1, "was": 1, "were": 1, "what": 1, "when": 1, "where": 1,
    "which": 1, "with": 1, "without": 1, "would": 1
};

var KEY_ALIASES = {
    "mod": "super",
    "meta": "super",
    "win": "super",
    "windows": "super",
    "cmd": "super",
    "command": "super",
    "control": "ctrl",
    "escape": "esc",
    "return": "enter",
    "del": "delete",
    "slash": "/"
};

var CONCEPT_GROUPS = [
    ["app", "apps", "application", "applications", "installed", "program", "programs", "software", "launcher", "grid", "drawer", "fuzzel", "browse", "list"],
    ["search", "find", "lookup", "palette", "spotlight", "query", "command", "commands", "run"],
    ["shortcut", "shortcuts", "hotkey", "hotkeys", "keybind", "keybinds", "cheatsheet", "cheat", "reference", "inhibit", "inhibitor"],
    ["close", "kill", "quit", "exit", "destroy", "force", "frozen", "freeze", "stuck", "hung", "unresponsive", "terminate"],
    ["sound", "audio", "volume", "speaker", "speakers", "loud", "louder", "quiet", "quieter", "softer", "silence", "silent", "mute", "unmute", "mic", "microphone", "pipewire"],
    ["up", "raise", "louder", "brighter", "increase", "higher", "more", "expand", "bigger", "grow"],
    ["down", "lower", "quieter", "softer", "darker", "dim", "dimmer", "decrease", "less", "shrink", "smaller"],
    ["bright", "brightness", "backlight", "dim", "darker", "lighter", "sun", "gamma", "display"],
    ["wifi", "wi-fi", "internet", "network", "wireless", "hotspot", "connect"],
    ["bluetooth", "bt", "headphone", "headphones", "earbud", "earbuds", "buds", "airpods", "headset", "pair", "paired", "peripheral", "peripherals"],
    ["screenshot", "screengrab", "capture", "snip", "snipping", "snapshot", "grab", "picture", "photo", "print", "printscreen", "region", "area", "fullscreen"],
    ["clipboard", "clip", "cliphist", "copied", "paste", "history"],
    ["wallpaper", "wallpapers", "background", "bg", "skwd", "skwd-wall", "slices", "radial"],
    ["lock", "away", "afk", "secure", "lockscreen"],
    ["power", "shutdown", "poweroff", "turnoff", "off", "reboot", "restart", "suspend", "sleep", "logout", "signout", "dpms", "session"],
    ["settings", "setting", "preferences", "prefs", "config", "configure", "customize", "customization", "control", "dashboard", "quicksettings", "panel"],
    ["notification", "notifications", "notif", "notifs", "alert", "alerts", "toast", "toasts", "dnd"],
    ["note", "notes", "scratchpad", "memo", "jot", "todo"],
    ["calendar", "date", "schedule", "month", "week", "agenda"],
    ["media", "music", "song", "songs", "track", "tracks", "play", "pause", "playback", "skip", "next", "prev", "previous", "stop", "player", "album", "mpris"],
    ["terminal", "shell", "console", "bash", "zsh", "cli", "kitty", "prompt"],
    ["browser", "web", "tab", "tabs", "bookmark", "bookmarks", "incognito", "private", "reload", "refresh"],
    ["file", "files", "folder", "folders", "explorer", "directory", "directories", "manager", "luciole", "nautilus"],
    ["window", "windows", "pane", "panes", "column", "columns", "split", "tile", "tiled", "float", "floating", "fullscreen", "maximize", "minimize", "resize", "width", "height", "center", "focus", "switch", "cycle", "move", "swap", "overview", "expose", "consume", "expel"],
    ["workspace", "workspaces", "virtual", "desktop", "monitor", "monitors", "screen", "screens"],
    ["island", "capsule", "notch", "pill", "bar", "modesty"],
    ["accessibility", "reader", "screenreader", "narrator", "orca"],
    ["editor", "code", "vim", "nvim", "neovim", "lazyvim", "save", "format"],
    ["git", "commit", "push", "pull", "branch", "diff", "stage", "lazygit"],
    ["ai", "assistant", "luma", "voice", "agent", "opencode", "antigravity"]
];

var CONCEPT_INDEX = (function buildConceptIndex() {
    var map = {};
    for (var i = 0; i < CONCEPT_GROUPS.length; i++) {
        var group = CONCEPT_GROUPS[i];
        for (var j = 0; j < group.length; j++) {
            var word = group[j];
            if (!map[word]) map[word] = [];
            map[word].push(i);
        }
    }
    return map;
})();

var APP_HINT_WORDS = {
    "kitty": 1, "zsh": 1, "bash": 1, "nvim": 1, "neovim": 1, "vim": 1,
    "lazyvim": 1, "git": 1, "lazygit": 1, "opencode": 1, "antigravity": 1,
    "browser": 1, "brave": 1, "chrome": 1, "firefox": 1, "helium": 1,
    "luciole": 1, "nautilus": 1, "yazi": 1, "vscode": 1, "tmux": 1
};

function normalizeText(str) {
    return String(str || "")
        .toLowerCase()
        .replace(/wi-fi/g, "wifi")
        .replace(/screen[\s-]?shot/g, "screenshot")
        .replace(/print[\s-]?screen/g, "printscreen")
        .replace(/screen[\s-]?reader/g, "screenreader")
        .replace(/turn\s+off/g, "turnoff")
        .replace(/write\s+down/g, "write")
        .replace(/jot\s+down/g, "note")
        .replace(/log\s+out/g, "logout")
        .replace(/sign\s+out/g, "signout")
        .replace(/power\s+off/g, "poweroff")
        .replace(/force\s+quit/g, "force quit")
        .replace(/[^a-z0-9+/\s-]/g, " ")
        .replace(/\s+/g, " ")
        .trim();
}

function splitTokens(str) {
    var norm = normalizeText(str).replace(/[+/\-]/g, " ");
    if (!norm) return [];
    var parts = norm.split(/\s+/);
    var out = [];
    for (var i = 0; i < parts.length; i++) {
        if (parts[i]) out.push(parts[i]);
    }
    return out;
}

function stem(word) {
    if (word.length <= 3) return word;
    if (word.length > 5 && word.slice(-3) === "ies") return word.slice(0, -3) + "y";
    if (word.length > 5 && word.slice(-3) === "ing") return word.slice(0, -3);
    if (word.length > 4 && word.slice(-2) === "ed") return word.slice(0, -2);
    if (word.length > 4 && word.slice(-2) === "es") return word.slice(0, -2);
    if (word.length > 3 && word.slice(-1) === "s" && word.slice(-2) !== "ss") return word.slice(0, -1);
    return word;
}

function editDistance(a, b, limit) {
    if (Math.abs(a.length - b.length) > limit) return limit + 1;
    var m = a.length;
    var n = b.length;
    var prev = [];
    var curr = [];
    var j;
    for (j = 0; j <= n; j++) prev[j] = j;
    for (var i = 1; i <= m; i++) {
        curr[0] = i;
        var rowMin = curr[0];
        var ca = a.charCodeAt(i - 1);
        for (j = 1; j <= n; j++) {
            var cost = ca === b.charCodeAt(j - 1) ? 0 : 1;
            var del = prev[j] + 1;
            var ins = curr[j - 1] + 1;
            var sub = prev[j - 1] + cost;
            var val = del < ins ? del : ins;
            if (sub < val) val = sub;
            curr[j] = val;
            if (val < rowMin) rowMin = val;
        }
        if (rowMin > limit) return limit + 1;
        var tmp = prev;
        prev = curr;
        curr = tmp;
    }
    return prev[n];
}

function mapKeyToken(tok) {
    return KEY_ALIASES[tok] || tok;
}

function unique(arr) {
    var seen = {};
    var out = [];
    for (var i = 0; i < arr.length; i++) {
        if (!seen[arr[i]]) {
            seen[arr[i]] = 1;
            out.push(arr[i]);
        }
    }
    return out;
}

function expandTokenConcepts(token) {
    var groups = CONCEPT_INDEX[token] || CONCEPT_INDEX[stem(token)];
    if (!groups) return [];
    var expanded = [];
    for (var i = 0; i < groups.length; i++) {
        var g = CONCEPT_GROUPS[groups[i]];
        for (var j = 0; j < g.length; j++) {
            expanded.push(g[j]);
        }
    }
    return unique(expanded);
}

function wordMatchesToken(candidate, queryTok, queryStem, allowFuzzy) {
    if (!candidate) return 0;
    if (candidate === queryTok) return 3;
    var candStem = stem(candidate);
    if (queryStem.length >= 3 && candStem === queryStem) return 2.5;
    if (queryTok.length >= 4 && (candidate.indexOf(queryTok) === 0 || (candidate.length >= 4 && queryTok.indexOf(candidate) === 0))) return 2;
    if (allowFuzzy && queryTok.length >= 4 && candidate.length >= 4) {
        var limit = queryTok.length >= 7 ? 2 : 1;
        if (editDistance(queryTok, candidate, limit) <= limit) return 1.5;
    }
    return 0;
}

function fieldBestMatch(tokens, queryTok, queryStem, allowFuzzy) {
    var best = 0;
    for (var i = 0; i < tokens.length; i++) {
        var m = wordMatchesToken(tokens[i], queryTok, queryStem, allowFuzzy);
        if (m > best) {
            best = m;
            if (best === 3) return best;
        }
    }
    return best;
}

function prepareQuery(rawQuery) {
    var norm = normalizeText(rawQuery);
    var allTokens = splitTokens(rawQuery);
    if (allTokens.length === 0) return null;

    var keyTokens = [];
    var meaningful = [];
    var hasAppHint = false;
    for (var i = 0; i < allTokens.length; i++) {
        var tok = allTokens[i];
        var mapped = mapKeyToken(tok);
        keyTokens.push(mapped);
        if (APP_HINT_WORDS[tok]) hasAppHint = true;
        if (!STOPWORDS[tok]) meaningful.push(tok);
    }

    // If query consisted entirely of stopwords (e.g. "shortcut"), fall back to raw tokens
    if (meaningful.length === 0) {
        meaningful = allTokens.slice();
    }

    var tokenSpecs = [];
    var seen = {};
    for (var k = 0; k < meaningful.length; k++) {
        var t = meaningful[k];
        if (seen[t]) continue;
        seen[t] = 1;
        tokenSpecs.push({
            tok: t,
            stem: stem(t),
            keyTok: mapKeyToken(t),
            synonyms: expandTokenConcepts(t)
        });
    }

    return {
        rawNorm: norm,
        keyChord: keyTokens.join(" "),
        hasPlus: rawQuery.indexOf("+") >= 0,
        hasAppHint: hasAppHint,
        tokens: tokenSpecs
    };
}

function scoreItem(item, q) {
    var actionText = normalizeText(item.action);
    var descText = normalizeText(item.description);
    var appText = normalizeText(item.application);
    var catText = normalizeText(item.category);
    var keyList = item.keys || [];
    var keyTokens = [];
    for (var ki = 0; ki < keyList.length; ki++) {
        keyTokens.push(mapKeyToken(normalizeText(keyList[ki])));
    }
    var keyChord = keyTokens.join(" ");

    var actionTokens = splitTokens(item.action);
    var descTokens = splitTokens(item.description);
    var appTokens = splitTokens(item.application);
    var catTokens = splitTokens(item.category);

    var score = 0;

    // Strong direct phrase / chord matches
    if (keyChord && keyChord === q.keyChord) {
        score += 120;
    } else if (q.hasPlus && keyChord && keyChord.indexOf(q.keyChord) >= 0) {
        score += 80;
    }

    if (q.rawNorm.length >= 3) {
        if (actionText === q.rawNorm) score += 100;
        else if (actionText.indexOf(q.rawNorm) >= 0) score += 55;
        else if (descText.indexOf(q.rawNorm) >= 0) score += 30;
        else if (appText.indexOf(q.rawNorm) >= 0) score += 26;
    }

    var matchedCount = 0;
    var directHits = 0;

    for (var i = 0; i < q.tokens.length; i++) {
        var spec = q.tokens[i];
        var tokScore = 0;
        var isDirect = false;

        // Direct match in keys
        var keyMatch = fieldBestMatch(keyTokens, spec.keyTok, stem(spec.keyTok), false);
        if (keyMatch >= 2.5) {
            tokScore = Math.max(tokScore, q.hasPlus || q.tokens.length <= 2 ? 22 : 12);
            isDirect = true;
        }

        // Direct match in text fields (with light typo tolerance)
        var am = fieldBestMatch(actionTokens, spec.tok, spec.stem, true);
        if (am > 0) {
            tokScore = Math.max(tokScore, 7 * am);
            isDirect = true;
        }

        var dm = fieldBestMatch(descTokens, spec.tok, spec.stem, true);
        if (dm > 0) {
            tokScore = Math.max(tokScore, 4.5 * dm);
            isDirect = true;
        }

        var apm = fieldBestMatch(appTokens, spec.tok, spec.stem, true);
        if (apm > 0) {
            tokScore = Math.max(tokScore, 4.2 * apm);
            isDirect = true;
        }

        var cm = fieldBestMatch(catTokens, spec.tok, spec.stem, true);
        if (cm > 0) {
            tokScore = Math.max(tokScore, 3.0 * cm);
            isDirect = true;
        }

        // Intent / synonym expansion (lower weight than exact word match)
        if (spec.synonyms.length > 0) {
            var synBest = 0;
            for (var s = 0; s < spec.synonyms.length; s++) {
                var syn = spec.synonyms[s];
                var synStem = stem(syn);
                if (syn === spec.tok) continue;
                var sa = fieldBestMatch(actionTokens, syn, synStem, false);
                if (sa >= 2.5) synBest = Math.max(synBest, 13);
                var sd = fieldBestMatch(descTokens, syn, synStem, false);
                if (sd >= 2.5) synBest = Math.max(synBest, 8.5);
                var sc = fieldBestMatch(catTokens, syn, synStem, false);
                if (sc >= 2.5) synBest = Math.max(synBest, 5);
            }
            if (synBest > tokScore) {
                tokScore = synBest;
            }
        }

        if (tokScore > 0) {
            matchedCount++;
            if (isDirect) directHits++;
            score += tokScore;
        }
    }

    if (score === 0) return 0;

    // Reward covering more of the user's intent words
    var coverage = matchedCount / q.tokens.length;
    score += coverage * 24;
    if (matchedCount === q.tokens.length && q.tokens.length >= 2) score += 10;
    if (directHits === q.tokens.length && q.tokens.length >= 2) score += 8;

    // Prefer desktop/global shortcuts when the user did not name a specific app
    if (!q.hasAppHint && item.scope === "global") {
        score += 9;
    }

    // Slight boost for primary launcher entries when looking for apps/programs
    var id = String(item.id || "");
    var raw = q.rawNorm;
    var wantsApps = raw.indexOf("app") >= 0 || raw.indexOf("program") >= 0 || raw.indexOf("software") >= 0 || raw.indexOf("install") >= 0;
    var wantsClose = raw.indexOf("close") >= 0 || raw.indexOf("kill") >= 0 || raw.indexOf("quit") >= 0 || raw.indexOf("exit") >= 0 || raw.indexOf("frozen") >= 0 || raw.indexOf("stuck") >= 0;
    if (!q.hasAppHint && wantsApps && !wantsClose) {
        if (id.indexOf("launcher") >= 0 || id.indexOf("fuzzel.launch") >= 0) score += 28;
        if (id.indexOf("canvas") >= 0 && (raw.indexOf("search") >= 0 || raw.indexOf("all") >= 0 || raw.indexOf("one place") >= 0)) score += 10;
        if (id.indexOf("kill") >= 0 || id.indexOf("close") >= 0 || id.indexOf("quit") >= 0) score -= 18;
    }

    // Boost exact clipboard history when user mentions copied text / clipboard
    if ((raw.indexOf("copied") >= 0 || raw.indexOf("clipboard") >= 0 || raw.indexOf("cliphist") >= 0) && id.indexOf("clipboard") >= 0) {
        score += 24;
    }

    // Boost directional Volume/Brightness actions when user asks louder/quieter/brighter/dimmer
    if ((raw.indexOf("louder") >= 0 || raw.indexOf("raise") >= 0 || raw.indexOf("increase") >= 0 || raw.indexOf("up") >= 0) && id === "audio.volume.up") {
        score += 20;
    }
    if ((raw.indexOf("quieter") >= 0 || raw.indexOf("softer") >= 0 || raw.indexOf("lower") >= 0 || raw.indexOf("decrease") >= 0 || raw.indexOf("down") >= 0) && id === "audio.volume.down") {
        score += 18;
    }
    if ((raw.indexOf("brighter") >= 0 || raw.indexOf("lighter") >= 0) && id === "display.brightness.up") {
        score += 18;
    }
    if ((raw.indexOf("dim") >= 0 || raw.indexOf("dimmer") >= 0 || raw.indexOf("darker") >= 0 || (raw.indexOf("brightness") >= 0 && raw.indexOf("down") >= 0)) && id === "display.brightness.down") {
        score += 18;
    }

    // Slight tie-breaker favoring concise, direct actions (e.g. "Commit Changes" over "Amend Last Commit")
    if (actionTokens.length > 0 && actionTokens.length <= 2 && directHits > 0) {
        score += 2;
    }

    return score;
}

function filterAndRank(items, rawQuery, activeCategory, allCategoryLabel) {
    var list = items || [];
    var pool = [];
    for (var i = 0; i < list.length; i++) {
        var it = list[i];
        if (activeCategory && activeCategory !== allCategoryLabel && it.category !== activeCategory) continue;
        pool.push(it);
    }

    var q = prepareQuery(rawQuery || "");
    if (!q) return pool;

    var scored = [];
    for (var j = 0; j < pool.length; j++) {
        var s = scoreItem(pool[j], q);
        if (s > 0) {
            scored.push({ item: pool[j], score: s, idx: j });
        }
    }

    scored.sort(function (a, b) {
        if (b.score !== a.score) return b.score - a.score;
        return a.idx - b.idx;
    });

    // Trim weak single-concept noise when top matches are clearly strong
    if (scored.length > 0) {
        var best = scored[0].score;
        var floor = best >= 35 ? Math.max(14, best * 0.48) : 0;
        var out = [];
        for (var k = 0; k < scored.length; k++) {
            if (scored[k].score >= floor) out.push(scored[k].item);
        }
        return out;
    }
    return [];
}
