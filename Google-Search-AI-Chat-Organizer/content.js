(() => {
  "use strict";

  const VERSION = "0.6.1";
  const FOLDERS_KEY = "google_ai_folders";
  const CHATS_KEY = "google_ai_chats";
  const UI_KEY = "google_ai_ui";
  const IMPORT_KEY = "google_ai_import_job";
  const DATA_EPOCH_KEY = "google_ai_data_epoch";
  const BACKUP_FORMAT = "google-search-ai-chat-organizer-backup";
  const BACKUP_FORMAT_VERSION = 2;
  const MAX_DEPTH = 4;
  const MAX_INDEX_TEXT = 100000;
  // Match the history scanner's bounded aria-setsize range; never truncate a persisted job at 20k.
  const MAX_IMPORT_ITEMS = 100000;
  const DEFAULT_HISTORY_PRIMING_STEPS = 120;
  const MAX_HISTORY_PRIMING_STEPS = 10000;
  const HOST_Z_INDEX = 2147483000;
  const FOLDER_COLORS = ["#4285F4", "#34A853", "#FBBC04", "#EA4335", "#A142F4", "#00ACC1", "#F4511E", "#8D6E63"];
  const RECENT_LABEL = /^(recent|recent chats|recent searches|недавние|недавнее|récents|recientes|zuletzt|最近|最近の会話|최근|son aramalar)(?: *[0-9]+)?$/i;
  const GOOGLE_DOMAINS = ["google.com", "google.ru", "google.se", "google.co.uk", "google.de", "google.fr", "google.es", "google.ca", "google.com.au", "google.co.in"];
  // Only these URL parameters take part in a chat's identity. Everything else
  // (ved, ei, sei, mstk, aep, source, ...) changes between page loads and used
  // to create duplicates. Extend this list if the diagnostics show a real thread-id parameter.
  const IDENTITY_PARAMS = ["mtid"];
  const NAV_LABELS = new Set(["новый чат", "new chat", "поиск цепочек", "thread search", "search threads", "настройки", "settings"]);
  const NOISE_ROW = /^(show more|show less|see more|more|показать ещё|показать еще|показать больше|ещё|еще|сегодня|вчера|today|yesterday|last week|previous 7 days|previous 30 days)$/i;
  const CLICKABLE = "a[href],[role='link'],[role='button'],[role='option'],[role='menuitem'],[role='listitem'],li,[tabindex],[jsaction],[data-href]";

  const state = { folders: [], chats: {} };
  const uiPrefs = { open: true, diagHidden: false, messageFilter: "all" };
  const openFolders = new Set();
  const primedScrollers = new WeakSet();
  const completedSnapshots = new WeakMap();
  let activePriming = null;
  let primingProgress = null;
  let primingWaitOverride = null;
  let launcher = null;
  let pageToast = null;
  let pageToastTimer = null;
  let pendingCurrentKey = null;
  let pendingCurrentHref = "";
  let pendingCurrentFingerprint = "";
  let lastCaptureDebug = "not-yet-run";
  let host = null;
  let shadow = null;
  let ui = null;
  let region = null;
  let lastScan = null;
  let missCount = 0;
  let currentKey = null;
  let nativeHidden = null;
  let diagnosticHost = null;
  let diagnosticInfo = null;
  let diagnosticSnapshot = null;
  let observer = null;
  let scanTimer = null;
  let captureTimer = null;
  let storageQueue = Promise.resolve();
  let importJob = null;
  let importTimer = null;
  let importStepWaitOverride = null;
  let importGeneration = 0;
  let dataEpoch = "";
  let reconciliationObservationSerial = 0;
  let missingConfirmationTimer = null;
  let externalStorageRefreshTimer = null;
  let storageChangeListener = null;

  function storageGet(keys) {
    return new Promise((resolve, reject) => {
      chrome.storage.local.get(keys, (result) => {
        const error = chrome.runtime.lastError;
        if (error) reject(new Error(error.message));
        else resolve(result || {});
      });
    });
  }

  function storageSet(value) {
    return new Promise((resolve, reject) => {
      chrome.storage.local.set(value, () => {
        const error = chrome.runtime.lastError;
        if (error) reject(new Error(error.message));
        else resolve();
      });
    });
  }

  function makeId() {
    if (window.crypto && typeof window.crypto.randomUUID === "function") return window.crypto.randomUUID();
    return "folder_" + Date.now().toString(36) + "_" + Math.random().toString(36).slice(2, 10);
  }

  function isGoogleHost(hostname) {
    const h = String(hostname || "").toLowerCase();
    return GOOGLE_DOMAINS.some((domain) => h === domain || h.endsWith("." + domain));
  }

  // Stable chat identity: host + path + q/udm + known thread-id params only.
  function toKey(value) {
    try {
      const url = new URL(value, location.href);
      if (url.protocol !== "https:" || !isGoogleHost(url.hostname)) return null;
      if (url.pathname !== "/search" && !/^\/ai(\/|$)/.test(url.pathname)) return null;
      const keep = [];
      ["q", "udm"].concat(IDENTITY_PARAMS).forEach((name) => {
        const v = url.searchParams.get(name);
        if (v) keep.push(name + "=" + encodeURIComponent(v));
      });
      if (!keep.length) return null;
      return "https://" + url.hostname.toLowerCase() + url.pathname + "?" + keep.join("&");
    } catch (_error) {
      return null;
    }
  }

  // Keys: canonical URL, "id:<attribute id>", or "t:<title>"; "|N" marks the N-th
  // row that shares the same base key inside Google's own list.
  function normalizeKey(raw) {
    if (typeof raw !== "string" || !raw) return null;
    const suffix = raw.match(/^(.*)\|(\d+)$/);
    const base = suffix ? suffix[1] : raw;
    const clean = /^(t|id):/.test(base) ? base.slice(0, 300) : toKey(base);
    return clean ? clean + (suffix ? "|" + suffix[2] : "") : null;
  }

  function extractThreadIdFromUrl(value) {
    try {
      const url = new URL(value, location.href);
      // Chromium's Contextual Tasks tests use /search?mtid=123 as a thread URL.
      if (url.protocol !== "https:" || !isGoogleHost(url.hostname) || url.pathname !== "/search") return "";
      const threadId = url.searchParams.get("mtid") || "";
      if (!threadId || threadId.length > 200 || !/^[A-Za-z0-9._:-]+$/.test(threadId)) return "";
      return threadId;
    } catch (_error) { return ""; }
  }

  function toStableThreadKey(value) {
    const threadId = extractThreadIdFromUrl(value);
    return threadId ? "id:" + threadId : null;
  }

  function isStableChatKey(value) {
    if (typeof value !== "string") return false;
    if (/^id:[A-Za-z0-9._:-]{1,200}$/.test(value)) return true;
    return !!toStableThreadKey(value);
  }

  function isChatVisibleForFilter(key) {
    const item = state.chats[key] || {};
    const count = Number.isInteger(item.userMessageCount) ? item.userMessageCount : null;
    switch (uiPrefs.messageFilter) {
      case "single": return count === 1;
      case "multi": return count !== null && count >= 2;
      case "unknown": return count === null;
      default: return true;
    }
  }

  const USER_MESSAGE_SELECTOR = [
    '[data-message-author-role="user"]',
    '[data-message-author="user"]',
    '[data-role="user"]',
    '[data-message-type="user"]',
    '[data-author="user"]',
    'user-query',
    '[data-testid="user-query"]',
    '[data-testid*="user-query" i]',
    '[aria-label^="You said:" i]',
    '[aria-label^="Вы сказали:" i]'
  ].join(",");

  function currentConversationRoot() {
    const roots = Array.from(document.querySelectorAll("main,[role='main']"))
      .filter((node) => !node.closest("#google-search-ai-chat-organizer"));
    if (!roots.length) return document.body;
    const score = (root) => {
      const messages = root.querySelectorAll(USER_MESSAGE_SELECTOR);
      const transcript = /(?:AI Mode Conversation:|Разговор в режиме ИИ:)/i.test(String(root.innerText || root.textContent || ""));
      return messages.length * 10 + (transcript ? 1 : 0);
    };
    return roots.sort((a,b) => score(b)-score(a))[0] || roots[0];
  }

  function isTemporaryThread() {
    if (document.querySelector('[data-temporary-thread="true"],[data-is-temporary-thread="true"]')) return true;
    const activeSelectors = [
      'button[aria-label*="temporary thread" i][aria-pressed="true"]',
      '[role="button"][aria-label*="temporary thread" i][aria-pressed="true"]',
      'button[aria-label*="временн" i][aria-pressed="true"]',
      '[role="button"][aria-label*="временн" i][aria-pressed="true"]'
    ];
    return !!document.querySelector(activeSelectors.join(","));
  }

  function countUserTurns(root) {
    if (!root) return { count:null, source:"unknown" };
    const candidates = Array.from(root.querySelectorAll(USER_MESSAGE_SELECTOR)).filter((node) =>
      cleanText(node.innerText || node.textContent).length > 0
    );
    const outermost = candidates.filter((node) =>
      !candidates.some((other) => other !== node && other.contains(node))
    );
    if (outermost.length) {
      const source = outermost.some((node) => node.matches("user-query")) ? "google-user-query" :
        outermost.some((node) => node.matches('[data-message-type="user"],[data-author="user"]')) ? "google-message-type" : "dom-role";
      return { count:outermost.length, source };
    }
    const text = String(root.innerText || root.textContent || "").replace(/\u00a0/g," ");
    const hasConversationHeader = /(?:AI Mode Conversation:|Разговор в режиме ИИ:)/i.test(text);
    if (hasConversationHeader) {
      const markers = text.match(/(?:^|\n)\s*(?:You said|Вы сказали)\s*:/gi) || [];
      if (markers.length) return { count:markers.length, source:"conversation-markers" };
    }
    return { count:null, source:"unknown" };
  }

  function currentMessageStats() {
    if (isTemporaryThread()) return { count:null, source:"temporary-thread" };
    return countUserTurns(currentConversationRoot());
  }

  function cleanText(value) { return String(value || "").replace(/\s+/g, " ").trim(); }
  function normTitle(value) { return cleanText(value).toLocaleLowerCase(); }
  function isJunkTitle(title) { return /^(skip to |перейти к )/i.test(cleanText(title)); }

  function getQueryFromUrl(value) {
    try { return new URL(value).searchParams.get("q") || ""; }
    catch (_error) { return ""; }
  }

  function isLikelyAiUrl(value) {
    try {
      const url = new URL(value, location.href);
      return url.searchParams.get("udm") === "50" || url.searchParams.has("aep") || url.searchParams.has("vsrid");
    } catch (_error) { return false; }
  }

  function isCurrentAiPage() {
    if (!isGoogleHost(location.hostname)) return false;
    if (isLikelyAiUrl(location.href)) return true;
    const title = (document.title || "").toLowerCase();
    if (title.includes("ai mode") || title.includes("режим ии") || title.includes("режим искусственного интеллекта")) return true;
    const activeMode = document.querySelector('[aria-current="page"],[aria-selected="true"]');
    const activeLabel = activeMode ? (activeMode.getAttribute("aria-label") || activeMode.innerText || activeMode.textContent || "").toLowerCase() : "";
    return activeLabel.includes("ai mode") || activeLabel.includes("режим ии");
  }

  function normalizeFolderList(list, depth, rawKeyToMigratedKey) {
    if (!Array.isArray(list) || depth > MAX_DEPTH) return [];
    return list.map((raw) => {
      const item = raw && typeof raw === "object" ? raw : {};
      const chatUrls = Array.isArray(item.chat_urls)
        ? Array.from(new Set(item.chat_urls.map((rawUrl) => {
            if (rawKeyToMigratedKey && rawKeyToMigratedKey.has(rawUrl)) return rawKeyToMigratedKey.get(rawUrl);
            return normalizeKey(rawUrl);
          }).filter(Boolean)))
        : [];
      return {
        id: typeof item.id === "string" ? item.id : makeId(),
        name: typeof item.name === "string" && item.name.trim() ? item.name.trim() : "Новая папка",
        color: /^#[0-9a-f]{6}$/i.test(item.color || "") ? item.color : FOLDER_COLORS[0],
        children: normalizeFolderList(item.children, depth + 1, rawKeyToMigratedKey),
        chat_urls: chatUrls
      };
    });
  }

  function collectAssignedUrls(folders, output) {
    const result = output || [];
    (folders || []).forEach((folder) => {
      (folder.chat_urls || []).forEach((url) => result.push(url));
      collectAssignedUrls(folder.children || [], result);
    });
    return result;
  }

  function titleForUrl(key) {
    if (typeof key === "string" && key.startsWith("t:")) return key.slice(2).slice(0, 140);
    const base = String(key || "").replace(/\|\d+$/, "");
    return (getQueryFromUrl(base) || "Чат Google AI").slice(0, 140);
  }

  function cleanChatItem(item, key, rawKey) {
    const src = item && typeof item === "object" ? item : {};
    const legacyPending=!!src.missing&&!src.googleMissingAt&&Number(src.missingSince)>0;
    return {
      title: typeof src.title === "string" && src.title.trim() ? src.title : titleForUrl(key),
      text: typeof src.text === "string" ? src.text.slice(0, MAX_INDEX_TEXT) : "",
      textTruncated: !!src.textTruncated || (typeof src.text === "string" && src.text.length >= MAX_INDEX_TEXT),
      updatedAt: Number(src.updatedAt) || 0,
      url: typeof src.url === "string" && src.url ? src.url : (/^https:/.test(rawKey) ? rawKey : ""),
      threadId: typeof src.threadId === "string" ? src.threadId : "",
      order: Number.isFinite(src.order) ? src.order : null,
      missing: !!src.googleMissingAt || (!!src.missing && !legacyPending),
      missingPending: !!src.missingPending || legacyPending,
      missingScanCount: Number.isInteger(src.missingScanCount) && src.missingScanCount >= 0 ? src.missingScanCount : (legacyPending?1:0),
      missingSince: Number(src.missingSince) || 0,
      missingLastObservationId: typeof src.missingLastObservationId==="string"?src.missingLastObservationId:(legacyPending?"legacy":""),
      googleMissingAt: Number(src.googleMissingAt) || 0,
      userMessageCount: Number.isInteger(src.userMessageCount) && src.userMessageCount >= 0 ? src.userMessageCount : null,
      countSource: typeof src.countSource === "string" ? src.countSource : "unknown",
      classification: src.classification === "single-turn" || src.classification === "multi-turn" ? src.classification : "unknown"
    };
  }

  function chatItemTieBreakSignature(item) {
    // updatedAt is a millisecond timestamp. Two tabs can legitimately write
    // different snapshots in the same millisecond, so resolve timestamp ties
    // from normalized record content instead of each tab preferring itself.
    return JSON.stringify([
      // On an equal timestamp, prefer a record that is still visible and has
      // no pending deletion. A stale/contending tab must not hide a confirmed
      // local chat merely because the remaining fields sort differently.
      !item.missing,
      !item.missingPending,
      typeof item.title === "string" ? item.title : "",
      typeof item.text === "string" ? item.text : "",
      !!item.textTruncated,
      typeof item.url === "string" ? item.url : "",
      typeof item.threadId === "string" ? item.threadId : "",
      Number.isFinite(item.order) ? item.order : null,
      !!item.missing,
      !!item.missingPending,
      Number(item.missingScanCount) || 0,
      Number(item.missingSince) || 0,
      typeof item.missingLastObservationId === "string" ? item.missingLastObservationId : "",
      Number(item.googleMissingAt) || 0,
      Number.isInteger(item.userMessageCount) ? item.userMessageCount : null,
      typeof item.countSource === "string" ? item.countSource : "unknown",
      typeof item.classification === "string" ? item.classification : "unknown"
    ]);
  }

  function mergeChatItems(a, b) {
    const aUpdatedAt = Number(a.updatedAt) || 0;
    const bUpdatedAt = Number(b.updatedAt) || 0;
    const sameTimestampWinner = aUpdatedAt === bUpdatedAt &&
      chatItemTieBreakSignature(b) > chatItemTieBreakSignature(a);
    const first = bUpdatedAt > aUpdatedAt || sameTimestampWinner ? b : a;
    const other = first === a ? b : a;
    const useFirstText=typeof first.text==="string"&&first.text.length>0;
    return Object.assign({}, other, first, {
      text: useFirstText ? first.text : (other.text||""),
      textTruncated: useFirstText ? !!first.textTruncated : !!other.textTruncated,
      url: first.url || other.url,
      threadId: first.threadId || other.threadId,
      order: first.order !== null ? first.order : other.order
    });
  }

  function mergeChatMaps(local, remote) {
    const merged=Object.assign({},local&&typeof local==="object"?local:{});
    Object.keys(remote&&typeof remote==="object"?remote:{}).forEach(rawKey=>{
      const key=normalizeKey(rawKey);
      if (!key || !isStableChatKey(key)) return;
      const incoming=cleanChatItem(remote[rawKey],key,rawKey);
      merged[key]=merged[key]?mergeChatItems(merged[key],incoming):incoming;
    });
    return merged;
  }

  function scheduleMissingConfirmationScan() {
    const pending=Object.values(state.chats).filter(item=>item&&item.missingPending&&!item.missing);
    if (!pending.length) {
      if (missingConfirmationTimer) window.clearTimeout(missingConfirmationTimer);
      missingConfirmationTimer=null;
      return;
    }
    if (missingConfirmationTimer) return;
    const earliest=Math.min(...pending.map(item=>Number(item.missingSince)||Date.now()));
    const delay=Math.max(180,2200-(Date.now()-earliest)+80);
    missingConfirmationTimer=window.setTimeout(()=>{
      missingConfirmationTimer=null;
      if (Object.values(state.chats).some(item=>item&&item.missingPending&&!item.missing)) scheduleScan();
    },delay);
  }

  function handleExternalStorageChanges(changes, areaName) {
    if (areaName && areaName!=="local") return;
    if (!changes || typeof changes!=="object") return;

    const epochChange=changes[DATA_EPOCH_KEY];
    if (epochChange && epochChange.newValue!==dataEpoch) {
      dataEpoch=typeof epochChange.newValue==="string"?epochChange.newValue:"";
      if (externalStorageRefreshTimer) window.clearTimeout(externalStorageRefreshTimer);
      externalStorageRefreshTimer=window.setTimeout(async()=>{
        externalStorageRefreshTimer=null;
        try {
          await loadState();
          importGeneration+=1;
          if (importTimer) {window.clearTimeout(importTimer);importTimer=null;}
          openFolders.clear();
          currentKey=resolveCurrentKey();
          render();
          if (lastScan) {positionHost();updateDetectionDiagnostic(lastScan);}
        } catch (error) {
          console.warn("[GSACO] Could not refresh data after a restore in another tab:",error);
        }
      },0);
      return;
    }

    let changed=false,needsWrite=false;
    if (changes[CHATS_KEY]) {
      const remote=changes[CHATS_KEY].newValue&&typeof changes[CHATS_KEY].newValue==="object"
        ?changes[CHATS_KEY].newValue:{};
      const merged=mergeChatMaps(state.chats,remote);
      const mergedJson=JSON.stringify(merged);
      if (mergedJson!==JSON.stringify(state.chats)) {state.chats=merged;changed=true;}
      if (mergedJson!==JSON.stringify(remote)) needsWrite=true;
    }
    if (changes[FOLDERS_KEY]) {
      const incoming=normalizeFolderList(changes[FOLDERS_KEY].newValue,1,null);
      if (JSON.stringify(incoming)!==JSON.stringify(state.folders)) {
        state.folders=incoming;
        changed=true;
      }
    }
    if (changes[UI_KEY] && changes[UI_KEY].newValue && typeof changes[UI_KEY].newValue==="object") {
      const prefs=changes[UI_KEY].newValue;
      const filter=["all","single","multi","unknown"].includes(prefs.messageFilter)?prefs.messageFilter:"all";
      const nextOpen=prefs.open!==false,nextDiag=!!prefs.diagHidden;
      if (uiPrefs.messageFilter!==filter||uiPrefs.open!==nextOpen||uiPrefs.diagHidden!==nextDiag) {
        uiPrefs.messageFilter=filter;uiPrefs.open=nextOpen;uiPrefs.diagHidden=nextDiag;changed=true;
      }
    }
    if (changes[IMPORT_KEY]) {
      const incoming=normalizeImportJob(changes[IMPORT_KEY].newValue);
      // storage.onChanged also fires in the writing tab. Normalize both values
      // before comparison so object insertion order cannot make our own write
      // look like a remote job mutation and cancel the freshly scheduled step.
      const current=normalizeImportJob(importJob);
      if (JSON.stringify(incoming)!==JSON.stringify(current)) {
        importGeneration+=1;
        if (importTimer) {window.clearTimeout(importTimer);importTimer=null;}
        importJob=incoming;
        changed=true;
      }
    }
    if (changed) {
      render();
      renderImportControls();
      if (needsWrite) window.setTimeout(()=>persist(),0);
    }
  }

  function setupStorageSync() {
    const event=chrome.storage&&chrome.storage.onChanged;
    if (!event || typeof event.addListener!=="function") return;
    if (storageChangeListener && typeof event.removeListener==="function") event.removeListener(storageChangeListener);
    storageChangeListener=handleExternalStorageChanges;
    event.addListener(storageChangeListener);
  }


  async function loadState() {
    const stored = await storageGet([FOLDERS_KEY, CHATS_KEY, UI_KEY, IMPORT_KEY, DATA_EPOCH_KEY]);
    dataEpoch = typeof stored[DATA_EPOCH_KEY]==="string" ? stored[DATA_EPOCH_KEY] : "";
    importJob = normalizeImportJob(stored[IMPORT_KEY]);
    if (stored[UI_KEY] && typeof stored[UI_KEY] === "object") {
      uiPrefs.open = stored[UI_KEY].open !== false;
      // Re-open diagnostics once after a major extension update; thereafter the user choice persists.
      uiPrefs.diagHidden = stored[UI_KEY].diagVersion === VERSION ? !!stored[UI_KEY].diagHidden : false;
      uiPrefs.messageFilter = ["all", "single", "multi", "unknown"].includes(stored[UI_KEY].messageFilter)
        ? stored[UI_KEY].messageFilter : "all";
    }

    const chats = stored[CHATS_KEY] && typeof stored[CHATS_KEY] === "object" ? stored[CHATS_KEY] : {};
    const rawKeyToMigratedKey = new Map();
    state.chats = {};

    Object.keys(chats).forEach((rawKey) => {
      const normalized = normalizeKey(rawKey);
      if (!normalized) { rawKeyToMigratedKey.set(rawKey, null); return; }
      const item = cleanChatItem(chats[rawKey], normalized, rawKey);
      if (isJunkTitle(item.title)) { rawKeyToMigratedKey.set(rawKey, null); return; }

      let key = normalized;
      if (state.chats[key]) {
        const base = normalized.replace(/\|\d+$/, "");
        let suffix = 2;
        while (state.chats[base + "|" + suffix]) suffix += 1;
        key = base + "|" + suffix;
      }
      rawKeyToMigratedKey.set(rawKey, key);
      state.chats[key] = item;
    });

    state.folders = normalizeFolderList(stored[FOLDERS_KEY], 1, rawKeyToMigratedKey);
    collectAssignedUrls(state.folders).forEach((key) => {
      if (!state.chats[key] && !isJunkTitle(titleForUrl(key))) {
        state.chats[key] = cleanChatItem({}, key, key);
      }
    });
  }

  function findFolder(folders, id) {
    for (const folder of folders) {
      if (folder.id === id) return folder;
      const nested = findFolder(folder.children || [], id);
      if (nested) return nested;
    }
    return null;
  }

  function createElement(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined && text !== null) node.textContent = text;
    return node;
  }

  function createButton(text, title, callback, className) {
    const button = createElement("button", className || "mini-button", text);
    button.type = "button";
    button.title = title;
    button.setAttribute("aria-label", title);
    button.addEventListener("click", (event) => {
      event.preventDefault();
      event.stopPropagation();
      callback(event);
    });
    return button;
  }

  function showOrganizerToast(message) {
    if (!ui || !ui.toast) { showPageToast(message); return; }
    ui.toast.textContent=message;
    ui.toast.classList.add("visible");
    if (ui.toastTimer) window.clearTimeout(ui.toastTimer);
    ui.toastTimer=window.setTimeout(()=>ui.toast.classList.remove("visible"),5200);
  }

  function setStatus(message) {
    if (ui && ui.status) ui.status.textContent = message;
  }

  function markImportStorageFailure(error) {
    console.warn("[GSACO] Could not save local/import data:",error);
    setStatus("Не удалось сохранить данные или прогресс импорта. Импорт приостановлен.");
    if (importJob) {
      importJob.status="paused";
      importJob.pauseReason="storage-error";
      importGeneration+=1;
    }
    if (importTimer) {window.clearTimeout(importTimer);importTimer=null;}
    renderImportControls();
  }

  function persist() {
    const value = {};
    value[CHATS_KEY] = state.chats;
    value[IMPORT_KEY] = importJob;
    const write=storageQueue.then(()=>storageSet(value));
    storageQueue=write.then(()=>true).catch(error=>{
      markImportStorageFailure(error);
      return false;
    });
    return storageQueue;
  }

  function withFolderTreeLock(task) {
    const locks = window.navigator && window.navigator.locks;
    if (!locks || typeof locks.request !== "function") {
      return Promise.reject(new Error("Web Locks API is required for safe cross-tab folder updates."));
    }
    return locks.request("google-search-ai-chat-organizer:folder-tree", { mode: "exclusive" }, task);
  }

  async function mutateFolderTree(mutator) {
    return withFolderTreeLock(async () => {
      await storageQueue;
      const stored = await storageGet([FOLDERS_KEY]);
      const folders = normalizeFolderList(stored[FOLDERS_KEY], 1, null);
      const changed = mutator(folders);
      if (changed === false) return false;
      await storageSet({ [FOLDERS_KEY]: folders });
      state.folders = folders;
      render();
      return true;
    });
  }

  function reportFolderMutationFailure(error) {
    console.warn("[GSACO] Could not safely update folder tree:", error);
    showPageToast("Папки не изменены: не удалось безопасно синхронизировать их между вкладками. Повторите действие.");
  }

  function getFolderDepth(folders, id, depth) {
    const currentDepth = depth || 1;
    for (const folder of folders) {
      if (folder.id === id) return currentDepth;
      const nested = getFolderDepth(folder.children || [], id, currentDepth + 1);
      if (nested) return nested;
    }
    return 0;
  }

  function addFolder(parentId) {
    const parent = parentId ? findFolder(state.folders, parentId) : null;
    if (parentId && (!parent || !Array.isArray(parent.children) || getFolderDepth(state.folders, parentId, 1) >= MAX_DEPTH)) return;
    const folder = {
      id: makeId(),
      name: parentId ? "Новая подпапка" : "Новая папка",
      color: FOLDER_COLORS[0],
      children: [],
      chat_urls: []
    };
    const name = window.prompt("Название папки:", folder.name);
    if (name && name.trim()) folder.name = name.trim();
    mutateFolderTree((folders) => {
      const currentParent = parentId ? findFolder(folders, parentId) : null;
      if (parentId && (!currentParent || getFolderDepth(folders, parentId, 1) >= MAX_DEPTH)) return false;
      (currentParent ? currentParent.children : folders).push(folder);
      return true;
    }).then((changed) => {
      if (!changed) return;
      openFolders.add(folder.id);
      if (parentId) openFolders.add(parentId);
      render();
    }).catch(reportFolderMutationFailure);
  }

  function removeFolderFromList(list, id, parentList) {
    for (let index = 0; index < list.length; index += 1) {
      const folder = list[index];
      if (folder.id === id) {
        const parent = parentList || list;
        const promoted = (folder.children || []).slice();
        parent.splice(index, 1, ...promoted);
        // Chat records stay in state.chats and become visible under Без папки.
        return true;
      }
      if (removeFolderFromList(folder.children || [], id, folder.children)) return true;
    }
    return false;
  }

  function removeChatFromFolders(folders, url) {
    (folders || []).forEach((folder) => {
      folder.chat_urls = (folder.chat_urls || []).filter((item) => item !== url);
      removeChatFromFolders(folder.children || [], url);
    });
  }

  function assignChat(url, folder) {
    const cleanUrl = normalizeKey(url);
    if (!cleanUrl || !folder || !isStableChatKey(cleanUrl)) return;
    if (!state.chats[cleanUrl]) state.chats[cleanUrl] = { title: titleForUrl(cleanUrl), text: "", updatedAt: Date.now() };
    return mutateFolderTree((folders) => {
      const target = findFolder(folders, folder.id);
      if (!target) return false;
      removeChatFromFolders(folders, cleanUrl);
      target.chat_urls = target.chat_urls || [];
      target.chat_urls.push(cleanUrl);
      return true;
    }).then((changed) => { if (changed) persist(); return changed; }).catch((error) => {
      reportFolderMutationFailure(error);
      return false;
    });
  }

  function getAllChatUrls() {
    const urls = new Set(
      Object.keys(state.chats).filter((key) => isStableChatKey(key) && !state.chats[key].missing && !isJunkTitle(state.chats[key].title))
    );
    collectAssignedUrls(state.folders).forEach((url) => {
      if (isStableChatKey(url) && state.chats[url] && !state.chats[url].missing) urls.add(url);
    });
    return Array.from(urls);
  }

  function showPageToast(message, duration = 5200) {
    if (!pageToast || !pageToast.isConnected) {
      pageToast = document.createElement("div");
      pageToast.id = "gsaco-toast";
      pageToast.style.cssText = "position:fixed;left:228px;bottom:20px;z-index:2147483647;max-width:min(420px,calc(100vw - 250px));padding:11px 14px;border:1px solid #5f6368;border-radius:10px;background:#202124;color:#f1f3f4;box-shadow:0 6px 24px #0008;font:13px/1.45 Arial,sans-serif;pointer-events:none;opacity:0;transform:translateY(8px);transition:opacity .15s ease,transform .15s ease;";
      document.documentElement.appendChild(pageToast);
    }
    pageToast.textContent = message;
    pageToast.style.opacity = "1";
    pageToast.style.transform = "translateY(0)";
    if (pageToastTimer) window.clearTimeout(pageToastTimer);
    pageToastTimer = window.setTimeout(() => {
      if (!pageToast) return;
      pageToast.style.opacity = "0";
      pageToast.style.transform = "translateY(8px)";
    },duration);
  }

  function toggleDiagnostics() {
    uiPrefs.diagHidden = !uiPrefs.diagHidden;
    saveUiPrefs();
    if (uiPrefs.diagHidden) removeDetectionDiagnostic();
    else updateDetectionDiagnostic(lastScan);
  }

  function isPlainRecord(value) {
    return !!value && typeof value === "object" && !Array.isArray(value);
  }

  function normalizeImportJob(value) {
    if (!value || typeof value!=="object" || Array.isArray(value) || value.schemaVersion!==1) return null;
    const queue=Array.isArray(value.queue)?value.queue.filter(key=>typeof key==="string"&&isStableChatKey(key)).slice(0,MAX_IMPORT_ITEMS):[];
    const processed=Array.isArray(value.processed)?value.processed.filter(item=>
      item&&typeof item==="object"&&typeof item.key==="string"&&isStableChatKey(item.key)
    ).slice(0,MAX_IMPORT_ITEMS):[];
    const failed=Array.isArray(value.failed)?value.failed.filter(item=>
      item&&typeof item==="object"&&typeof item.key==="string"&&isStableChatKey(item.key)
    ).slice(0,MAX_IMPORT_ITEMS):[];
    const positions={};
    if (value.positions&&typeof value.positions==="object") {
      Object.keys(value.positions).slice(0,MAX_IMPORT_ITEMS).forEach(key=>{
        const position=Number(value.positions[key]);
        if (isStableChatKey(key)&&Number.isInteger(position)&&position>0) positions[key]=position;
      });
    }
    const cursor=Math.max(0,Math.min(queue.length,Number.isInteger(value.cursor)?value.cursor:0));
    const status=["running","paused","completed"].includes(value.status)?value.status:"paused";
    return {
      schemaVersion:1,status,queue,cursor,processed,failed,positions,
      total:Number.isInteger(value.total)?Math.max(0,value.total):queue.length,
      skipped:Number.isInteger(value.skipped)?Math.max(0,value.skipped):0,
      currentKey:typeof value.currentKey==="string"&&isStableChatKey(value.currentKey)?value.currentKey:"",
      locateAttempts:Number.isInteger(value.locateAttempts)?Math.max(0,Math.min(10,value.locateAttempts)):0,
      historyScrollTop:Number.isFinite(Number(value.historyScrollTop))?Math.max(0,Number(value.historyScrollTop)):0,
      phase:["idle","locating","opening","stabilizing"].includes(value.phase)?value.phase:"idle",
      attempts:Number.isInteger(value.attempts)?Math.max(0,Math.min(5,value.attempts)):0,
      captureRetries:Number.isInteger(value.captureRetries)?Math.max(0,Math.min(6,value.captureRetries)):0,
      baselineUrl:typeof value.baselineUrl==="string"?value.baselineUrl:"",
      baselineFingerprint:typeof value.baselineFingerprint==="string"?value.baselineFingerprint:"",
      lastFingerprint:typeof value.lastFingerprint==="string"?value.lastFingerprint:"",
      stablePasses:Number.isInteger(value.stablePasses)?Math.max(0,Math.min(5,value.stablePasses)):0,
      busyPasses:Number.isInteger(value.busyPasses)?Math.max(0,Math.min(25,value.busyPasses)):0,
      lastError:typeof value.lastError==="string"?value.lastError.slice(0,500):"",
      pauseReason:typeof value.pauseReason==="string"?value.pauseReason:"",
      createdAt:Number(value.createdAt)||Date.now(),
      updatedAt:Number(value.updatedAt)||Date.now(),
      finishedAt:Number(value.finishedAt)||0,
      retryRun:Number.isInteger(value.retryRun)?Math.max(0,value.retryRun):0
    };
  }

  function persistImportJob() {
    let snapshot=null;
    try { snapshot=importJob?JSON.parse(JSON.stringify(importJob)):null; }
    catch (error) {
      markImportStorageFailure(error);
      return Promise.resolve(false);
    }
    const write=storageQueue.then(()=>storageSet({[IMPORT_KEY]:snapshot}));
    storageQueue=write.then(()=>true).catch(error=>{
      markImportStorageFailure(error);
      return false;
    });
    renderImportControls();
    return storageQueue;
  }

  function updateImportJob(patch) {
    if (!importJob) return Promise.resolve();
    Object.assign(importJob,patch,{updatedAt:Date.now()});
    return persistImportJob();
  }

  function getPageFingerprint() {
    const root=currentConversationRoot();
    const text=String(root&&((root.innerText!==undefined)?root.innerText:root.textContent)||"").replace(/\s+/g," ").trim();
    let hash=2166136261;
    for (let i=0;i<text.length;i++) { hash^=text.charCodeAt(i); hash=Math.imul(hash,16777619); }
    return text.length+":"+((hash>>>0).toString(36));
  }

  function hasUnsentDraft() {
    const root=currentConversationRoot();
    if (!root || !root.querySelectorAll) return false;
    return Array.from(root.querySelectorAll("textarea,input:not([type='hidden']):not([type='button']),[contenteditable='true'],[role='textbox']"))
      .some(node=>{
        if (node.disabled || node.readOnly || node.getAttribute("aria-disabled")==="true") return false;
        const style=window.getComputedStyle?window.getComputedStyle(node):null;
        if (style && (style.display==="none" || style.visibility==="hidden")) return false;
        const rect=node.getBoundingClientRect?node.getBoundingClientRect():null;
        if (rect && (rect.width<=0 || rect.height<=0)) return false;
        const value=typeof node.value==="string"?node.value:(node.innerText||node.textContent||"");
        return String(value||"").trim().length>0;
      });
  }

  function hasConversationEvidence() {
    const root=currentConversationRoot();
    const raw=String(root&&((root.innerText!==undefined)?root.innerText:root.textContent)||"").trim();
    const stats=countUserTurns(root);
    return raw.length>=40 || Number.isInteger(stats.count);
  }

  function isImportTargetLoaded(key) {
    if (!key || !isStableChatKey(key)) return false;
    const id=key.replace(/\|\d+$/,"").startsWith("id:")?key.replace(/\|\d+$/,"").slice(3):"";
    if (!id) return false;
    const fingerprint=getPageFingerprint();
    const hasNewContent=!importJob || !importJob.baselineFingerprint ||
      fingerprint!==importJob.baselineFingerprint;
    if (extractThreadIdFromUrl(location.href)===id) return hasConversationEvidence() && hasNewContent;
    const details=currentThreadDetails();
    if (details.id===id) return hasConversationEvidence() && hasNewContent;
    return !!(importJob && importJob.currentKey===key && pendingCurrentKey===key && fingerprint &&
      hasNewContent && hasConversationEvidence());
  }

  function getImportProgress() {
    if (!importJob) return {status:"idle",done:0,total:0,failed:0,skipped:0};
    const done=Math.min(importJob.total,importJob.skipped+importJob.cursor);
    return {
      status:importJob.status,done,total:importJob.total,
      failed:importJob.failed.length,skipped:importJob.skipped,
      currentKey:importJob.currentKey,pauseReason:importJob.pauseReason,
      processed:importJob.processed.length
    };
  }

  function renderImportControls() {
    if (!ui || !ui.importButton) return;
    const progress=getImportProgress();
    const running=progress.status==="running";
    const paused=progress.status==="paused";
    ui.importButton.disabled=running;
    ui.importButton.textContent=running?"Импорт выполняется":paused?"Продолжить":"Импорт истории";
    ui.importButton.title=running?"Импорт идёт последовательно по одному диалогу":paused?"Продолжить с сохранённой позиции":"Считать доступные Google AI Mode-диалоги";
    ui.pauseButton.hidden=!running;
    ui.retryButton.hidden=!progress.failed || running;
    if (!importJob) {
      ui.importStatus.textContent="Импорт ещё не запускался.";
      return;
    }
    const label=running?"Импорт выполняется":paused?"Импорт приостановлен":progress.failed?"Импорт завершён с ошибками":"Импорт завершён";
    const detail=progress.done+"/"+progress.total+" · ошибок: "+progress.failed+
      (progress.skipped?" · уже обработано: "+progress.skipped:"")+
      (progress.currentKey&&running?" · текущий: "+(state.chats[progress.currentKey]?.title||progress.currentKey):"");
    const reason=progress.pauseReason==="unsent-draft"?" · обнаружен незавершённый ввод — ничего не переключено":
      progress.pauseReason==="history-incomplete"?" · список Google ещё не загружен полностью":
      progress.pauseReason==="storage-error"?" · ошибка сохранения прогресса":
      progress.pauseReason==="manual"?" · остановлено пользователем":
      progress.pauseReason==="restored-backup"?" · восстановлено из резервной копии":"";
    ui.importStatus.textContent=label+" · "+detail+reason;
  }

  function isImportRunActive(generation) {
    return generation===importGeneration && !!importJob && importJob.status==="running";
  }

  function scheduleHistoryImportStep(delay=0,generation=importGeneration) {
    if (generation!==importGeneration) return;
    if (importTimer) {window.clearTimeout(importTimer);importTimer=null;}
    if (!isImportRunActive(generation)) return;
    importTimer=window.setTimeout(()=>{
      if (generation!==importGeneration) return;
      importTimer=null;
      stepHistoryImport(generation).catch(error=>{
        if (!isImportRunActive(generation)) return;
        console.error("[GSACO] Import step failed:",error);
        pauseHistoryImport("runtime-error");
        showPageToast("Импорт приостановлен из-за внутренней ошибки. Прогресс сохранён; можно продолжить.");
      });
    },importStepWaitOverride===null?Math.max(0,delay):importStepWaitOverride);
  }

  function scrollToImportRow(key) {
    if (!lastScan || !lastScan.scroller || !lastScan.scroller.isConnected || !importJob) return false;
    const scroller=lastScan.scroller;
    const targetPosition=Number(importJob.positions&&importJob.positions[key]);
    if (!Number.isInteger(targetPosition)||targetPosition<=0) return false;
    const scrollerRect=scroller.getBoundingClientRect();
    const metrics=(lastScan.rows||[]).filter(row=>row.el&&row.el.isConnected&&Number.isInteger(row.position)&&row.position>0)
      .map(row=>{
        const rect=row.el.getBoundingClientRect();
        return {position:row.position,top:(Number(scroller.scrollTop)||0)+rect.top-scrollerRect.top,height:rect.height||row.rowHeight||0};
      }).filter(item=>item.height>0);
    if (!metrics.length) return false;
    metrics.sort((a,b)=>a.position-b.position);
    const slopes=[];
    for (let i=1;i<metrics.length;i++) {
      const dp=metrics[i].position-metrics[i-1].position;
      const dy=metrics[i].top-metrics[i-1].top;
      if (dp>0&&dy>0) slopes.push(dy/dp);
    }
    const fallback=metrics.map(item=>item.height).filter(value=>value>=20&&value<=90);
    const sorted=slopes.filter(value=>value>=20&&value<=90).sort((a,b)=>a-b);
    const rowStep=sorted.length?sorted[Math.floor(sorted.length/2)]:
      (fallback.length?fallback.sort((a,b)=>a-b)[Math.floor(fallback.length/2)]:40);
    const anchor=metrics[Math.floor(metrics.length/2)];
    const clientHeight=Math.max(1,Number(scroller.clientHeight)||640);
    const maxTop=Math.max(0,(Number(scroller.scrollHeight)||0)-clientHeight);
    const targetTop=Math.max(0,Math.min(maxTop,
      anchor.top+(targetPosition-anchor.position)*rowStep-clientHeight*0.35
    ));
    const currentTop=Number(scroller.scrollTop)||0;
    if (Math.abs(targetTop-currentTop)<4) return false;
    scroller.style.scrollBehavior="auto";
    scroller.scrollTop=targetTop;
    importJob.locateAttempts=(importJob.locateAttempts||0)+1;
    importJob.phase="locating";
    return true;
  }

  function restoreImportScrollPosition() {
    if (!importJob || !lastScan || !lastScan.scroller || !lastScan.scroller.isConnected) return;
    const scroller=lastScan.scroller;
    const maxTop=Math.max(0,(Number(scroller.scrollHeight)||0)-(Number(scroller.clientHeight)||1));
    scroller.style.scrollBehavior="auto";
    scroller.scrollTop=Math.min(importJob.historyScrollTop||0,maxTop);
    scheduleScan();
  }

  async function startHistoryImport() {
    if (importJob && importJob.status==="paused") return resumeHistoryImport();
    if (importJob && importJob.status==="running") return {started:false,reason:"already-running"};
    if (!lastScan || !lastScan.complete || lastScan.unclassifiedCount>0 || !lastScan.rows.length) {
      showPageToast("Импорт пока недоступен: дождитесь полной загрузки истории Google без неизвестных строк.");
      return {started:false,reason:"history-incomplete"};
    }
    if (hasUnsentDraft()) {
      showPageToast("Сначала отправьте или сохраните черновик. Импорт не будет переключать чат с незавершённым вводом.");
      return {started:false,reason:"unsent-draft"};
    }
    const rows=lastScan.rows.filter(row=>row.key&&isStableChatKey(row.key));
    const queue=[]; let skipped=0;
    rows.forEach(row=>{
      const item=state.chats[row.key]||{};
      const hasText=typeof item.text==="string"&&item.text.length>=40&&!item.textTruncated;
      const hasCount=Number.isInteger(item.userMessageCount);
      if (hasText&&hasCount) skipped++;
      else queue.push(row.key);
    });
    const positions={};
    rows.forEach((row,index)=>{positions[row.key]=row.position||index+1;});
    importGeneration+=1;
    const generation=importGeneration;
    importJob={
      schemaVersion:1,status:queue.length?"running":"completed",queue,cursor:0,processed:[],failed:[],
      total:rows.length,skipped,currentKey:"",positions,locateAttempts:0,busyPasses:0,
      historyScrollTop:Number(lastScan.scroller&&lastScan.scroller.scrollTop)||0,
      phase:"idle",attempts:0,captureRetries:0,
      baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,lastError:"",
      pauseReason:"",createdAt:Date.now(),updatedAt:Date.now(),finishedAt:queue.length?0:Date.now(),retryRun:0
    };
    const saved=await persistImportJob();
    if (!saved) return {started:false,reason:"storage-error"};
    if (queue.length) scheduleHistoryImportStep(350,generation);
    else showPageToast("Все "+rows.length+" доступных диалогов уже имеют текстовый индекс и счётчик.");
    return {started:queue.length>0,total:rows.length,queued:queue.length,skipped};
  }

  async function pauseHistoryImport(reason="manual") {
    if (!importJob || importJob.status!=="running") return {paused:false};
    importGeneration+=1;
    if (importTimer) {window.clearTimeout(importTimer);importTimer=null;}
    const saved=await updateImportJob({status:"paused",pauseReason:reason||"manual"});
    restoreImportScrollPosition();
    renderImportControls();
    showPageToast(reason==="unsent-draft"?"Импорт приостановлен: обнаружен незавершённый ввод.":
      reason==="storage-error"?"Импорт приостановлен: не удалось сохранить прогресс.":
      "Импорт приостановлен. Прогресс сохранён.");
    return {paused:true,saved};
  }

  async function resumeHistoryImport() {
    if (!importJob || importJob.status!=="paused") return {resumed:false};
    if (hasUnsentDraft()) {
      showPageToast("Обнаружен незавершённый ввод. Импорт не возобновлён, чтобы не потерять черновик.");
      return {resumed:false,reason:"unsent-draft"};
    }
    importGeneration+=1;
    const generation=importGeneration;
    const saved=await updateImportJob({status:"running",pauseReason:""});
    if (!saved || !isImportRunActive(generation)) return {resumed:false,reason:"storage-error"};
    scheduleHistoryImportStep(250,generation);
    return {resumed:true};
  }

  async function retryFailedHistoryImport() {
    if (!importJob || !importJob.failed.length) return {retried:0};
    const keys=Array.from(new Set(importJob.failed.map(item=>item.key))).filter(isStableChatKey);
    const positions=Object.fromEntries(keys.map(key=>[key,importJob.positions&&importJob.positions[key]||null]));
    importGeneration+=1;
    const generation=importGeneration;
    importJob={
      schemaVersion:1,status:keys.length?"running":"completed",queue:keys,cursor:0,processed:[],failed:[],
      total:keys.length,skipped:0,currentKey:"",positions,locateAttempts:0,busyPasses:0,
      historyScrollTop:Number(lastScan&&lastScan.scroller&&lastScan.scroller.scrollTop)||0,
      phase:"idle",attempts:0,captureRetries:0,
      baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,lastError:"",
      pauseReason:"",createdAt:importJob.createdAt,updatedAt:Date.now(),finishedAt:keys.length?0:Date.now(),retryRun:(importJob.retryRun||0)+1
    };
    const saved=await persistImportJob();
    if (!saved) return {retried:0,reason:"storage-error"};
    if (keys.length) scheduleHistoryImportStep(250,generation);
    return {retried:keys.length};
  }

  async function failCurrentImportItem(message,generation=importGeneration) {
    if (!isImportRunActive(generation)) return;
    const key=importJob.queue[importJob.cursor];
    if (key) importJob.failed.push({key,attempts:importJob.attempts,error:String(message||"Не удалось открыть диалог").slice(0,300),failedAt:Date.now()});
    importJob.cursor+=1;
    importJob.currentKey="";
    importJob.phase="idle";
    importJob.attempts=0;
    importJob.captureRetries=0;
    importJob.locateAttempts=0;
    importJob.busyPasses=0;
    importJob.baselineUrl="";
    importJob.baselineFingerprint="";
    importJob.lastFingerprint="";
    importJob.stablePasses=0;
    importJob.lastError=String(message||"").slice(0,300);
    const saved=await persistImportJob();
    if (!saved || generation!==importGeneration) return;
    if (importJob.cursor>=importJob.queue.length) restoreImportScrollPosition();
    scheduleHistoryImportStep(350,generation);
  }

  async function completeCurrentImportItem(generation=importGeneration) {
    if (!isImportRunActive(generation)) return;
    const key=importJob.queue[importJob.cursor];
    const item=key?state.chats[key]:null;
    const textTruncated=!!(item&&item.textTruncated);
    const hasText=!!(item&&typeof item.text==="string"&&item.text.length>=40&&!textTruncated);
    const hasCount=!!(item&&Number.isInteger(item.userMessageCount));
    if (!hasText || !hasCount) {
      if (!textTruncated && importJob.captureRetries<3) {
        importJob.captureRetries+=1;
        importJob.phase="stabilizing";
        importJob.lastError="Ожидание полного текста и/или счётчика";
        const saved=await persistImportJob();
        if (!saved || !isImportRunActive(generation)) return;
        scheduleHistoryImportStep(1600,generation);
        return;
      }
      importJob.processed.push({key,status:"partial",textLength:item&&item.text?item.text.length:0,
        textTruncated,userMessageCount:hasCount?item.userMessageCount:null,completedAt:Date.now()});
      importJob.failed.push({
        key,attempts:importJob.attempts,
        error:textTruncated?"Текст сессии превышает лимит 100000 символов и сохранён как обрезанный":
          !hasText&&!hasCount?"Не удалось получить текст и счётчик":
          !hasText?"Текст сессии не извлечён":"Не распознаны реплики пользователя",
        failedAt:Date.now(),partial:true
      });
    } else {
      importJob.processed.push({key,status:"complete",textLength:item.text.length,userMessageCount:item.userMessageCount,completedAt:Date.now()});
    }
    importJob.cursor+=1;
    importJob.currentKey="";
    importJob.phase="idle";
    importJob.attempts=0;
    importJob.captureRetries=0;
    importJob.locateAttempts=0;
    importJob.busyPasses=0;
    importJob.baselineUrl="";
    importJob.baselineFingerprint="";
    importJob.lastFingerprint="";
    importJob.stablePasses=0;
    importJob.lastError="";
    if (importJob.cursor>=importJob.queue.length) {
      importJob.status="completed";
      importJob.finishedAt=Date.now();
    }
    const saved=await persistImportJob();
    if (!saved || generation!==importGeneration) return;
    render();
    if (importJob.status==="running") scheduleHistoryImportStep(450,generation);
    else {
      restoreImportScrollPosition();
      showPageToast("Импорт завершён: "+importJob.processed.length+" обработано, "+importJob.failed.length+" ошибок.");
    }
  }

  function importPageIsBusy(root) {
    return Array.from((root||document).querySelectorAll('[aria-busy="true"],[role="progressbar"],[data-loading="true"]')).some(node=>{
      const rect=node.getBoundingClientRect(),style=window.getComputedStyle(node);
      return rect.width>0&&rect.height>0&&style.display!=="none"&&style.visibility!=="hidden";
    });
  }

  async function stepHistoryImport(generation=importGeneration) {
    if (!isImportRunActive(generation)) return;
    if (activePriming || !lastScan) {
      scheduleHistoryImportStep(1100,generation);
      return;
    }
    if (hasUnsentDraft()) {
      await pauseHistoryImport("unsent-draft");
      return;
    }
    if (importJob.cursor>=importJob.queue.length) {
      importJob.status="completed";
      importJob.finishedAt=Date.now();
      importJob.currentKey="";
      const saved=await persistImportJob();
      if (!saved || generation!==importGeneration) return;
      restoreImportScrollPosition();
      render();
      showPageToast("Импорт завершён: "+importJob.processed.length+" обработано, "+importJob.failed.length+" ошибок.");
      return;
    }

    const key=importJob.queue[importJob.cursor];
    importJob.currentKey=key;
    const freshScan=scanHistory();
    if (freshScan) { lastScan=freshScan; region=freshScan.region; }
    if (!isImportTargetLoaded(key)) {
      if (importJob.phase!=="opening") {
        importJob.phase="opening";
        importJob.attempts=0;
        importJob.baselineUrl=location.href;
        importJob.baselineFingerprint=getPageFingerprint();
        importJob.lastFingerprint="";
        importJob.stablePasses=0;
        importJob.busyPasses=0;
      }
      if (importJob.attempts>=3) {
        await failCurrentImportItem("Не удалось подтвердить открытие нужной Google AI Mode-сессии.",generation);
        return;
      }
      const row=findNativeRow(key);
      if (!row) {
        if (importJob.locateAttempts<8 && scrollToImportRow(key)) {
          const saved=await persistImportJob();
          if (!saved || !isImportRunActive(generation)) return;
          scheduleHistoryImportStep(650,generation);
          return;
        }
        importJob.attempts+=1;
        const saved=await persistImportJob();
        if (!saved || !isImportRunActive(generation)) return;
        if (importJob.attempts>=3) await failCurrentImportItem("Строку диалога не удалось повторно найти в виртуализированной истории Google.",generation);
        else scheduleHistoryImportStep(1400,generation);
        return;
      }
      importJob.locateAttempts=0;
      importJob.attempts+=1;
      const saved=await persistImportJob();
      if (!saved || !isImportRunActive(generation)) return;
      // The import fallback may rely on a native-row click when Google omits
      // the thread ID from the conversation DOM. Clear stale evidence first.
      pendingCurrentKey=null;
      pendingCurrentHref="";
      pendingCurrentFingerprint="";
      if (!isImportRunActive(generation)) return;
      clickNative(row);
      scheduleHistoryImportStep(1800,generation);
      return;
    }

    const root=currentConversationRoot();
    if (importPageIsBusy(root)) {
      importJob.busyPasses=(importJob.busyPasses||0)+1;
      if (importJob.busyPasses>=25) {
        await failCurrentImportItem("Google не завершил загрузку диалога за отведённое время.",generation);
        return;
      }
      const saved=await persistImportJob();
      if (!saved || !isImportRunActive(generation)) return;
      scheduleHistoryImportStep(1400,generation);
      return;
    }
    importJob.busyPasses=0;
    const fingerprint=getPageFingerprint();
    if (fingerprint===importJob.lastFingerprint && fingerprint!==importJob.baselineFingerprint) {
      importJob.stablePasses+=1;
    } else {
      importJob.lastFingerprint=fingerprint;
      importJob.stablePasses=0;
    }
    importJob.phase="stabilizing";
    if (importJob.stablePasses<1) {
      const saved=await persistImportJob();
      if (!saved || !isImportRunActive(generation)) return;
      scheduleHistoryImportStep(1300,generation);
      return;
    }
    if (!isImportRunActive(generation)) return;
    const capture=await captureCurrentPage();
    if (!isImportRunActive(generation) || (capture && capture.reason==="storage-error")) return;
    await completeCurrentImportItem(generation);
  }

  function buildDataBackup() {
    return {
      format:BACKUP_FORMAT,
      formatVersion:BACKUP_FORMAT_VERSION,
      extension:{name:"Google Search AI Chat Organizer",version:VERSION},
      exportedAt:new Date().toISOString(),
      data:{
        [FOLDERS_KEY]:state.folders,
        [CHATS_KEY]:state.chats,
        [UI_KEY]:{open:true,diagHidden:false,diagVersion:VERSION,messageFilter:uiPrefs.messageFilter},
        [IMPORT_KEY]:importJob
      }
    };
  }

  function countFolders(folders) {
    return (folders||[]).reduce((total,folder)=>total+1+countFolders(folder.children||[]),0);
  }

  function parseDataBackup(input) {
    let backup=input;
    if (typeof input==="string") {
      try { backup=JSON.parse(input); }
      catch (_error) { throw new Error("Файл не является корректным JSON."); }
    }
    if (!isPlainRecord(backup) || backup.format!==BACKUP_FORMAT) {
      throw new Error("Это не резервная копия Google Search AI Chat Organizer.");
    }
    if (![1,BACKUP_FORMAT_VERSION].includes(backup.formatVersion)) {
      throw new Error("Неподдерживаемая версия резервной копии: "+String(backup.formatVersion)+".");
    }
    if (!isPlainRecord(backup.data) || !Array.isArray(backup.data[FOLDERS_KEY]) ||
        !isPlainRecord(backup.data[CHATS_KEY])) {
      throw new Error("В резервной копии отсутствуют папки или база диалогов.");
    }
    return {
      folders:backup.data[FOLDERS_KEY],
      chats:backup.data[CHATS_KEY],
      ui:isPlainRecord(backup.data[UI_KEY])?backup.data[UI_KEY]:{},
      importJob:backup.formatVersion>=2?normalizeImportJob(backup.data[IMPORT_KEY]):null
    };
  }

  function pauseRestoredImportJob(job) {
    if (!job) return null;
    return Object.assign({},job,{
      status:"paused",pauseReason:"restored-backup",currentKey:"",phase:"idle",
      attempts:0,captureRetries:0,locateAttempts:0,busyPasses:0,
      baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0
    });
  }

  async function restoreDataBackup(input,requireConfirmation=true) {
    const incoming=parseDataBackup(input);
    const incomingChatCount=Object.keys(incoming.chats).length;
    const incomingFolderCount=countFolders(incoming.folders);
    if (requireConfirmation && !window.confirm(
      "Восстановить резервную копию?\n\n"+
      "Будут заменены текущие данные этого браузера ("+Object.keys(state.chats).length+" записей).\n"+
      "В выбранном файле: "+incomingFolderCount+" папок и "+incomingChatCount+" записей.\n\n"+
      "Если в этом браузере уже есть нужные данные, сначала сохраните отдельную копию."
    )) return {cancelled:true};

    const filter=["all","single","multi","unknown"].includes(incoming.ui.messageFilter)?incoming.ui.messageFilter:"all";
    const nextUi={open:true,diagHidden:false,diagVersion:VERSION,messageFilter:filter};
    incoming.importJob=pauseRestoredImportJob(incoming.importJob);
    dataEpoch=Date.now().toString(36)+"-"+makeId();
    await withFolderTreeLock(async () => {
      await storageQueue;
      await storageSet({[FOLDERS_KEY]:incoming.folders,[CHATS_KEY]:incoming.chats,[UI_KEY]:nextUi,[IMPORT_KEY]:incoming.importJob,[DATA_EPOCH_KEY]:dataEpoch});
    });
    state.folders=[];
    state.chats={};
    uiPrefs.open=true;
    uiPrefs.diagHidden=false;
    uiPrefs.messageFilter=filter;
    await loadState();
    if (importJob) { importJob=pauseRestoredImportJob(importJob); await persistImportJob(); }
    openFolders.clear();
    currentKey=null;
    pendingCurrentKey=null;
    pendingCurrentHref="";
    pendingCurrentFingerprint="";
    await persist();
    if (ui) { ui.filter.value=uiPrefs.messageFilter; render(); }
    if (lastScan) { positionHost(); updateDetectionDiagnostic(lastScan); }
    const result={cancelled:false,chatCount:getAllChatUrls().length,folderCount:countFolders(state.folders)};
    showPageToast("Импорт завершён: "+result.chatCount+" диалогов и "+result.folderCount+" папок восстановлено.");
    return result;
  }

  async function saveDataBackup() {
    const json=JSON.stringify(buildDataBackup(),null,2)+"\n";
    const suggestedName="Google-AI-Chat-Organizer-backup-"+new Date().toISOString().slice(0,10)+".json";
    if (typeof window.showSaveFilePicker==="function") {
      let handle;
      try {
        // Called directly from the user click handler to keep transient activation.
        handle=await window.showSaveFilePicker({
          suggestedName,
          types:[{description:"Резервная копия органайзера (JSON)",accept:{"application/json":[".json"]}}]
        });
      } catch (error) {
        if (error && error.name==="AbortError") return {cancelled:true};
        throw error;
      }
      const writable=await handle.createWritable();
      try { await writable.write(json); await writable.close(); }
      catch (error) {
        if (writable && typeof writable.abort==="function") { try { await writable.abort(); } catch (_ignored) {} }
        throw error;
      }
      showPageToast("Резервная копия сохранена: "+(handle.name||suggestedName));
      return {method:"file-picker",filename:handle.name||suggestedName,bytes:json.length};
    }

    const blob=new Blob([json],{type:"application/json;charset=utf-8"});
    const objectUrl=URL.createObjectURL(blob);
    const link=document.createElement("a");
    link.href=objectUrl;
    link.download=suggestedName;
    link.style.display="none";
    document.body.appendChild(link);
    link.click();
    link.remove();
    window.setTimeout(()=>URL.revokeObjectURL(objectUrl),1500);
    showPageToast("Файл копии отправлен в загрузки. Чтобы выбрать папку, настройте место загрузки в браузере.");
    return {method:"download",filename:suggestedName,bytes:json.length};
  }

  async function importDataBackupFile(file) {
    if (!file || typeof file.text!=="function") throw new Error("Не удалось прочитать выбранный файл.");
    return restoreDataBackup(await file.text(),true);
  }

  async function chooseDataBackupFile() {
    if (typeof window.showOpenFilePicker==="function") {
      let handles;
      try {
        handles=await window.showOpenFilePicker({
          multiple:false,
          types:[{description:"Резервная копия органайзера (JSON)",accept:{"application/json":[".json"]}}]
        });
      } catch (error) {
        if (error && error.name==="AbortError") return {cancelled:true};
        throw error;
      }
      return importDataBackupFile(await handles[0].getFile());
    }

    return new Promise((resolve,reject)=>{
      const input=document.createElement("input");
      input.type="file";
      input.accept=".json,application/json";
      input.style.display="none";
      input.addEventListener("change",async()=>{
        const file=input.files&&input.files[0];
        input.remove();
        if (!file) { resolve({cancelled:true}); return; }
        try { resolve(await importDataBackupFile(file)); }
        catch (error) { reject(error); }
      },{once:true});
      (document.body||document.documentElement).appendChild(input);
      input.click();
    });
  }


  function exportChat(url) {
    if (resolveCurrentKey() === url) captureCurrentPage();
    const item = state.chats[url];
    if (!item || !item.text) {
      const current = resolveCurrentKey() === url;
      showPageToast(current
        ? "Текст пока не удалось извлечь из открытой сессии. Откройте «Диагностика» → «Снимок DOM»: нужно проверить маркеры сообщения и ID текущей ветки."
        : "Этот диалог ещё не индексирован. Откройте его в AI Mode и дождитесь полной загрузки ответа; затем повторите экспорт.");
      return;
    }
    const title = item.title || titleForUrl(url);
    const output = "# " + title + "\n\nИсточник: " +
      (item.url || (/^https:/.test(url) ? url : "")) + "\n\n" + item.text + "\n";
    const blob = new Blob(["\uFEFF", output], { type:"text/markdown;charset=utf-8" });
    const objectUrl = URL.createObjectURL(blob);
    const link = document.createElement("a");
    const safeName = title.replace(/[\\/:*?"<>|]+/g,"-").replace(/\s+/g," ").trim().slice(0,70) || "google-ai-chat";
    link.href = objectUrl;
    link.download = safeName + ".md";
    link.style.display = "none";
    document.body.appendChild(link);
    link.click();
    link.remove();
    window.setTimeout(() => URL.revokeObjectURL(objectUrl),1500);
    showPageToast("Экспорт Markdown подготовлен: " + safeName + ".md");
  }

  function createChatRow(url) {
    if (!isStableChatKey(url) || !state.chats[url]) return createElement("div", "empty-note", "Диалог пока не идентифицирован.");
    const key = url;
    const item = state.chats[key];
    const row = createElement("div", key === currentKey ? "chat-row current" : "chat-row");
    const link = createElement("a", "chat-link", item.title || titleForUrl(key));
    link.href = item.url || "#";
    link.title = item.title || key;
    link.dataset.chatKey = key;
    link.draggable = true;
    if (!item.text) link.classList.add("not-indexed");
    if (item.missing) link.classList.add("missing");
    link.addEventListener("click", (event) => {
      if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey) return;
      event.preventDefault();
      openChat(key);
    });
    link.addEventListener("dragstart", (event) => {
      event.dataTransfer.effectAllowed = "move";
      event.dataTransfer.setData("text/x-google-ai-chat-key", key);
      event.dataTransfer.setData("text/plain", key);
    });
    row.appendChild(link);
    const actions = createElement("div", "chat-actions");
    const count = Number.isInteger(item.userMessageCount) ? item.userMessageCount : null;
    const countBadge = createElement("span", "message-count", count === null ? "?" : String(count));
    countBadge.title = count === null
      ? "Количество реплик ещё не определено"
      : count + (count === 1 ? " реплика пользователя" : " реплик пользователя");
    row.appendChild(countBadge);
    actions.appendChild(createButton("MD", "Экспортировать в Markdown", () => exportChat(key), "export-button"));
    row.appendChild(actions);
    return row;
  }

  function addDropTarget(element, folder) {
    element.addEventListener("dragover", (event) => {
      event.preventDefault();
      event.stopPropagation();
      if (event.dataTransfer) event.dataTransfer.dropEffect = "move";
      element.classList.add("drop-target");
    });
    element.addEventListener("dragleave", (event) => {
      if (!element.contains(event.relatedTarget)) element.classList.remove("drop-target");
    });
    element.addEventListener("drop", (event) => {
      event.preventDefault();
      event.stopPropagation();
      element.classList.remove("drop-target");
      let key = event.dataTransfer.getData("text/x-google-ai-chat-key") || "";
      if (!key) key = normalizeKey((event.dataTransfer.getData("text/plain") || "").split(/\r?\n/)[0].trim()) || "";
      if (!key || !state.chats[key]) {
        setStatus("Перетащите сюда чат из списка органайзера.");
        return;
      }
      assignChat(key, folder);
    });
  }

  function countNestedChats(folders) {
    let count = 0;
    (folders || []).forEach((folder) => {
      count += (folder.chat_urls || []).length + countNestedChats(folder.children || []);
    });
    return count;
  }

  function renderSearchResults(query) {
    const normalized = query.toLocaleLowerCase();
    const matching = getAllChatUrls().map((url) => {
      const item = state.chats[url] || { title: titleForUrl(url), text: "" };
      const source = (item.title + "\n" + item.text + "\n" + url).toLocaleLowerCase();
      return { url: url, item: item, matched: source.includes(normalized) && isChatVisibleForFilter(url) };
    }).filter((entry) => entry.matched);
    ui.tree.appendChild(createElement("div", "search-caption", "Найдено: " + matching.length));
    if (!matching.length) {
      ui.tree.appendChild(createElement("div", "empty-note", "Совпадений нет или реплики ещё не рассчитаны."));
      return;
    }
    matching.sort((a, b) => (b.item.updatedAt || 0) - (a.item.updatedAt || 0));
    matching.forEach((entry) => ui.tree.appendChild(createChatRow(entry.url)));
  }

  function renderFolder(folder, depth) {
    const direct = (folder.chat_urls || []).filter((url) =>
      isStableChatKey(url) && state.chats[url] && !state.chats[url].missing && isChatVisibleForFilter(url)
    );
    const nested = (folder.children || []).map((child) => renderFolder(child, depth + 1)).filter(Boolean);
    if (uiPrefs.messageFilter !== "all" && direct.length === 0 && nested.length === 0) return null;

    const details = createElement("details", "folder");
    details.open = openFolders.has(folder.id);
    details.addEventListener("toggle", () => {
      if (details.open) openFolders.add(folder.id);
      else openFolders.delete(folder.id);
    });
    addDropTarget(details, folder);

    const summary = createElement("summary", "folder-summary");
    const marker = createElement("span", "folder-marker");
    marker.style.backgroundColor = folder.color || FOLDER_COLORS[0];
    const name = createElement("span", "folder-name", folder.name);
    const count = direct.length + nested.reduce((sum, node) => sum + Number(node.dataset.visibleCount || 0), 0);
    const badge = createElement("span", "folder-count", String(count));
    const actions = createElement("span", "folder-actions");

    if (depth < MAX_DEPTH) actions.appendChild(createButton("+", "Создать подпапку", () => addFolder(folder.id)));
    actions.appendChild(createButton("✎", "Переименовать папку", () => {
      const next = window.prompt("Название папки:", folder.name);
      if (next && next.trim()) mutateFolderTree((folders) => {
        const target = findFolder(folders, folder.id);
        if (!target) return false;
        target.name = next.trim();
        return true;
      }).catch(reportFolderMutationFailure);
    }));
    actions.appendChild(createButton("●", "Изменить цвет папки", () => {
      const next = window.prompt("Цвет в формате HEX:", folder.color || FOLDER_COLORS[0]);
      if (next && /^#[0-9a-f]{6}$/i.test(next.trim())) mutateFolderTree((folders) => {
        const target = findFolder(folders, folder.id);
        if (!target) return false;
        target.color = next.trim();
        return true;
      }).catch(reportFolderMutationFailure);
      else if (next) window.alert("Укажите цвет в формате #4285F4.");
    }));
    actions.appendChild(createButton("×", "Удалить папку", () => {
      if (!window.confirm("Удалить папку «" + folder.name + "»? Вложенные папки будут подняты на уровень выше.")) return;
      mutateFolderTree((folders) => removeFolderFromList(folders, folder.id, null))
        .then((changed) => { if (changed) openFolders.delete(folder.id); })
        .catch(reportFolderMutationFailure);
    }));
    summary.append(marker, name, badge, actions);
    details.appendChild(summary);

    const children = createElement("div", "folder-contents");
    direct.forEach((url) => {
      const row = createChatRow(url);
      if (row) children.appendChild(row);
    });
    nested.forEach((node) => children.appendChild(node));
    if (!children.childElementCount) children.appendChild(createElement("div", "empty-note", "Пока нет подтверждённых диалогов."));
    details.appendChild(children);
    details.dataset.visibleCount = String(count);
    return details;
  }

  function render() {
    if (!ui || !ui.tree) return;
    ui.tree.replaceChildren();
    const query = ui.search.value.trim();
    if (query) {
      renderSearchResults(query);
    } else {
      state.folders.forEach((folder) => {
        const node = renderFolder(folder, 1);
        if (node) ui.tree.appendChild(node);
      });
      const assigned = new Set(collectAssignedUrls(state.folders).filter(isStableChatKey));
      const unassigned = getAllChatUrls().filter((url) =>
        !assigned.has(url) && !state.chats[url].missing && isChatVisibleForFilter(url)
      );
      const recent = createElement("details", "folder unassigned");
      recent.open = true;
      const summary = createElement("summary", "folder-summary");
      summary.append(createElement("span", "folder-marker neutral-marker"));
      summary.append(createElement("span", "folder-name", "Без папки"));
      summary.append(createElement("span", "folder-count", String(unassigned.length)));
      recent.appendChild(summary);
      const contents = createElement("div", "folder-contents");
      unassigned.sort((a, b) => {
        const ia = state.chats[a] || {}; const ib = state.chats[b] || {};
        const oa = Number.isFinite(ia.order) ? ia.order : 1e9;
        const ob = Number.isFinite(ib.order) ? ib.order : 1e9;
        return oa - ob || (ib.updatedAt || 0) - (ia.updatedAt || 0);
      });
      unassigned.forEach((url) => contents.appendChild(createChatRow(url)));
      if (!unassigned.length) contents.appendChild(createElement("div", "empty-note", "Нет диалогов для выбранного фильтра."));
      recent.appendChild(contents);
      ui.tree.appendChild(recent);
    }

    const all = getAllChatUrls();
    const indexed = all.filter((url) => state.chats[url] && state.chats[url].text).length;
    const oneTurn = all.filter((url) => state.chats[url].userMessageCount === 1).length;
    const multiTurn = all.filter((url) => Number.isInteger(state.chats[url].userMessageCount) && state.chats[url].userMessageCount >= 2).length;
    const unknown = all.filter((url) => !Number.isInteger(state.chats[url].userMessageCount)).length;
    const unverified = Object.keys(state.chats).filter((key) => !isStableChatKey(key)).length;
    const googleCount = lastScan && lastScan.complete ? lastScan.rows.length : null;
    const googleLabel = googleCount === null ? "Google: список загружается" : "Google: " + googleCount;
    const loadingLabel = primingProgress ? " · подгрузка " + primingProgress.rows.size + (primingProgress.expectedCount ? "/" + primingProgress.expectedCount : "") : "";
    const archived=Object.values(state.chats).filter(item=>item&&item.missing).length;
    const pendingDeletion=Object.values(state.chats).filter(item=>item&&item.missingPending&&!item.missing).length;
    setStatus(googleLabel + " · в базе: " + all.length + " · 1 реплика: " + oneTurn + " · 2+: " + multiTurn +
      " · не рассчитано: " + unknown + " · без ID скрыто: " + unverified + " · текст: " + indexed +
      (pendingDeletion?" · проверка удаления: "+pendingDeletion:"") +
      (archived?" · скрыто после Google Delete: "+archived+" (локальный архив сохранён)":"") + loadingLabel);
  }

  function createInterface() {
    host = document.createElement("div");
    host.id = "google-search-ai-chat-organizer";
    // The organizer is a fixed overlay laid exactly over Google's own "Recent" box,
    // so it never depends on (or disturbs) Google's flex/grid layout.
    host.style.cssText = "position:fixed;z-index:" + HOST_Z_INDEX + ";display:none;box-sizing:border-box;margin:0;padding:0;overflow:hidden;border-radius:12px;";
    shadow = host.attachShadow({ mode: "open" });

    const style = createElement("style");
    style.textContent = [
      ":host { all: initial; display:block; font-family:Arial,sans-serif; }",
      "* { box-sizing:border-box; } [hidden] { display:none !important; }",
      ".wrap { height:100%; color-scheme:light; --gsaco-text:#202124; --gsaco-bg:#fff; --gsaco-border:#dadce0; --gsaco-muted:#5f6368; --gsaco-input:#fff; --gsaco-hover:#f1f3f4; --gsaco-link:#1a73e8; }",
      ".wrap.dark { color-scheme:dark; --gsaco-text:#e8eaed; --gsaco-bg:#202124; --gsaco-border:#5f6368; --gsaco-muted:#bdc1c6; --gsaco-input:#292a2d; --gsaco-hover:#303134; --gsaco-link:#8ab4f8; }",
      ".panel { display:flex; flex-direction:column; height:100%; color:var(--gsaco-text); background:var(--gsaco-bg); border:1px solid var(--gsaco-border); border-radius:12px; padding:10px; font:13px/1.4 Arial,sans-serif; min-width:0; }",
      ".bar { display:block; width:100%; height:34px; color:var(--gsaco-text); background:var(--gsaco-bg); border:1px solid var(--gsaco-border); border-radius:10px; font:12px Arial,sans-serif; cursor:pointer; }",
      ".header-action { border:1px solid var(--gsaco-border); border-radius:7px; padding:5px 7px; background:var(--gsaco-input); color:var(--gsaco-muted); font-size:10px; }",
      ".toast { display:none; flex:0 0 auto; margin-top:6px; padding:7px 8px; border:1px solid var(--gsaco-border); border-radius:7px; background:var(--gsaco-hover); color:var(--gsaco-text); font-size:10px; } .toast.visible { display:block; }",
      ".data-actions { flex:0 0 auto; display:grid; grid-template-columns:1fr 1fr; gap:6px; margin:0 0 7px; } .data-action { display:flex; align-items:center; justify-content:center; min-width:0; height:30px; padding:0 5px; border:1px solid var(--gsaco-border); border-radius:8px; background:var(--gsaco-input); color:var(--gsaco-text); font-size:10px; white-space:nowrap; } .data-action:hover { background:var(--gsaco-hover); } .import-actions { flex:0 0 auto; display:grid; grid-template-columns:minmax(0,1fr) auto auto; gap:5px; margin:0 0 4px; } .import-action { min-width:0; height:29px; padding:0 6px; border:1px solid var(--gsaco-border); border-radius:7px; background:var(--gsaco-input); color:var(--gsaco-text); font-size:10px; white-space:nowrap; } .import-action.primary-import { border-color:#1a73e8; color:#1a73e8; font-weight:600; } .import-action:disabled { opacity:.55; cursor:default; } .import-status { flex:0 0 auto; margin:0 0 7px; min-height:13px; color:var(--gsaco-muted); font-size:9px; line-height:1.35; }",
      ".header { flex:0 0 auto; display:flex; align-items:center; justify-content:space-between; gap:8px; margin-bottom:9px; }",
      ".brand { min-width:0; } .brand strong { display:block; font-size:13px; font-weight:700; } .brand small { display:block; color:var(--gsaco-muted); font-size:10px; }",
      ".header-actions { display:flex; align-items:center; gap:4px; }",
      "button { font:inherit; cursor:pointer; } .primary { border:0; border-radius:8px; padding:6px 9px; background:#1a73e8; color:white; font-weight:600; white-space:nowrap; } .primary:hover { background:#1765cc; }",
      ".search-wrap { flex:0 0 auto; display:flex; align-items:center; gap:7px; border:1px solid var(--gsaco-border); border-radius:8px; padding:0 8px; margin:0 0 8px; background:var(--gsaco-input); }",
      ".search-icon { color:var(--gsaco-muted); font-size:16px; } input { min-width:0; width:100%; height:32px; border:0; outline:0; background:transparent; color:inherit; font:inherit; }",
      ".filter-wrap { display:flex; align-items:center; gap:6px; margin:0 0 8px; color:var(--gsaco-muted); font-size:10px; } .filter-wrap select { flex:1; min-width:0; height:29px; border:1px solid var(--gsaco-border); border-radius:7px; padding:0 6px; color:var(--gsaco-text); background:var(--gsaco-input); font:11px Arial,sans-serif; }",
      ".message-count { flex:0 0 auto; color:var(--gsaco-muted); font-size:9px; min-width:13px; text-align:center; }",
      ".tree { flex:1 1 auto; min-height:0; overflow:auto; overscroll-behavior:contain; } details { min-width:0; } .folder { margin:2px 0; border-radius:7px; }",
      ".folder-summary { list-style:none; display:flex; align-items:center; gap:6px; min-height:31px; padding:4px 5px; border-radius:7px; cursor:pointer; user-select:none; } .folder-summary::-webkit-details-marker { display:none; }",
      ".folder-summary::before { content:'›'; display:inline-block; width:9px; color:var(--gsaco-muted); transition:transform .12s ease; } details[open] > .folder-summary::before { transform:rotate(90deg); }",
      ".folder-marker { flex:0 0 9px; width:9px; height:9px; border-radius:3px; } .neutral-marker { background:#9aa0a6; }",
      ".folder-name { flex:1; min-width:0; overflow:hidden; text-overflow:ellipsis; white-space:nowrap; font-weight:600; } .folder-count { color:var(--gsaco-muted); font-size:10px; }",
      ".folder-actions { display:flex; align-items:center; gap:1px; opacity:.75; } .mini-button { border:0; color:var(--gsaco-muted); background:transparent; border-radius:5px; min-width:21px; height:21px; padding:0 4px; font-size:13px; }",
      ".mini-button:hover,.export-button:hover { background:var(--gsaco-hover); color:var(--gsaco-text); } .folder-contents { margin-left:13px; padding-left:8px; border-left:1px solid var(--gsaco-border); }",
      ".chat-row { display:flex; align-items:center; gap:4px; min-width:0; padding:4px 3px 4px 5px; border-radius:6px; } .chat-row:hover { background:var(--gsaco-hover); } .chat-row.current { background:var(--gsaco-hover); box-shadow:inset 2px 0 0 #1a73e8; }",
      ".chat-link { flex:1; min-width:0; color:var(--gsaco-link); text-decoration:none; overflow:hidden; text-overflow:ellipsis; white-space:nowrap; font-size:12px; } .chat-link:hover { text-decoration:underline; } .chat-link.not-indexed { color:var(--gsaco-text); } .chat-link.missing { opacity:.55; font-style:italic; }",
      ".chat-actions { display:flex; gap:2px; flex:0 0 auto; } .export-button { border:1px solid transparent; border-radius:4px; background:transparent; color:var(--gsaco-muted); padding:2px 3px; font-size:9px; }",
      ".empty-note,.search-caption { color:var(--gsaco-muted); font-size:11px; padding:7px 6px; } .search-caption { font-weight:600; }",
      ".status { flex:0 0 auto; border-top:1px solid var(--gsaco-border); margin-top:8px; padding-top:7px; font-size:10px; color:var(--gsaco-muted); }",
      ".drop-target > .folder-summary,.drop-target { background:rgba(26,115,232,.10); outline:1px dashed #1a73e8; outline-offset:-1px; }"
    ].join("\n");
    shadow.appendChild(style);

    const wrap = createElement("div", "wrap");
    const panel = createElement("section", "panel");
    const header = createElement("div", "header");
    const brand = createElement("div", "brand");
    brand.append(createElement("strong", "", "AI Chat Organizer"));
    brand.append(createElement("small", "", "Папки для поисковых AI-диалогов"));
    const headerActions = createElement("div", "header-actions");
    headerActions.append(
      createButton("+ Папка", "Создать папку верхнего уровня", () => addFolder(), "primary"),
      createButton("i", "Диагностика: показать или скрыть панель и снимок DOM", () => toggleDiagnostics(), "header-action"),
      createButton("⌃", "Свернуть органайзер и показать родной список Google", () => setOpen(false))
    );
    header.append(brand, headerActions);

    const dataActions=createElement("div","data-actions");
    dataActions.append(
      createButton("↓ Сохранить","Сохранить резервную копию JSON в выбранное место",()=>{
        saveDataBackup().catch(error=>showPageToast("Не удалось сохранить копию: "+error.message));
      },"data-action"),
      createButton("↑ Восстановить","Восстановить данные из выбранного JSON-файла",()=>{
        chooseDataBackupFile().catch(error=>showPageToast("Не удалось восстановить копию: "+error.message));
      },"data-action")
    );

    const importActions=createElement("div","import-actions");
    const importButton=createButton("Импорт истории","Последовательно открыть доступные диалоги и сохранить текст/счётчики",()=>{
      if (importJob && importJob.status==="paused") resumeHistoryImport();
      else startHistoryImport();
    },"import-action primary-import");
    const pauseButton=createButton("Пауза","Приостановить импорт с сохранением прогресса",()=>pauseHistoryImport("manual"),"import-action");
    const retryButton=createButton("Retry","Повторить диалоги, которые не удалось прочитать",()=>retryFailedHistoryImport(),"import-action");
    pauseButton.hidden=true;
    retryButton.hidden=true;
    importActions.append(importButton,pauseButton,retryButton);
    const importStatus=createElement("div","import-status");
    importStatus.setAttribute("role","status");
    importStatus.setAttribute("aria-live","polite");

    const searchWrap = createElement("label", "search-wrap");
    searchWrap.appendChild(createElement("span", "search-icon", "⌕"));
    const search = createElement("input");
    search.type = "search";
    search.placeholder = "Поиск по названиям и тексту чатов";
    search.setAttribute("aria-label", "Поиск по AI-чатам");
    search.addEventListener("input", render);
    searchWrap.appendChild(search);

    const filterWrap = createElement("label", "filter-wrap");
    filterWrap.appendChild(createElement("span", "", "Реплики"));
    const filter = createElement("select");
    filter.setAttribute("aria-label", "Фильтр по количеству реплик пользователя");
    [
      ["all", "Все диалоги"],
      ["multi", "2+ реплики"],
      ["single", "1 реплика"],
      ["unknown", "Не рассчитано"]
    ].forEach(([value, label]) => {
      const option = createElement("option", "", label);
      option.value = value;
      filter.appendChild(option);
    });
    filter.value = uiPrefs.messageFilter;
    filter.addEventListener("change", () => {
      uiPrefs.messageFilter = filter.value;
      saveUiPrefs();
      render();
    });
    filterWrap.appendChild(filter);

    const tree = createElement("div", "tree");
    const status = createElement("div", "status");
    const toast = createElement("div", "toast");
    toast.setAttribute("role","status");
    toast.setAttribute("aria-live","polite");
    panel.append(header, dataActions, importActions, importStatus, searchWrap, filterWrap, tree, status, toast);
    const bar = createButton("⌄ Папки AI-чатов — открыть органайзер", "Развернуть органайзер вместо списка Google", () => setOpen(true), "bar");
    bar.hidden = true;
    wrap.append(panel, bar);
    shadow.appendChild(wrap);
    ui = { wrap:wrap, panel, bar, tree, status, toast, search, filter, importButton, pauseButton, retryButton, importStatus };
    renderImportControls();
    render();
  }

  // ===================== Detection of Google's native history =====================

  function isRecentLabel(element) {
    if (!element || !element.isConnected) return false;
    const rect = element.getBoundingClientRect();
    // No viewport check: the heading may be scrolled out of view while the list is primed.
    if (rect.width < 8 || rect.height < 8) return false;
    const renderedText = cleanText(element.textContent);
    const ariaText = cleanText(element.getAttribute("aria-label"));
    return [renderedText, ariaText].filter(Boolean).some((label) => label.length <= 48 && RECENT_LABEL.test(label));
  }

  function findRecentLabel() {
    const labels = Array.from(document.querySelectorAll("h1,h2,h3,button,[role='heading'],[role='button']"))
      .filter((el) => isRecentLabel(el) && el.getBoundingClientRect().left < 420);
    const area = (el) => { const r = el.getBoundingClientRect(); return r.width * r.height; };
    labels.sort((a, b) => area(b) - area(a));
    return labels[0] || null;
  }

  function findScroller(from) {
    let node = from.parentElement;
    for (let depth = 0; depth < 16 && node && node !== document.body; depth += 1, node = node.parentElement) {
      const style = window.getComputedStyle(node);
      const rect = node.getBoundingClientRect();
      const isLeftRail = rect.width >= 150 && rect.width <= 460 &&
        rect.left >= -80 && rect.left <= 360 &&
        rect.height >= 100 && rect.height <= 1600;
      if (isLeftRail && /(auto|scroll|overlay)/.test(style.overflowY || "") &&
          node.scrollHeight > node.clientHeight + 20) return node;
    }
    return null;
  }

  function containsNavLabel(root) {
    const nodes = root.querySelectorAll("a,button,[role='button'],[role='link'],[role='menuitem']");
    for (let i = 0; i < Math.min(nodes.length, 80); i += 1) {
      if (NAV_LABELS.has(normTitle(nodes[i].getAttribute("aria-label") || nodes[i].textContent))) return true;
    }
    return false;
  }

  // Region = the exact box Google uses for "Recent": the organizer is laid over it.
  function findHistoryRegion(heading) {
    const scroller = findScroller(heading);
    let region = scroller || heading.parentElement;
    let node = scroller ? scroller.parentElement : heading.parentElement;

    // Use the nearest scroller for lazy loading, but let the overlay cover a
    // bounded enclosing history box when Google separates the header and list.
    for (let depth = 0; depth < 8 && node && node !== document.body; depth += 1, node = node.parentElement) {
      const rect = node.getBoundingClientRect();
      if (rect.width > 460 || rect.left > 360 || rect.left < -120 || containsNavLabel(node)) break;
      const boundedHistoryBox = rect.width >= 150 && rect.height >= 100 &&
        rect.width <= 460 && rect.height <= 1600;
      if (boundedHistoryBox && node.contains(heading) && (!scroller || node.contains(scroller))) region = node;
    }
    return { region: region, scroller: scroller };
  }

  function rowTitle(el) {
    let lines = String(el.innerText || el.textContent || "").split(/\n+/)
      .map((line) => cleanText(line).replace(/^[a-z][a-z_]{2,39}(?=[^a-z_\s])/, ""))
      .filter(Boolean);
    if (lines.length > 1) {
      const filtered = lines.filter((line) => !/^[a-z][a-z_]{2,39}$/.test(line));
      if (filtered.length) lines = filtered;
    }
    return (lines[0] || cleanText(el.getAttribute("aria-label"))).slice(0, 180);
  }

  // Only explicit Google conversation IDs or URLs containing a thread identity are eligible.
  function getHistoryRowCandidates(root, heading) {
    if (!root) return [];
    const identitySelector = ["[data-thread-id]","[data-session-thread-id]","[data-conversation-id]","[data-chat-id]","[data-session-id]","[data-mtid]"].join(",");
    const nodes = Array.from(root.querySelectorAll(CLICKABLE + "," + identitySelector));
    const accepted = [];
    nodes.forEach((node) => {
      if (node === heading || node.contains(heading) || heading.contains(node)) return;
      // Google stores data-thread-id on a nested button; the complete title belongs to the outer role=listitem.
      const listItem = node.matches("[role='listitem']") ? node : node.closest("[role='listitem']");
      let candidate = listItem && root.contains(listItem) ? listItem : node;
      if (!candidate.matches("[role='listitem'],button,a,[role='button'],[role='link']")) {
        candidate = candidate.closest("[role='listitem'],button,a,[role='button'],[role='link']") || candidate;
      }
      if (!root.contains(candidate) || candidate === heading || candidate.contains(heading)) return;
      if (accepted.some((existing) => existing === candidate || existing.contains(candidate))) return;
      const rect = candidate.getBoundingClientRect();
      if (rect.width < 100 || rect.width > 460 || rect.height < 20 || rect.height > 90) return;
      const title = rowTitle(candidate);
      if (!title || title.length < 2 || NAV_LABELS.has(normTitle(title)) || NOISE_ROW.test(title) ||
          RECENT_LABEL.test(title) || isJunkTitle(title)) return;
      accepted.push(candidate);
    });
    return accepted;
  }

  function detectRows(root, heading) {
    return getHistoryRowCandidates(root, heading).filter((el) => {
      const row = describeRow(el);
      return !!(row.key && isStableChatKey(row.key));
    });
  }
  function getUnclassifiedRows(root, heading) {
    return getHistoryRowCandidates(root, heading)
      .map(describeRow)
      .filter((row) => !row.key || !isStableChatKey(row.key));
  }

  function countUnclassifiedRows(root, heading) {
    return getUnclassifiedRows(root, heading).filter((row) => row.identityStatus !== "query-only").length;
  }

  function countUnclassifiedRows(root, heading) {
    if (!root) return 0;
    const candidates = Array.from(root.querySelectorAll(CLICKABLE));
    let count = 0;
    const counted = [];
    candidates.forEach((node) => {
      if (node === heading || node.contains(heading) || heading.contains(node)) return;
      if (counted.some((existing) => existing === node || existing.contains(node))) return;
      const rect = node.getBoundingClientRect();
      if (rect.width < 100 || rect.width > 460 || rect.height < 20 || rect.height > 90) return;
      const title = rowTitle(node);
      if (!title || title.length < 2 || NAV_LABELS.has(normTitle(title)) || NOISE_ROW.test(title) ||
          RECENT_LABEL.test(title) || isJunkTitle(title)) return;
      const row = describeRow(node);
      if (!row.key) { counted.push(node); count += 1; }
    });
    return count;
  }

  function attributeIdDetails(el) {
    const names = ["data-session-thread-id","data-thread-id","data-conversation-id","data-chat-id","data-session-id","data-mtid"];
    const selector = names.map((name) => "[" + name + "]").join(",");
    const nodes = [el].concat(Array.from(el.querySelectorAll(selector)).slice(0, 8));
    for (const node of nodes) for (const name of names) {
      const value = cleanText(node.getAttribute(name));
      if (value.length >= 1 && value.length <= 200 && /^[A-Za-z0-9._:-]+$/.test(value) &&
          !/^(true|false|null|undefined)$/i.test(value)) return { value, name };
    }
    return { value: "", name: "" };
  }
  function attributeId(el) { return attributeIdDetails(el).value; }

  function describeRow(el) {
    const title = rowTitle(el);
    const anchor = el.matches("a[href]") ? el : el.querySelector("a[href]");
    let href = "", urlKey = null, identityStatus = "ambiguous";
    if (anchor) try {
      const url = new URL(anchor.getAttribute("href"), location.href);
      if (isGoogleHost(url.hostname) && url.pathname === "/search") {
        href = url.href;
        urlKey = toStableThreadKey(url.href);
        if (!urlKey && url.searchParams.has("q")) identityStatus = "query-only";
      }
    } catch (_error) {}
    const idDetails = attributeIdDetails(el);
    const id = idDetails.value;
    const positionNode=el.matches("[role='listitem']")?el:el.closest("[role='listitem']");
    const positionValue=Number(positionNode&&positionNode.getAttribute("aria-posinset"));
    const setSizeValue=Number(positionNode&&positionNode.getAttribute("aria-setsize"));
    const rowRect=el.getBoundingClientRect();
    const threadId = id || (urlKey ? urlKey.slice(3) : "");
    const base = id ? "id:" + id : urlKey;
    return { el, title, href, urlKey, threadId, base, hasUrl:!!href, hasId:!!id, identityStatus,
      identitySource:id ? idDetails.name : (urlKey ? "href:mtid" : (identityStatus === "query-only" ? "q-only" : "unknown")),
      position:Number.isInteger(positionValue)&&positionValue>0?positionValue:null,
      setSize:Number.isInteger(setSizeValue)&&setSizeValue>0?setSizeValue:null,
      rowHeight:Number.isFinite(rowRect.height)&&rowRect.height>0?rowRect.height:null,
      key:base };
  }

  function scanHistory() {
    const heading = findRecentLabel();
    if (!heading) return null;
    const found = findHistoryRegion(heading);
    const candidates = getHistoryRowCandidates(found.region, heading).map(describeRow);
    const visibleRows = candidates.filter((row) => row.key && isStableChatKey(row.key));
    const unclassifiedRows = candidates.filter((row) => !row.key || !isStableChatKey(row.key));
    const ambiguousCount = unclassifiedRows.filter((row) => row.identityStatus !== "query-only").length;
    const queryOnlyCount = unclassifiedRows.filter((row) => row.identityStatus === "query-only").length;
    const merged = new Map();
    const snapshot = found.scroller && completedSnapshots.get(found.scroller);
    if (snapshot) snapshot.rows.forEach((row) => merged.set(row.key, row));
    visibleRows.forEach((row) => merged.set(row.key, row));
    return { heading, region:found.region, scroller:found.scroller, rows:Array.from(merged.values()),
      unclassifiedRows, unclassifiedCount:Math.max(snapshot ? snapshot.unclassifiedCount : 0,ambiguousCount),
      excludedSearchCount:Math.max(snapshot ? snapshot.excludedSearchCount : 0,queryOnlyCount),
      complete:!found.scroller || !!snapshot };
  }

  function renameKeyInFolders(folders, from, to) {
    (folders || []).forEach((folder) => {
      folder.chat_urls = Array.from(new Set((folder.chat_urls || []).map((k) => (k === from ? to : k))));
      renameKeyInFolders(folder.children || [], from, to);
    });
  }

  function applyScan(scan) {
    const now=Date.now();
    const entries=state.chats;
    const rows=Array.isArray(scan.rows)?scan.rows:[];
    const scanKeys=new Set(rows.map(row=>row.key));
    const observationId=scan.observationId||("scan-"+(++reconciliationObservationSerial));
    let changed=false;

    rows.forEach((row,index)=>{
      if (!isStableChatKey(row.key)) return;
      let item=entries[row.key];
      if (!item) {
        const candidates=Object.keys(entries).filter(key=>key!==row.key&&isStableChatKey(key));
        const matchingThread=candidates.filter(key=>
          (entries[key].threadId&&entries[key].threadId===row.threadId)||
          toStableThreadKey(entries[key].url||key)===row.key
        );
        const oldKey=matchingThread.length===1?matchingThread[0]:null;
        if (oldKey) {
          item=entries[oldKey];
          delete entries[oldKey];
          entries[row.key]=item;
          mutateFolderTree((folders) => {
            renameKeyInFolders(folders,oldKey,row.key);
            return true;
          }).catch(reportFolderMutationFailure);
        } else {
          item={
            title:row.title,text:"",textTruncated:false,updatedAt:now,url:row.href,
            threadId:row.threadId||"",order:index,missing:false,missingPending:false,
            missingScanCount:0,missingSince:0,missingLastObservationId:"",googleMissingAt:0,
            userMessageCount:null,countSource:"unknown",classification:"unknown"
          };
          entries[row.key]=item;
        }
        changed=true;
      }

      const rowChanged=item.title!==row.title||item.order!==index||
        (row.href&&item.url!==row.href)||(row.threadId&&item.threadId!==row.threadId);
      const wasMissing=item.missing||item.missingPending;
      if (rowChanged||wasMissing) {
        item.updatedAt=now;
        changed=true;
      }
      item.title=row.title;
      item.order=index;
      item.missing=false;
      item.missingPending=false;
      item.missingScanCount=0;
      item.missingSince=0;
      item.missingLastObservationId="";
      item.googleMissingAt=0;
      if (row.href) item.url=row.href;
      if (row.threadId) item.threadId=row.threadId;
    });

    const canConfirmAbsence=!!(scan.complete&&rows.length>0&&scan.unclassifiedCount===0);
    if (canConfirmAbsence) {
      Object.keys(entries).forEach(key=>{
        if (!isStableChatKey(key)||scanKeys.has(key)) return;
        const item=entries[key];
        if (item.missing) return;
        if (!item.missingPending) {
          item.missingPending=true;
          item.missingScanCount=1;
          item.missingSince=now;
          item.missingLastObservationId=observationId;
          item.updatedAt=now;
          changed=true;
          return;
        }
        if (item.missingLastObservationId===observationId) return;
        item.missingLastObservationId=observationId;
        item.missingScanCount=Math.max(1,Number(item.missingScanCount)||1)+1;
        if (item.missingScanCount>=2&&now-(Number(item.missingSince)||now)>=2200) {
          // Google controls visibility. Keep local text and folder bindings as a hidden recovery archive.
          item.missing=true;
          item.missingPending=false;
          item.googleMissingAt=now;
          item.updatedAt=now;
          changed=true;
        }
      });
    } else {
      // Partial, empty or ambiguous scans cancel only pending deletion; confirmed archive entries
      // stay hidden until the exact stable ID returns in a complete Google snapshot.
      Object.keys(entries).forEach(key=>{
        const item=entries[key];
        if (!isStableChatKey(key)||!item.missingPending) return;
        item.missingPending=false;
        item.missingScanCount=0;
        item.missingSince=0;
        item.missingLastObservationId="";
        item.updatedAt=now;
        changed=true;
      });
    }
    scheduleMissingConfirmationScan();
    return changed;
  }

  function findNativeRow(key) {
    if (!isStableChatKey(key)) return null;
    const live = lastScan && lastScan.rows.find((row) => row.key === key && row.el && row.el.isConnected);
    if (live) return live.el;
    const fresh = scanHistory();
    if (!fresh) return null;
    const match = fresh.rows.find((row) => row.key === key && row.el && row.el.isConnected);
    return match ? match.el : null;
  }

  function clickNative(row) {
    if (!row) return;
    const target = row.matches("button,a,[role='button'],[role='link']")
      ? row
      : row.querySelector("button[data-thread-id],button[data-session-thread-id],button[data-conversation-id],button[data-chat-id],button[data-session-id],button[data-mtid],a[href],button,[role='button'],[role='link']");
    const clickable = target || row;
    const anchor = clickable.matches("a[href]") ? clickable : clickable.querySelector("a[href]");
    if (anchor) { anchor.click(); return; }
    ["pointerdown","mousedown","pointerup","mouseup","click"].forEach((type) => {
      clickable.dispatchEvent(new MouseEvent(type,{bubbles:true,cancelable:true,view:window,button:0}));
    });
  }

  function handleNativeRowClick(event) {
    const target=event.target&&event.target.nodeType===1?event.target:event.target&&event.target.parentElement;
    const identityNode=target&&target.closest("[data-thread-id],[data-session-thread-id],[data-conversation-id],[data-chat-id],[data-session-id],[data-mtid]");
    if (!identityNode||!region||!region.contains(identityNode)||(host&&host.contains(target))) return;
    const row=identityNode.closest("[role='listitem']")||identityNode;
    const item=describeRow(row);
    if (!item.key||!isStableChatKey(item.key)) return;
    pendingCurrentKey=item.key;
    pendingCurrentHref=(identityNode.closest("a[href]")||row.closest("a[href]")||{}).href||location.href;
    pendingCurrentFingerprint=getPageFingerprint();
    currentKey=item.key;
    lastCaptureDebug="native-history-click:"+item.key;
    render();
    scheduleCapture();
  }

  function openChat(key) {
    const item=state.chats[key]||{};
    const row=findNativeRow(key);
    pendingCurrentKey=key;
    const anchor=row&&(row.matches("a[href]")?row:row.querySelector("a[href]"));
    pendingCurrentHref=(anchor&&anchor.href)||location.href;
    pendingCurrentFingerprint=getPageFingerprint();
    currentKey=key;
    render();
    if (row) { clickNative(row); return; }
    if (item.url) { location.assign(item.url); return; }
    showPageToast("Этого диалога сейчас нет в истории Google. Раскройте список «Недавнее» и повторите.");
  }

  function detectBackground(el) {
    for (let node = el; node && node.nodeType === 1; node = node.parentElement) {
      const m = /rgba?\(([^)]+)\)/.exec(window.getComputedStyle(node).backgroundColor || "");
      if (!m) continue;
      const p = m[1].split(/[ ,\/]+/).filter(Boolean).map(Number);
      if (p.length >= 3 && (p.length < 4 || p[3] >= 0.9)) {
        const lum = (0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]) / 255;
        return { css: "rgb(" + p[0] + "," + p[1] + "," + p[2] + ")", dark: lum < 0.45 };
      }
    }
    return null;
  }

  function ensureInterface() {
    if (!host) createInterface();
    if (!host.isConnected) (document.body || document.documentElement).appendChild(host);
    ensureLauncher();
  }

  function ensureLauncher() {
    if (launcher && launcher.isConnected) return;
    launcher = document.createElement("button");
    launcher.id = "gsaco-launcher";
    launcher.type = "button";
    launcher.textContent = "☷";
    launcher.title = "Открыть AI Chat Organizer";
    launcher.setAttribute("aria-label","Открыть AI Chat Organizer");
    launcher.style.cssText = "position:fixed;left:8px;top:50%;transform:translateY(-50%);z-index:2147483001;width:40px;height:40px;border:1px solid #8ab4f8;border-radius:12px;background:#1a73e8;color:#fff;box-shadow:0 3px 14px #0007;font:20px Arial,sans-serif;cursor:pointer;";
    launcher.addEventListener("click",() => {
      if (activePriming) {
        const p=primingProgress||{};
        showPageToast("Список Google ещё загружается: найдено "+(p.rows?p.rows.size:0)+
          (p.expectedCount?" из "+p.expectedCount:"")+" строк. Панель откроется автоматически после завершения.");
        return;
      }
      if (!canReplaceNativeHistory(lastScan)) {
        showPageToast("Пока нельзя безопасно заменить список Google: не все строки истории распознаны. Родная история оставлена открытой.");
        return;
      }
      setOpen(true);
    });
    document.documentElement.appendChild(launcher);
  }

  function syncLauncher(scan = lastScan) {
    if (!launcher || !launcher.isConnected) return;
    const hostVisible = !!(host && host.isConnected && host.style.display !== "none");
    const show = !!activePriming || !uiPrefs.open || !hostVisible;
    launcher.style.display = show ? "block" : "none";
    const blocked = !!activePriming || !canReplaceNativeHistory(scan);
    launcher.setAttribute("aria-disabled",blocked?"true":"false");
    launcher.style.opacity = blocked ? "0.58" : "1";
    launcher.style.cursor = "pointer";
    launcher.textContent = activePriming ? "…" : "☷";
    launcher.title = activePriming
      ? "Список Google загружается; нажмите, чтобы увидеть состояние"
      : blocked ? "Список ещё не готов к безопасному замещению" : "Открыть AI Chat Organizer";
  }

  function canReplaceNativeHistory(scan) {
    return !!(scan && scan.complete && scan.rows.length > 0 && scan.unclassifiedCount === 0);
  }

  function positionHost() {
    if (!host || !ui || !region || !region.isConnected) {
      syncLauncher(lastScan);
      return false;
    }
    if (!canReplaceNativeHistory(lastScan) || !uiPrefs.open) {
      host.style.display = "none";
      ui.panel.hidden = true;
      ui.bar.hidden = true;
      syncLauncher(lastScan);
      return false;
    }
    const r = region.getBoundingClientRect();
    if (r.width < 150 || r.height < 100 || r.width > 460 || r.left > 360) {
      host.style.display = "none";
      syncLauncher(lastScan);
      return false;
    }
    host.style.display = "block";
    host.style.left = Math.round(r.left) + "px";
    host.style.width = Math.round(r.width) + "px";
    host.style.top = Math.round(r.top) + "px";
    host.style.height = Math.round(r.height) + "px";
    const bg = detectBackground(region);
    const dark = bg ? bg.dark : !!(window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches);
    ui.wrap.classList.toggle("dark",dark);
    host.style.background = bg ? bg.css : "transparent";
    ui.panel.hidden = false;
    ui.bar.hidden = true;
    syncLauncher(lastScan);
    return true;
  }

  function setNativeHidden(hide) {
    const target = hide && region && region.isConnected ? region : null;
    if (nativeHidden && nativeHidden.el !== target) {
      const saved = nativeHidden;
      if (saved.el.isConnected) {
        if (saved.value) saved.el.style.setProperty("visibility", saved.value, saved.priority);
        else saved.el.style.removeProperty("visibility");
      }
      nativeHidden = null;
    }
    if (target && !nativeHidden) {
      nativeHidden = { el: target, value: target.style.getPropertyValue("visibility"), priority: target.style.getPropertyPriority("visibility") };
      target.style.setProperty("visibility", "hidden", "important");
    }
  }

  function setOpen(value) {
    if (value && (activePriming || !canReplaceNativeHistory(lastScan))) {
      showPageToast(activePriming
        ? "Подождите завершения загрузки истории Google — органайзер откроется сам."
        : "Список ещё не готов к безопасному замещению. Google history оставлена открытой.");
      syncLauncher(lastScan);
      return;
    }
    uiPrefs.open = !!value;
    saveUiPrefs();
    const positioned = positionHost();
    setNativeHidden(uiPrefs.open && canReplaceNativeHistory(lastScan) && positioned);
    syncLauncher(lastScan);
  }

  function teardown() {
    setNativeHidden(false);
    if (host) host.remove();
    if (launcher) launcher.style.display = "none";
    host = null; shadow = null; ui = null; region = null; lastScan = null;
  }

  function finishPriming(scroller,progress,stable) {
    const originalBehavior=progress.initialScrollBehavior||"";
    const restoreScroll=()=>{
      if (!scroller.isConnected) return;
      const maxTop=Math.max(0,(Number(scroller.scrollHeight)||0)-(Number(scroller.clientHeight)||1));
      scroller.style.scrollBehavior="auto";
      scroller.scrollTop=Math.min(progress.initialScrollTop,maxTop);
    };
    // Restoring scroll can replace virtualized rows. Let MutationObserver consume
    // those expected DOM changes before publishing the completed full-history snapshot.
    window.setTimeout(()=>{
      if (!scroller.isConnected) {
        primedScrollers.delete(scroller);
        activePriming=null;
        primingProgress=null;
        syncLauncher(lastScan);
        scheduleScan();
        return;
      }
      restoreScroll();
      scroller.style.scrollBehavior=originalBehavior;
      window.setTimeout(()=>{
        if (stable && scroller.isConnected) completedSnapshots.set(scroller,{
          rows:Array.from(progress.rows.values()),
          unclassifiedCount:progress.hasUnclassified?1:0,
          excludedSearchCount:progress.excludedSearchCount||0
        });
        else primedScrollers.delete(scroller);
        if (typeof window.__GSACO_TEST__ === "object") {
          window.__GSACO_TEST__.lastPrimingSummary={
            stable:stable&&scroller.isConnected,steps:progress.steps,rows:progress.rows.size,
            expectedCount:progress.expectedCount,initialCandidateCount:progress.initialCandidateCount,
            stableSteps:progress.stableSteps
          };
        }
        activePriming=null;
        primingProgress=null;
        syncLauncher(lastScan);
        scheduleScan();
      },0);
    },0);
  }

  function getHistoryPrimingStepLimit(progress,scroller,heading) {
    const clientHeight=Math.max(1,Number(scroller.clientHeight)||640);
    const stepSize=Math.max(180,Math.floor(clientHeight*0.9));
    const maxTop=Math.max(0,(Number(scroller.scrollHeight)||0)-clientHeight);
    const geometrySteps=Math.ceil(maxTop/stepSize)+20;
    const visibleCandidates=Math.max(1,Number(progress.initialCandidateCount)||
      getHistoryRowCandidates(scroller,heading).length);
    const expectedRowsPerStep=Math.max(1,Math.floor(visibleCandidates*0.7));
    const expectedSteps=progress.expectedCount>0
      ? Math.ceil(progress.expectedCount/expectedRowsPerStep)+20
      : 0;
    return Math.min(MAX_HISTORY_PRIMING_STEPS,
      Math.max(DEFAULT_HISTORY_PRIMING_STEPS,geometrySteps,expectedSteps));
  }

  function stepPriming(scroller,heading,progress) {
    if (!scroller.isConnected) { finishPriming(scroller,progress,false); return; }
    const clientHeight = Math.max(1,Number(scroller.clientHeight)||640);
    const maxTop = Math.max(0,(Number(scroller.scrollHeight)||0)-clientHeight);
    const currentTop = Math.max(0,Number(scroller.scrollTop)||0);
    const stepSize = Math.max(180,Math.floor(clientHeight*0.9));
    const nextTop = Math.min(maxTop,currentTop+stepSize);
    if (nextTop>currentTop+1) {
      scroller.style.scrollBehavior = "auto";
      scroller.scrollTop = nextTop;
    }
    progress.steps += 1;
    progress.expectedCount = Math.max(progress.expectedCount||0,getExpectedHistoryRowCount(scroller));
    if (primingProgress) primingProgress.steps = progress.steps;
    syncLauncher(lastScan);
    window.setTimeout(() => {
      if (!scroller.isConnected) { finishPriming(scroller,progress,false); return; }
      const candidates = getHistoryRowCandidates(scroller,heading);
      let discovered = 0;
      candidates.forEach(el => {
        const row = describeRow(el);
        if (row.key && isStableChatKey(row.key)) {
          if (!progress.rows.has(row.key)) discovered += 1;
          progress.rows.set(row.key,row);
        } else if (row.identityStatus === "query-only") progress.excludedSearchCount = 1;
        else progress.hasUnclassified = true;
      });
      const height = Number(scroller.scrollHeight)||0;
      const actualTop = Math.max(0,Number(scroller.scrollTop)||0);
      const actualMaxTop = Math.max(0,height-(Number(scroller.clientHeight)||clientHeight));
      const atBottom = actualTop >= actualMaxTop-2;
      const busy = Array.from(scroller.querySelectorAll('[aria-busy="true"],[role="progressbar"],[data-loading="true"]')).some(el => {
        const rect=el.getBoundingClientRect(),style=window.getComputedStyle(el);
        return rect.width>0 && rect.height>0 && style.display!=="none" && style.visibility!=="hidden";
      });
      if (discovered>0 || height!==progress.previousScrollHeight || busy || !atBottom) progress.stableSteps=0;
      else progress.stableSteps+=1;
      progress.previousScrollHeight=height;
      progress.expectedCount=Math.max(progress.expectedCount||0,getExpectedHistoryRowCount(scroller));
      const countReached = progress.expectedCount>0 && progress.rows.size>=progress.expectedCount;
      if (countReached || progress.stableSteps>=4) finishPriming(scroller,progress,true);
      else if (progress.steps>=getHistoryPrimingStepLimit(progress,scroller,heading)) finishPriming(scroller,progress,false);
      else stepPriming(scroller,heading,progress);
    },primingWaitOverride===null?busyWait(scroller,progress):primingWaitOverride);
  }

  function busyWait(scroller,progress) {
    const busy = !!scroller.querySelector('[aria-busy="true"],[role="progressbar"],[data-loading="true"]');
    if (busy) return 360;
    return progress.stableSteps>0 ? 220 : 180;
  }

  function getExpectedHistoryRowCount(root) {
    if (!root) return 0;
    const nodes = [root,...Array.from(root.querySelectorAll("[aria-setsize]"))];
    const sizes = nodes.map(node => Number(node.getAttribute && node.getAttribute("aria-setsize")))
      .filter(value => Number.isInteger(value) && value>0 && value<=MAX_IMPORT_ITEMS);
    return sizes.length ? Math.max(...sizes) : 0;
  }

  function startPriming(scan) {
    if (typeof window.__GSACO_TEST__ === "object" && window.__GSACO_TEST__.skipPriming) return;
    const scroller = scan.scroller;
    if (!scroller || primedScrollers.has(scroller) || completedSnapshots.has(scroller) || activePriming) return;
    primedScrollers.add(scroller);
    activePriming = scroller;
    const rows = new Map();
    scan.rows.forEach(row => rows.set(row.key,row));
    primingProgress = { steps:0, rows, expectedCount:getExpectedHistoryRowCount(scroller) };
    const progress = {
      initialScrollTop:scroller.scrollTop, initialScrollBehavior:scroller.style.scrollBehavior, rows, hasUnclassified:scan.unclassifiedCount>0,
      excludedSearchCount:scan.excludedSearchCount||0,
      previousScrollHeight:Number(scroller.scrollHeight)||0,
      stableSteps:0, steps:0, expectedCount:getExpectedHistoryRowCount(scroller),
      initialCandidateCount:getHistoryRowCandidates(scroller,scan.heading).length
    };
    primingProgress = progress;
    syncLauncher(scan);
    stepPriming(scroller,scan.heading,progress);
  }

  function saveUiPrefs() {
    const value = {};
    value[UI_KEY] = { open: uiPrefs.open, diagHidden: uiPrefs.diagHidden, diagVersion: VERSION, messageFilter: uiPrefs.messageFilter };
    storageQueue = storageQueue.then(() => storageSet(value)).catch(() => {});
  }

  function removeDetectionDiagnostic() {
    if (diagnosticHost) diagnosticHost.remove();
    diagnosticHost = null;
    diagnosticInfo = null;
  }

  function isOwnNode(node) {
    return !!node && ((diagnosticHost && (node === diagnosticHost || diagnosticHost.contains(node))) ||
      (host && (node === host || host.contains(node))));
  }

  function isOwnMutation(mutation) {
    if (isOwnNode(mutation.target)) return true;
    if (mutation.type === "childList") {
      const nodes = [...mutation.addedNodes, ...mutation.removedNodes];
      return nodes.length > 0 && nodes.every(isOwnNode);
    }
    return false;
  }

  function describeNode(el) {
    const r = el.getBoundingClientRect();
    const cs = window.getComputedStyle(el);
    const attrs = Array.from(el.attributes).map((a) => a.name).filter((n) => n !== "class" && n !== "style").slice(0, 12).join(",");
    const role = el.getAttribute("role");
    return el.tagName.toLowerCase() + (role ? "[role=" + role + "]" : "") + " attrs=" + attrs +
      " w=" + Math.round(r.width) + " h=" + Math.round(r.height) + " cursor=" + cs.cursor +
      " overflowY=" + cs.overflowY + " textLen=" + cleanText(el.textContent).length;
  }

  // Anonymised outline (no titles, no query values) to send back for debugging.
  function safeHrefSummary(el) {
    const anchor = el && (el.matches("a[href]") ? el : el.querySelector("a[href]"));
    if (!anchor) return "href=none";
    try { const url=new URL(anchor.getAttribute("href"),location.href); const params=Array.from(new Set(Array.from(url.searchParams.keys()))).sort();
      return "href="+url.pathname+(params.length?"?params="+params.join(","):"");
    } catch (_error) { return "href=unreadable"; }
  }
  function dataAttributeNames(el) {
    const nodes=[el].concat(Array.from(el.querySelectorAll("*")).slice(0,40));
    return Array.from(new Set(nodes.flatMap(node=>Array.from(node.attributes||[]).map(a=>a.name).filter(n=>n.startsWith("data-"))))).slice(0,24);
  }

  function buildSnapshot(scan) {
    const lines=["--- DOM snapshot (v"+VERSION+") ---"];
    if (scan) {
      lines.push("Цепочка предков заголовка:");
      let node=scan.heading;
      for(let i=0;i<9&&node&&node!==document.body;i+=1,node=node.parentElement)lines.push("  "+describeNode(node));
      lines.push("Подтверждённые строки: "+scan.rows.length+" · неоднозначные: "+scan.unclassifiedCount+" · поисковые записи без mtid исключены: "+(scan.excludedSearchCount||0));
      scan.rows.slice(0,8).forEach((row,index)=>lines.push("Строка "+(index+1)+": "+describeNode(row.el)+" identity="+row.identitySource+" · "+safeHrefSummary(row.el)));
      const unresolved=getUnclassifiedRows(scan.region,scan.heading);
      lines.push("Неопознанные строки (значения атрибутов и текст скрыты): "+unresolved.length);
      unresolved.slice(0,12).forEach((row,index)=>lines.push("  ?#"+(index+1)+" "+describeNode(row.el)+" type="+row.identityStatus+" data-attrs="+(dataAttributeNames(row.el).join(",")||"none")+" · "+safeHrefSummary(row.el)));
      lines.push("Ожидаемое число строк по aria-setsize: "+(getExpectedHistoryRowCount(scan.scroller)||"не объявлено"));
      lines.push("Полный обход истории завершён: "+(scan.complete?"да":"нет"));
    }
    const main=currentConversationRoot();
    if (main) {
      lines.push("Структура открытой сессии (без текста):");
      const messages=Array.from(main.querySelectorAll(USER_MESSAGE_SELECTOR+",[data-message-author-role],[data-message-author],[data-role],[data-message-type],[data-author],model-response,response-container")).slice(0,80);
      lines.push("Найдено узлов с признаками сообщения/роли: "+messages.length);
      lines.push("Имена data-* атрибутов в main: "+(dataAttributeNames(main).join(",")||"none"));
      messages.forEach((el,index)=>{
        const role=el.getAttribute("data-message-author-role")||el.getAttribute("data-message-author")||el.getAttribute("data-role")||el.getAttribute("data-message-type")||el.getAttribute("data-author")||el.tagName.toLowerCase();
        lines.push("  #"+(index+1)+" role="+role+" "+describeNode(el)+" data-attrs="+(dataAttributeNames(el).join(",")||"none"));
      });
      const stats=countUserTurns(main);
      lines.push("Реплик пользователя: "+(stats.count===null?"не определено":stats.count)+" · источник: "+stats.source);
    } else lines.push("Открытая сессия: main не найден");
    const identity=currentThreadDetails();
    lines.push("ID текущей сессии: "+(identity.id?identity.source+" (значение скрыто)":identity.source)+" · candidates="+identity.candidateCount);
    lines.push("Временная ветка: "+(isTemporaryThread()?"да":"нет/не обнаружена"));
    const url=new URL(location.href);
    lines.push("Параметры URL текущей страницы: "+Array.from(new Set(Array.from(url.searchParams.keys()))).sort().join(","));
    lines.push("mtid в URL: "+(url.searchParams.has("mtid")?"есть (значение скрыто)":"нет"));
    return lines.join("\n");
  }

  function buildDiagnosticText(scan) {
    const rows=scan?scan.rows:[];
    const keys=getAllChatUrls();
    const oneTurn=keys.filter(key=>state.chats[key].userMessageCount===1).length;
    const multiTurn=keys.filter(key=>Number.isInteger(state.chats[key].userMessageCount)&&state.chats[key].userMessageCount>=2).length;
    const unknownCount=keys.filter(key=>!Number.isInteger(state.chats[key].userMessageCount)).length;
    const unverified=Object.keys(state.chats).filter(key=>!isStableChatKey(key)).length;
    const identity=currentThreadDetails();
    const lines=[
      "Версия "+VERSION+" · скрипт ЗАГРУЖЕН",
      "Страница: "+location.pathname+" · "+location.hostname+" · AI-страница: "+(isCurrentAiPage()?"да":"нет"),
      "Ширина viewport: "+Math.round(Math.max(document.documentElement.clientWidth,window.innerWidth||0))+" CSS px"
    ];
    if (scan) {
      const hr=scan.heading.getBoundingClientRect(),rr=scan.region.getBoundingClientRect();
      lines.push("Заголовок истории: НАЙДЕН x="+Math.round(hr.left)+" y="+Math.round(hr.top));
      lines.push("Область истории: "+scan.region.tagName.toLowerCase()+" x="+Math.round(rr.left)+" w="+Math.round(rr.width)+
        " h="+Math.round(rr.height)+(scan.scroller?" · прокрутка "+scan.scroller.scrollHeight+"/"+scan.scroller.clientHeight:" · без прокрутки"));
      lines.push("Диалоги в Google DOM: "+rows.length+" · неизвестные строки: "+scan.unclassifiedCount+
        " · q-only исключено: "+(scan.excludedSearchCount||0));
      lines.push("aria-setsize: "+(getExpectedHistoryRowCount(scan.scroller)||"не объявлено"));
      lines.push("Список загружен полностью: "+(scan.complete?"да":"нет")+(activePriming?" · загружается "+(primingProgress&&primingProgress.rows?primingProgress.rows.size:0)+" строк":""));
    } else lines.push("Заголовок истории: НЕ НАЙДЕН");
    const stats=currentMessageStats();
    lines.push("Текущий ID: "+(identity.id?"распознан":"не распознан")+" · источник: "+identity.source+" · кандидатов: "+identity.candidateCount);
    lines.push("Текущая запись органайзера: "+(resolveCurrentKey()||"не определена"));
    lines.push("Последний захват: "+lastCaptureDebug);
    lines.push("Реплик пользователя: "+(stats.count===null?"не определено":stats.count)+" · источник: "+stats.source);
    lines.push("Временная ветка: "+(isTemporaryThread()?"да":"нет/не обнаружена"));
    lines.push("В локальной базе: "+keys.length+" · 1 реплика: "+oneTurn+" · 2+: "+multiTurn+" · не рассчитано: "+unknownCount);
    lines.push("Скрыто неподтверждённых локальных записей: "+unverified);
    lines.push("Органайзер: "+(host&&host.isConnected&&host.style.display!=="none"?"открыт":uiPrefs.open?"ожидает готовности":"свёрнут")+
      " · родной список скрыт: "+(nativeHidden?"да":"нет"));
    return lines.join("\n");
  }

  function copyText(text, button) {
    const done = (ok) => { button.textContent = ok ? "Скопировано" : "Выделите текст"; window.setTimeout(() => { button.textContent = button.dataset.label; }, 1500); };
    (navigator.clipboard ? navigator.clipboard.writeText(text) : Promise.reject(new Error("no clipboard"))).then(() => done(true), () => {
      const temp = document.createElement("textarea");
      temp.value = text;
      temp.style.cssText = "position:fixed;left:-10000px;top:0";
      document.body.appendChild(temp);
      temp.select();
      const ok = document.execCommand("copy");
      temp.remove();
      done(ok);
    });
  }

  function updateDetectionDiagnostic(scan) {
    if (!isGoogleHost(location.hostname) || location.pathname!=="/search" || uiPrefs.diagHidden) {
      removeDetectionDiagnostic();
      return;
    }
    if (!diagnosticHost || !diagnosticHost.isConnected) {
      diagnosticHost=document.createElement("div");
      diagnosticHost.id="gsaco-detection-diagnostic";
      diagnosticHost.style.cssText="position:fixed;top:76px;right:12px;z-index:2147483647;width:min(410px,calc(100vw - 24px));max-height:44vh;box-sizing:border-box;pointer-events:auto;";
      const root=diagnosticHost.attachShadow({mode:"open"});
      const style=document.createElement("style");
      style.textContent=":host{all:initial;pointer-events:auto}section{font:12px/1.4 Arial,sans-serif;background:#202124;color:#e8eaed;border:1px solid #8ab4f8;border-radius:9px;box-shadow:0 3px 16px #0008;padding:10px;max-height:44vh;overflow:auto}header{display:flex;align-items:center;justify-content:space-between;gap:8px;margin-bottom:7px}strong{color:#8ab4f8;font-size:12px}button{font:11px Arial,sans-serif;color:#e8eaed;background:#3c4043;border:1px solid #5f6368;border-radius:5px;padding:4px 7px;cursor:pointer}button:hover{background:#4b5055}pre{white-space:pre-wrap;overflow-wrap:anywhere;margin:0;font:11px/1.45 Consolas,monospace;user-select:text}";
      const panel=document.createElement("section"),header=document.createElement("header"),title=document.createElement("strong"),actions=document.createElement("div");
      title.textContent="AI Chat Organizer — диагностика";
      actions.style.cssText="display:flex;gap:5px;flex-wrap:wrap";
      const makeButton=(label,handler)=>{
        const b=document.createElement("button");b.type="button";b.textContent=label;b.dataset.label=label;b.addEventListener("click",()=>handler(b));return b;
      };
      actions.append(
        makeButton("Копировать",b=>copyText(diagnosticInfo?diagnosticInfo.textContent:"",b)),
        makeButton("Снимок DOM",b=>copyText((diagnosticInfo?diagnosticInfo.textContent:"")+"\n\n"+diagnosticSnapshot(),b)),
        makeButton("Захватить чат",()=>{captureCurrentPage();showPageToast("Текущая сессия повторно обработана. Смотрите источник ID и счётчик в диагностике.");}),
        makeButton("×",()=>{uiPrefs.diagHidden=true;saveUiPrefs();removeDetectionDiagnostic();})
      );
      header.append(title,actions);
      diagnosticInfo=document.createElement("pre");
      panel.append(header,diagnosticInfo);
      root.append(style,panel);
      document.documentElement.appendChild(diagnosticHost);
    }
    diagnosticSnapshot=()=>buildSnapshot(lastScan);
    const text=buildDiagnosticText(scan);
    if (diagnosticInfo.textContent!==text) diagnosticInfo.textContent=text;
  }

  function pageTitle() {
    return (document.title || "").replace(/\s*-\s*Google (Search|Поиск)\s*$/i, "").trim();
  }

  function currentThreadDetails() {
    const urlId = extractThreadIdFromUrl(location.href);
    if (urlId) return { id:urlId, source:"url-mtid", candidateCount:1 };
    const root = currentConversationRoot();
    const selector = "[data-session-thread-id],[data-thread-id],[data-conversation-id],[data-chat-id],[data-session-id],[data-mtid]";
    const candidates = Array.from(root.querySelectorAll(selector)).filter(node =>
      !node.closest("nav,[role='navigation'],aside,#google-search-ai-chat-organizer,[role='menu']")
    ).map(node => {
      const details=attributeIdDetails(node);
      return details.value ? { id:details.value, source:details.name, node } : null;
    }).filter(Boolean);
    const active = candidates.filter(item => {
      for (let node=item.node; node && root.contains(node); node=node.parentElement) {
        const current=(node.getAttribute("aria-current")||"").toLowerCase();
        if (current==="page" || current==="true" || node.getAttribute("aria-selected")==="true" ||
            node.getAttribute("data-selected")==="true" || node.getAttribute("data-active")==="true") return true;
        if (node===root) break;
      }
      return false;
    });
    const uniqueActive=Array.from(new Set(active.map(item=>item.id)));
    if (uniqueActive.length===1) return { id:uniqueActive[0],source:"active-dom-"+active[0].source,candidateCount:active.length };
    const unique=Array.from(new Set(candidates.map(item=>item.id)));
    if (unique.length===1 && candidates.length>0) return { id:unique[0],source:"content-dom-"+candidates[0].source,candidateCount:candidates.length };
    return { id:"",source:unique.length>1?"ambiguous-dom":"not-found",candidateCount:candidates.length };
  }

  function currentThreadId() {
    return currentThreadDetails().id;
  }

  function isCurrentRow(el) {
    const nodes=[el,...Array.from(el.querySelectorAll("[aria-current],[aria-selected],[data-selected],[data-active]"))];
    const active=nodes.some(node => {
      const current=(node.getAttribute("aria-current")||"").toLowerCase();
      return current==="page" || current==="true" || node.getAttribute("aria-selected")==="true" ||
        node.getAttribute("data-selected")==="true" || node.getAttribute("data-active")==="true";
    });
    if (active) return true;
    const row=describeRow(el);
    const currentId=currentThreadId();
    if (currentId && row.threadId===currentId) return true;
    const anchor=el.matches("a[href]")?el:el.querySelector("a[href]");
    return !!(anchor && toStableThreadKey(anchor.href) && toStableThreadKey(anchor.href)===toStableThreadKey(location.href));
  }

  function resolveCurrentKey() {
    if (isTemporaryThread()) return null;

    // A native-row click is a temporary identity hint, not proof that the new
    // transcript has loaded. If the route still reports a different old ID,
    // wait for the content to change before using the clicked row's ID.
    if (pendingCurrentKey && pendingCurrentHref===location.href) {
      const currentDetails=currentThreadDetails();
      if (currentDetails.id && "id:"+currentDetails.id!==pendingCurrentKey) {
        const fingerprint=getPageFingerprint();
        if (!pendingCurrentFingerprint || fingerprint===pendingCurrentFingerprint || !hasConversationEvidence()) return null;
        return pendingCurrentKey;
      }
    }

    const threadId=currentThreadId();
    if (threadId) {
      const byThread=Object.keys(state.chats).find(key=>isStableChatKey(key)&&state.chats[key].threadId===threadId);
      pendingCurrentKey=byThread||"id:"+threadId;
      pendingCurrentHref=location.href;
      pendingCurrentFingerprint="";
      return pendingCurrentKey;
    }
    if (lastScan) {
      const activeRows=lastScan.rows.filter(item=>isCurrentRow(item.el));
      if (activeRows.length===1) {
        pendingCurrentKey=activeRows[0].key;
        pendingCurrentHref=location.href;
        pendingCurrentFingerprint="";
        return pendingCurrentKey;
      }
    }
    if (pendingCurrentKey) {
      if (pendingCurrentHref && pendingCurrentHref!==location.href) {
        // A SPA route change without a new stable identity invalidates the old click hint.
        pendingCurrentKey=null;
        pendingCurrentHref="";
        pendingCurrentFingerprint="";
        return null;
      }
      const fingerprint=getPageFingerprint();
      if (!pendingCurrentFingerprint || fingerprint===pendingCurrentFingerprint || !hasConversationEvidence()) return null;
      return pendingCurrentKey;
    }
    const urlKey=toStableThreadKey(location.href);
    return urlKey||null;
  }

  function extractPageTextDetails() {
    const source=currentConversationRoot();
    if (!source) return {text:"",truncated:false};
    const clone=source.cloneNode(true);
    clone.querySelectorAll("#google-search-ai-chat-organizer,script,style,noscript,nav,header,footer,[role='navigation']").forEach(node=>node.remove());
    const raw=String(clone.innerText||clone.textContent||"").replace(/\u00a0/g," ");
    const normalized=raw.split("\n").map(line=>line.replace(/[ \t]+/g," ").trim()).filter(Boolean).join("\n");
    return {text:normalized.slice(0,MAX_INDEX_TEXT),truncated:normalized.length>MAX_INDEX_TEXT};
  }

  function extractPageText() {
    return extractPageTextDetails().text;
  }

  function scheduleCapture() {
    if (captureTimer) window.clearTimeout(captureTimer);
    captureTimer = window.setTimeout(captureCurrentPage, 1200);
  }

  async function captureCurrentPage() {
    if (!isCurrentAiPage()) { lastCaptureDebug="skipped:not-ai-page"; updateDetectionDiagnostic(lastScan); return {ok:false,reason:"not-ai-page"}; }
    if (isTemporaryThread()) { lastCaptureDebug="skipped:temporary-thread"; updateDetectionDiagnostic(lastScan); return {ok:false,reason:"temporary-thread"}; }
    const key=resolveCurrentKey();
    if (importJob && importJob.status==="running" && importJob.currentKey &&
        !isImportTargetLoaded(importJob.currentKey)) {
      lastCaptureDebug="import-waiting-for-target:"+importJob.currentKey;
      updateDetectionDiagnostic(lastScan);
      return {ok:false,reason:"import-waiting-for-target"};
    }
    if (!key||!isStableChatKey(key)) {
      lastCaptureDebug="skipped:no-stable-current-key";
      updateDetectionDiagnostic(lastScan);
      return {ok:false,reason:"no-stable-current-key"};
    }
    const root=currentConversationRoot();
    const extracted=extractPageTextDetails();
    const text=extracted.text;
    const stats=countUserTurns(root);
    const detectedThreadId=currentThreadId();
    const previous=state.chats[key]||{
      title:pageTitle()||titleForUrl(key),text:"",textTruncated:false,updatedAt:0,url:"",
      threadId:"",order:null,missing:false,userMessageCount:null,
      countSource:"unknown",classification:"unknown"
    };
    const threadId=detectedThreadId && ("id:"+detectedThreadId===key || previous.threadId===detectedThreadId) ? detectedThreadId : "";
    const currentUrlKey=toStableThreadKey(location.href);
    const previousUrlKey=toStableThreadKey(previous.url);
    const safeUrl=currentUrlKey===key?location.href:(previousUrlKey===key?previous.url:(previousUrlKey?"":previous.url));
    const nextCount=Number.isInteger(stats.count)?stats.count:previous.userMessageCount;
    const nextClassification=nextCount===null?"unknown":(nextCount>=2?"multi-turn":"single-turn");
    const textChanged=text.length>=40&&text!==previous.text;
    const nextTruncated=text.length>=40?extracted.truncated:!!previous.textTruncated;
    const truncationChanged=nextTruncated!==!!previous.textTruncated;
    const countChanged=nextCount!==previous.userMessageCount||
      (Number.isInteger(stats.count)&&stats.source!==previous.countSource);
    lastCaptureDebug="key="+key+" · root="+(root?root.tagName.toLowerCase():"none")+
      " · markers="+stats.count+"/"+stats.source+" · textLength="+text.length+
      (nextTruncated?" · truncated":"")+
      " · previous="+previous.userMessageCount+"/"+previous.countSource;
    if (!textChanged&&!countChanged&&!truncationChanged&&(!threadId||previous.threadId===threadId)) {
      lastCaptureDebug+=" · unchanged";
      updateDetectionDiagnostic(lastScan);
      return {ok:true,unchanged:true,key};
    }
    state.chats[key]=Object.assign({},previous,{
      text:textChanged?text:previous.text,
      textTruncated:nextTruncated,
      updatedAt:textChanged||countChanged||truncationChanged?Date.now():previous.updatedAt,
      threadId:threadId||previous.threadId,
      url:safeUrl,
      userMessageCount:nextCount,
      countSource:Number.isInteger(stats.count)?stats.source:previous.countSource,
      classification:nextClassification
    });
    lastCaptureDebug+=" · saved="+nextCount+"/"+state.chats[key].countSource;
    currentKey=key;
    render();
    const saved=await persist();
    if (!saved) {
      lastCaptureDebug+=" · storage-error";
      updateDetectionDiagnostic(lastScan);
      return {ok:false,reason:"storage-error",key};
    }
    updateDetectionDiagnostic(lastScan);
    return {ok:true,saved:true,key,textLength:text.length,textTruncated:nextTruncated};
  }

  function scanForChats() {
    scanTimer = null;
    // The content script is injected on Google /search for MV3 routing, but the
    // organizer itself belongs only to AI Mode. Never mount over ordinary Search,
    // even when its sidebar happens to contain a generic "Recent" heading.
    if (!isCurrentAiPage()) {
      if (host || nativeHidden) teardown();
      removeDetectionDiagnostic();
      return;
    }
    let changed = false;
    const scan = scanHistory();
    if (!scan) {
      missCount += 1;
      if (missCount >= 3) teardown();
    } else {
      missCount = 0;
      scan.observationId="reconcile-"+(++reconciliationObservationSerial);
      lastScan = scan;
      region = scan.region;
      ensureInterface();
      if (applyScan(scan)) changed = true;
      if (!activePriming && (scan.rows.length > 0 || scan.unclassifiedCount > 0)) startPriming(scan);
      const positioned = positionHost();
      setNativeHidden(uiPrefs.open && canReplaceNativeHistory(scan) && positioned);
    }
    updateDetectionDiagnostic(scan);
    syncLauncher(scan);
    if (isCurrentAiPage()) {
      const key = resolveCurrentKey();
      if (key !== currentKey) { currentKey = key; changed = true; }
      // Do an immediate light capture after every completed scan. The debounce remains
      // for streaming mutations, but a quiet/SPA page transition must not depend on it.
      captureCurrentPage();
      scheduleCapture();
    }
    if (changed) { persist(); render(); }
    else if (ui && !ui.tree.childElementCount) render();
  }

  function scheduleScan() {
    if (scanTimer) window.clearTimeout(scanTimer);
    scanTimer = window.setTimeout(scanForChats, 180);
  }

  function mutationTouchesHistory(mutation) {
    if(!lastScan||!lastScan.region)return false;
    const region=lastScan.region;
    const target=mutation.target&&(mutation.target.nodeType===1?mutation.target:mutation.target.parentElement);
    if(target&&(target===region||region.contains(target)))return true;
    const nodes=mutation.type==="childList"?[...mutation.addedNodes,...mutation.removedNodes]:[];
    return nodes.some(node=>node.nodeType===1&&(region.contains(node)||node.contains(region)));
  }
  function invalidateHistorySnapshot(mutations) {
    if(!lastScan||!lastScan.scroller||!mutations.some(mutationTouchesHistory))return;
    completedSnapshots.delete(lastScan.scroller);
    primedScrollers.delete(lastScan.scroller);
  }

  async function init() {
    try { await loadState(); }
    catch (error) { console.warn("[GSACO] Could not load local data:", error); state.folders = []; state.chats = {}; }
    setupStorageSync();
    scanForChats();
    if (importJob && importJob.status==="running") scheduleHistoryImportStep(1800);
    if (document.documentElement) {
      observer = new MutationObserver((mutations) => {
        if (mutations.every(isOwnMutation)) return;
        // Streaming answer text mutates constantly; it cannot change the sidebar, so only re-index it.
        if (lastScan && mutations.every((m) => isOwnMutation(m) || (m.target.closest && m.target.closest("main,[role='main']")))) {
          if (isCurrentAiPage()) scheduleCapture();
          return;
        }
        invalidateHistorySnapshot(mutations);
        scheduleScan();
      });
      observer.observe(document.documentElement, { childList: true, subtree: true, attributes: true, attributeFilter: ["href","data-session-thread-id","data-thread-id","data-conversation-id","data-chat-id","data-session-id","data-mtid"] });
    }
    document.addEventListener("click",handleNativeRowClick,true);
    window.addEventListener("popstate", scheduleScan);
    window.addEventListener("hashchange", scheduleScan);
    window.addEventListener("pageshow", scheduleScan);
    window.addEventListener("focus",()=>{scheduleScan();if(document.visibilityState==="visible")scheduleCapture();});
    document.addEventListener("visibilitychange",()=>{if(document.visibilityState==="visible"){scheduleScan();scheduleCapture();}});
    window.addEventListener("resize", positionHost);
    window.setInterval(positionHost, 400);      // sidebar collapse/expand animations
    window.setInterval(scheduleScan, 2500);     // class-only changes are not observed
    window.setTimeout(scheduleScan, 900);
  }

  if (typeof window.__GSACO_TEST__ === "object") {
    Object.assign(window.__GSACO_TEST__, {
      state: state, uiPrefs: uiPrefs, scanForChats: scanForChats, scanHistory: scanHistory, toKey: toKey, buildSnapshot: buildSnapshot,
      getHost: () => host, getNativeHidden: () => nativeHidden, loaded: init(),
      mutateFolderTree:mutateFolderTree,
      countUserTurns: countUserTurns, toStableThreadKey: toStableThreadKey,
      isStableChatKey: isStableChatKey, currentMessageStats: currentMessageStats,
      getAllChatUrls: getAllChatUrls, assignChat: assignChat, captureCurrentPage: captureCurrentPage, applyScan: applyScan, render: render,
      currentThreadId: currentThreadId, currentThreadDetails: currentThreadDetails, resolveCurrentKey: resolveCurrentKey, isTemporaryThread: isTemporaryThread, getLastCaptureDebug: () => lastCaptureDebug,
      exportChat: exportChat, toggleDiagnostics: toggleDiagnostics, getLauncher: () => launcher, getPageToast: () => pageToast, getCurrentKey: () => currentKey,
      buildDataBackup: buildDataBackup, parseDataBackup: parseDataBackup, restoreDataBackup: restoreDataBackup,
      saveDataBackup: saveDataBackup, chooseDataBackupFile: chooseDataBackupFile,
      startHistoryImport:startHistoryImport,pauseHistoryImport:pauseHistoryImport,
      resumeHistoryImport:resumeHistoryImport,retryFailedHistoryImport:retryFailedHistoryImport,
      getImportProgress:getImportProgress,getImportJob:()=>importJob,
      setImportScanForTest:(scan)=>{lastScan=scan;region=scan&&scan.region||region;},
      setImportJobForTest:(job)=>{importGeneration+=1;importJob=normalizeImportJob(job);renderImportControls();},
      getPageFingerprint:getPageFingerprint,hasUnsentDraft:hasUnsentDraft,
      stepHistoryImport:stepHistoryImport,completeCurrentImportItem:completeCurrentImportItem,
      isImportTargetLoaded:isImportTargetLoaded,scrollToImportRow:scrollToImportRow,normalizeImportJob:normalizeImportJob,
      pauseRestoredImportJob:pauseRestoredImportJob,
      handleExternalStorageChanges:handleExternalStorageChanges,
      setImportPrimingForTest:()=>{activePriming=null;},
      setPrimingWaitForTest:(value)=>{primingWaitOverride=Number.isFinite(value)?Math.max(0,value):null;},
      setImportStepWaitForTest:(value)=>{importStepWaitOverride=Number.isFinite(value)?Math.max(0,value):null;},
      flushStorageForTest:()=>storageQueue,
      findNativeRow:findNativeRow,
      startHistoryImport:startHistoryImport,pauseHistoryImport:pauseHistoryImport,
      resumeHistoryImport:resumeHistoryImport,retryFailedHistoryImport:retryFailedHistoryImport,
      getImportProgress:getImportProgress,getImportJob:()=>importJob,
      setImportScanForTest:(scan)=>{lastScan=scan;region=scan&&scan.region||region;},
      hasUnsentDraft:hasUnsentDraft,stepHistoryImport:stepHistoryImport,
      isImportTargetLoaded:isImportTargetLoaded,scrollToImportRow:scrollToImportRow,normalizeImportJob:normalizeImportJob
    });
  } else {
    init();
  }
})();
