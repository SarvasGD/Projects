// DOM fixtures for Google AI Mode thread identity, user-turn counting and data safety.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { JSDOM } = require("jsdom");
const CODE = fs.readFileSync(process.argv[2] || path.join(__dirname, "../content.js"), "utf8");
const MANIFEST = JSON.parse(fs.readFileSync(path.join(__dirname, "../manifest.json"), "utf8"));
const PACKAGE = JSON.parse(fs.readFileSync(path.join(__dirname, "../package.json"), "utf8"));
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

const PATCH = [
  'Element.prototype.getBoundingClientRect = function () {',
  ' const a = (this.getAttribute && this.getAttribute("data-rect") || "0,0,0,0").split(",").map(Number);',
  ' return { left:a[0], top:a[1], width:a[2], height:a[3], right:a[0]+a[2], bottom:a[1]+a[3], x:a[0], y:a[1] };',
  '};',
  'Object.defineProperty(HTMLElement.prototype, "scrollHeight", { get() { return Number(this.getAttribute("data-sh") || 0); }, configurable:true });',
  'Object.defineProperty(HTMLElement.prototype, "clientHeight", { get() { return Number(this.getAttribute("data-ch") || 0); }, configurable:true });'
].join("\n");

function esc(value) {
  return String(value).replace(/[&<>"']/g, (c) => ({ "&":"&amp;", "<":"&lt;", ">":"&gt;", '"':"&quot;", "'":"&#39;" })[c]);
}
function makeRows(kind, titles, y0 = 214) {
  return titles.map((title, i) => {
    const rect = 'data-rect="8,' + (y0 + i * 40) + ',241,40"';
    const text = esc(title);
    if (kind === "thread") return "<button " + rect + ' data-thread-id="thread-' + i + '"><span>' + text + "</span></button>";
    if (kind === "session") return "<button " + rect + ' data-session-thread-id="session-' + i + '"><span>' + text + "</span></button>";
    if (kind === "hash") return '<a ' + rect + ' href="/search?udm=50#thread=hash-' + i + '">' + text + "</a>";
    if (kind === "tid") return '<a ' + rect + ' href="/search?tid=tid-' + i + '">' + text + "</a>";
    if (kind === "thread-param") return '<a ' + rect + ' href="/search?thread=thread-' + i + '">' + text + "</a>";
    if (kind === "mtid") return '<a ' + rect + ' href="/search?q=x&udm=50&mtid=mtid-' + i + '">' + text + "</a>";
    if (kind === "q") return '<a ' + rect + ' href="/search?q=' + encodeURIComponent(title) + '&udm=50">' + text + "</a>";
    return "<div " + rect + ' role="button" tabindex="0">' + text + "</div>";
  }).join("");
}
function pageHtml(kind, titles, expectedCount) {
  const setSize = Number.isInteger(expectedCount) && expectedCount > 0
    ? ' aria-setsize="' + expectedCount + '"' : "";
  return '<main data-rect="300,80,900,700">Google AI Mode content</main><nav data-rect="0,0,261,995">' +
    '<a data-rect="-9999,0,1,1" href="/search?q=x&udm=50#settings">Skip to settings</a>' +
    '<a data-rect="8,64,241,40" href="/">Новый чат</a>' +
    '<div role="button" data-rect="8,110,241,40">Поиск цепочек</div>' +
    '<div id="scroller" style="overflow-y:auto" data-rect="8,166,241,780" data-sh="2300" data-ch="780"' + setSize + '>' +
    '<div id="history-inner" data-rect="8,166,241,8572"><button role="button" data-rect="9,166,240,40">Недавнее</button>' +
    makeRows(kind, titles) + "</div></div></nav>";
}
async function boot(opts = {}) {
  const kind = opts.kind || "thread";
  const titles = opts.titles || [];
  const saved = opts.storageStore || structuredClone(opts.stored || {});
  const storageBus = opts.storageBus || { listeners: [] };
  const dom = new JSDOM("<!doctype html><body>" + pageHtml(kind, titles, opts.expectedCount) + "</body>", {
    url: opts.url || "https://www.google.com/search?udm=50&q=test",
    runScripts: "outside-only", pretendToBeVisual: true
  });
  const w = dom.window;
  let storageSetHandler=null;
  const defaultLockManager = {
    request:(_name,_options,callback)=>Promise.resolve().then(callback)
  };
  Object.defineProperty(w.navigator,"locks",{
    value:opts.lockManager||defaultLockManager, configurable:true
  });
  w.chrome = { runtime:{}, storage:{ local:{
    get:(keys,cb)=>{ const o={}; [].concat(keys).forEach(k=>{if(k in saved)o[k]=structuredClone(saved[k]);}); cb(o); },
    set:(v,cb)=>{
      const finish=(error)=>{
        if(!error) {
          const changes={};
          Object.keys(v).forEach(key=>{
            changes[key]={oldValue:Object.prototype.hasOwnProperty.call(saved,key)?structuredClone(saved[key]):undefined,newValue:structuredClone(v[key])};
          });
          Object.assign(saved,structuredClone(v));
          for (const listener of storageBus.listeners.slice()) listener(changes,"local");
        }
        if(error) w.chrome.runtime.lastError={message:String(error)};
        if(cb) cb();
        if(error) delete w.chrome.runtime.lastError;
      };
      if(storageSetHandler) storageSetHandler(v,finish);
      else finish(null);
    }
  }, onChanged:{
    addListener:(listener)=>storageBus.listeners.push(listener),
    removeListener:(listener)=>{const index=storageBus.listeners.indexOf(listener);if(index>=0)storageBus.listeners.splice(index,1);}
  } } };
  w.eval(PATCH);
  w.__GSACO_TEST__ = { skipPriming: !!opts.skipPriming };
  w.eval(CODE);
  await w.__GSACO_TEST__.loaded;
  return { w, T:w.__GSACO_TEST__, saved, setStorageSetHandler:(handler)=>{storageSetHandler=handler;}, dispatchStorageChanges:(changes,area="local")=>storageBus.listeners.slice().forEach(listener=>listener(changes,area)) };
}
const tests=[];
function test(name, fn){tests.push([name,fn]);}

test("imports rows by explicit thread ID", async()=>{
  const {T}=await boot({titles:["Первый","Второй"]});
  assert.deepEqual(Array.from(T.scanHistory().rows, r => r.key),["id:thread-0","id:thread-1"]);
  assert.equal(Object.keys(T.state.chats).filter(T.isStableChatKey).length,2);
});
test("supports explicit data IDs and Google mtid URLs, including short IDs", async()=>{
  assert.equal((await boot({kind:"session",titles:["Session record"]})).T.scanHistory().rows[0].key,"id:session-0");
  assert.equal((await boot({kind:"mtid",titles:["Mtid record"]})).T.scanHistory().rows[0].key,"id:mtid-0");
  const {T}=await boot();
  assert.equal(T.toStableThreadKey("https://www.google.com/search?mtid=123"),"id:123");
  assert.equal(T.isStableChatKey("id:123"),true);
});
test("q-only, unsupported URL aliases and generic clickable rows are never treated as conversations", async()=>{
  for (const kind of ["q","div","hash","tid","thread-param"]) {
    const {T}=await boot({kind,titles:["Одиночный запрос","Ещё один запрос"]});
    assert.equal(T.scanHistory().rows.length,0,kind+" must not become a conversation");
    assert.equal(Object.keys(T.state.chats).filter(T.isStableChatKey).length,0);
    assert.equal(T.getNativeHidden(),null);
  }
  const {T}=await boot();
  assert.equal(T.toStableThreadKey("https://www.google.com/?mtid=123"),null);
  assert.equal(T.toStableThreadKey("https://example.com/search?mtid=123"),null);
});
test("counts explicit user message roles and excludes assistant messages", async()=>{
  const {w,T}=await boot();
  w.document.querySelector("main").innerHTML=[
    '<div data-message-author-role="user">U1</div>',
    '<div data-message-author-role="assistant">A1</div>',
    '<div data-message-author-role="user">U2</div>',
    '<div data-message-author-role="assistant">A2</div>'
  ].join("");
  const result=T.countUserTurns(w.document.querySelector("main")); assert.equal(result.count,2); assert.equal(result.source,"dom-role");
});
test("counts You said markers and does not count AI replies", async()=>{
  const {w,T}=await boot();
  w.document.querySelector("main").textContent=[
    "AI Mode Conversation:","You said: first","AI Mode reply for first","answer",
    "You said: second","AI Mode reply for second","answer"
  ].join("\n");
  const result=T.countUserTurns(w.document.querySelector("main")); assert.equal(result.count,2); assert.equal(result.source,"conversation-markers");
});
test("counts Google user-query and data-message-type markers",async()=>{
  const {w,T}=await boot();
  const main=w.document.querySelector("main");
  main.innerHTML=[
    '<user-query>First user question</user-query>',
    '<model-response>First answer</model-response>',
    '<div data-message-type="user">Second user question</div>',
    '<div data-message-type="assistant">Second answer</div>'
  ].join("");
  const result=T.countUserTurns(main);
  assert.equal(result.count,2);
  assert.equal(result.source,"google-user-query");
});
test("You said markers without an AI Mode conversation header remain unknown",async()=>{
  const {w,T}=await boot();
  const main=w.document.querySelector("main");
  main.textContent="Search result page\nYou said: a search query\nAI answer excerpt";
  const result=T.countUserTurns(main);
  assert.equal(result.count,null);
  assert.equal(result.source,"unknown");
});
test("one-turn, multi-turn and unknown states are distinct", async()=>{
  const {w,T}=await boot();
  const main=w.document.querySelector("main");
  main.textContent="AI Mode Conversation:\nYou said: one\nAI Mode reply for one\nanswer";
  assert.equal(T.countUserTurns(main).count,1);
  main.textContent="AI Mode Conversation:\nYou said: one\nAI Mode reply for one\nanswer\nYou said: two\nAI Mode reply for two\nanswer";
  assert.equal(T.countUserTurns(main).count,2);
  main.textContent="Query and answer with no conversation markers";
  assert.equal(T.countUserTurns(main).count,null);
});
test("message-count filter separates one, multi and unknown",async()=>{
  const {T}=await boot({titles:["Single","Multi","Unknown"]});
  T.state.chats["id:thread-0"].userMessageCount=1;
  T.state.chats["id:thread-1"].userMessageCount=3;
  T.state.chats["id:thread-2"].userMessageCount=null;
  T.uiPrefs.messageFilter="single"; T.render();
  assert.deepEqual([...T.getHost().shadowRoot.querySelectorAll(".chat-link")].map(n=>n.textContent),["Single"]);
  T.uiPrefs.messageFilter="multi"; T.render();
  assert.deepEqual([...T.getHost().shadowRoot.querySelectorAll(".chat-link")].map(n=>n.textContent),["Multi"]);
  T.uiPrefs.messageFilter="unknown"; T.render();
  assert.deepEqual([...T.getHost().shadowRoot.querySelectorAll(".chat-link")].map(n=>n.textContent),["Unknown"]);
});
test("filter control persists selection",async()=>{
  const {w,T,saved}=await boot({titles:["One"]});
  const control=T.getHost().shadowRoot.querySelector("select[aria-label='Фильтр по количеству реплик пользователя']");
  assert.ok(control);
  control.value="multi";
  control.dispatchEvent(new w.Event("change",{bubbles:true}));
  await sleep(0);
  assert.equal(saved.google_ai_ui.messageFilter,"multi");
});
test("overlay hides native history only after full stable-ID scan",async()=>{
  const {w,T}=await boot({titles:["One","Two"]});
  T.scanForChats();
  assert.equal(T.getNativeHidden(),null);
  await sleep(2800);
  T.scanForChats();
  assert.ok(T.getNativeHidden());
  assert.equal(w.document.getElementById("scroller").style.getPropertyValue("visibility"),"hidden");
  T.uiPrefs.open=false; T.scanForChats();
  assert.equal(w.document.getElementById("scroller").style.getPropertyValue("visibility"),"");
});
test("organizer overlay stays hidden when Google rows are unclassified",async()=>{
  const {T}=await boot({kind:"q",titles:["Only q row"]});
  T.scanForChats();
  assert.equal(T.getNativeHidden(),null);
  assert.equal(T.getHost().style.display,"none");
});
test("partial scans with known q-only rows never mark stable local chats as deleted",async()=>{
  const oldUrl="https://www.google.com/search?mtid=thread-old";
  const stored={
    google_ai_chats:{"id:thread-old":{title:"Old chat",threadId:"thread-old",url:oldUrl,missing:false}},
    google_ai_folders:[]
  };
  const {T}=await boot({kind:"q",titles:["A one-shot query"],stored});
  const scan=T.scanHistory();
  assert.equal(scan.unclassifiedCount,0);
  assert.equal(scan.complete,false);
  assert.equal(scan.excludedSearchCount,1);
  T.applyScan(scan);
  assert.equal(T.state.chats["id:thread-old"].missing,false);
});
test("lazy loading accumulates identities across virtualized history pages",async()=>{
  const {w,T}=await boot({titles:["Chat 0","Chat 1"]});
  const scroller=w.document.getElementById("scroller"),inner=w.document.getElementById("history-inner");
  let top=0,batchIndex=1;
  const batches=[["Chat 0","Chat 1"],["Chat 2","Chat 3"],["Chat 4","Chat 5"],["Chat 6","Chat 7"],["Chat 8","Chat 9"],["Chat 10","Chat 11"]];
  Object.defineProperty(scroller,"scrollHeight",{get(){return 6000;},configurable:true});
  Object.defineProperty(scroller,"clientHeight",{get(){return 1200;},configurable:true});
  Object.defineProperty(scroller,"scrollTop",{get(){return top;},set(value){
    top=value;
    if(batchIndex>=batches.length)return;
    inner.querySelectorAll("button[data-thread-id]").forEach(node=>node.remove());
    const batch=batches[batchIndex++];
    batch.forEach((title,index)=>{
      const id=Number(title.match(/\d+/)[0]);
      inner.insertAdjacentHTML("beforeend",'<button data-thread-id="thread-'+id+'" data-rect="8,'+(214+index*40)+',241,40">'+title+"</button>");
    });
  },configurable:true});
  T.scanForChats();
  await sleep(4200);
  const scan=T.scanHistory();
  assert.equal(scan.complete,true);
  assert.equal(scan.rows.length,12);
  assert.equal(new Set(scan.rows.map(row=>row.key)).size,12);
});
test("legacy title-only data is retained but hidden from the organizer",async()=>{
  const stored={
    google_ai_chats:{"t:old search":{title:"Old search",text:"Keep this indexed text",updatedAt:1}},
    google_ai_folders:[{id:"f",name:"Legacy",color:"#4285F4",children:[],chat_urls:["t:old search"]}]
  };
  const {T}=await boot({titles:["Stable chat"],stored});
  T.render();
  assert.ok(T.state.chats["t:old search"]);
  assert.equal(T.state.chats["t:old search"].text,"Keep this indexed text");
  assert.equal([...T.getHost().shadowRoot.querySelectorAll(".chat-link")].some(n=>n.textContent==="Old search"),false);
});
test("migration maps legacy URL to matching stable ID and preserves folder/index",async()=>{
  const oldUrl="https://www.google.com/search?q=shared&udm=50&mtid=thread-0&ei=one";
  const stored={
    google_ai_chats:{[oldUrl]:{title:"Old title",text:"Indexed content",updatedAt:1,url:oldUrl,threadId:"thread-0"}},
    google_ai_folders:[{id:"f",name:"Work",color:"#4285F4",children:[],chat_urls:[oldUrl]}]
  };
  const {T}=await boot({titles:["Renamed title"],stored});
  await sleep(20);
  assert.ok(T.state.chats["id:thread-0"]);
  assert.equal(T.state.chats["id:thread-0"].text,"Indexed content");
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),["id:thread-0"]);
});
test("same title never rebinds legacy data to a new thread",async()=>{
  const stored={
    google_ai_chats:{"t:same title":{title:"Same title",text:"Legacy index",updatedAt:1}},
    google_ai_folders:[{id:"f",name:"Legacy",color:"#4285F4",children:[],chat_urls:["t:same title"]}]
  };
  const {T}=await boot({titles:["Same title"],stored});
  assert.ok(T.state.chats["t:same title"]);
  assert.ok(T.state.chats["id:thread-0"]);
  assert.equal(T.state.chats["id:thread-0"].text,"");
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),["t:same title"]);
});
test("uses Google role=listitem title and clicks its nested data-thread-id button",async()=>{
  const {w,T}=await boot();
  const inner=w.document.getElementById("history-inner");
  const fullTitle="Полный заголовок диалога из живой истории Google AI";
  inner.insertAdjacentHTML("beforeend",
    '<div role="listitem" aria-posinset="1" aria-setsize="1" data-rect="8,214,241,40">'+
      '<div role="presentation">'+fullTitle+'</div>\n'+
      '<button id="google-thread-button-77" data-thread-id="thread-77" aria-label="Короткая подпись кнопки" data-rect="8,214,235,40">Открыть</button>'+
    '</div>');
  let clicked=0;
  inner.querySelector("button[data-thread-id='thread-77']").addEventListener("click",()=>clicked++);
  T.scanForChats();
  const scan=T.scanHistory();
  assert.equal(scan.rows.length,1);
  assert.equal(scan.rows[0].el.getAttribute("role"),"listitem");
  assert.equal(scan.rows[0].title,fullTitle);
  const link=T.getHost().shadowRoot.querySelector(".chat-link");
  assert.ok(link);
  link.dispatchEvent(new w.MouseEvent("click",{bubbles:true,cancelable:true,button:0}));
  assert.equal(clicked,1);
});

test("organizer click proxies to exact native row by ID",async()=>{
  const {w,T}=await boot({titles:["First chat","Second chat"]});
  let first=0,second=0;
  const native=w.document.querySelectorAll("#history-inner button[data-thread-id]");
  native[0].addEventListener("click",()=>first++);
  native[1].addEventListener("click",()=>second++);
  T.scanForChats();
  const link=[...T.getHost().shadowRoot.querySelectorAll(".chat-link")].find(n=>n.textContent==="Second chat");
  link.dispatchEvent(new w.MouseEvent("click",{bubbles:true,cancelable:true,button:0}));
  assert.equal(first,0); assert.equal(second,1);
});
test("folder assignment rejects unverified title keys",async()=>{
  const folder={id:"f",name:"Folder",color:"#4285F4",children:[],chat_urls:[]};
  const {T,saved}=await boot({titles:["Stable chat"],stored:{google_ai_folders:[folder]}});
  await T.assignChat("t:some title",T.state.folders[0]);
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),[]);
  const assigned=await T.assignChat("id:thread-0",T.state.folders[0]);
  assert.equal(assigned,true,"valid folder assignment should persist; state="+JSON.stringify(T.state.folders)+" saved="+JSON.stringify(saved.google_ai_folders));
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),["id:thread-0"]);
});
test("DOM snapshot reports role count without exposing conversation text",async()=>{
  const {w,T}=await boot({titles:["Sensitive title"]});
  w.document.querySelector("main").innerHTML=[
    '<div data-message-author-role="user">VERY PRIVATE USER MESSAGE</div>',
    '<div data-message-author-role="assistant">PRIVATE AI ANSWER</div>',
    '<div data-message-author-role="user">ANOTHER PRIVATE USER MESSAGE</div>'
  ].join("");
  const snapshot=T.buildSnapshot(T.scanHistory());
  assert.ok(snapshot.includes("Реплик пользователя: 2"));
  assert.ok(snapshot.includes("data-message-author-role"));
  assert.ok(!snapshot.includes("VERY PRIVATE") && !snapshot.includes("PRIVATE AI ANSWER"));
});

test("known q-only search rows do not block a confirmed conversation overlay",async()=>{
  const {w,T}=await boot({titles:["Confirmed AI thread"]});
  const inner=w.document.getElementById("history-inner");
  inner.insertAdjacentHTML("beforeend",'<a href="/search?q=one&udm=50" data-rect="8,260,241,40">Single search request</a>');
  T.scanForChats();
  const scan=T.scanHistory();
  assert.equal(scan.rows.length,1);
  assert.equal(scan.unclassifiedCount,0);
  assert.ok(scan.excludedSearchCount>=1);
});

test("q-only DOM snapshot exposes safe row metadata but no query text or values",async()=>{
  const secret="PRIVATE-SEARCH-PHRASE-927";
  const {T}=await boot({kind:"q",titles:[secret]});
  const snapshot=T.buildSnapshot(T.scanHistory());
  assert.ok(snapshot.includes("Неопознанные строки"));
  assert.ok(snapshot.includes("params=q,udm"));
  assert.ok(snapshot.includes("data-attrs="));
  assert.ok(!snapshot.includes(secret));
});

test("current session ID ignores thread IDs in history navigation and reads the conversation root",async()=>{
  const {w,T}=await boot({titles:["Sidebar first","Sidebar second"],url:"https://www.google.com/search?udm=50&q=active"});
  const main=w.document.querySelector("main");
  main.innerHTML='<section><div data-thread-id="conversation-991"></div></section>';
  assert.equal(T.currentThreadId(),"conversation-991");
  assert.equal(T.currentThreadDetails().source,"content-dom-data-thread-id");
});
test("mtid URL identity takes precedence over unrelated DOM IDs",async()=>{
  const {w,T}=await boot({url:"https://www.google.com/search?udm=50&mtid=current-33"});
  w.document.querySelector("main").innerHTML='<div data-thread-id="some-other-id"></div>';
  assert.equal(T.currentThreadId(),"current-33");
  assert.equal(T.currentThreadDetails().source,"url-mtid");
});
test("current chat is not guessed from the first sidebar row",async()=>{
  const {T}=await boot({titles:["First","Second"]});
  assert.equal(T.resolveCurrentKey(),null);
});
test("clicking a native history row makes that exact chat current only after its transcript changes",async()=>{
  const {w,T}=await boot({titles:["First","Second"]});
  const second=w.document.querySelector('[data-thread-id="thread-1"]');
  second.dispatchEvent(new w.MouseEvent("click",{bubbles:true,cancelable:true}));
  assert.equal(T.resolveCurrentKey(),null,"click alone must not relabel the old transcript");
  w.document.querySelector("main").textContent="The opened second conversation now has its own newly loaded transcript body.";
  assert.equal(T.resolveCurrentKey(),"id:thread-1");
});

test("current session resolves identity from the live Google data-thread-id marker",async()=>{
  const {w,T}=await boot();
  const main=w.document.querySelector("main");
  main.innerHTML=[
    '<div data-thread-id="thread-77"></div>',
    '<div data-message-author-role="user">First question</div>',
    '<div data-message-author-role="assistant">First answer</div>',
    '<div data-message-author-role="user">Follow-up question</div>',
    '<div data-message-author-role="assistant">Second answer</div>'
  ].join("");
  T.captureCurrentPage();
  assert.ok(T.state.chats["id:thread-77"]);
  assert.equal(T.state.chats["id:thread-77"].userMessageCount,2);
});

test("temporary AI Mode threads are not captured into the local archive",async()=>{
  const {w,T}=await boot({titles:["History chat"]});
  const main=w.document.querySelector("main");
  main.innerHTML='<div data-message-author-role="user">Temporary prompt</div><div data-message-author-role="assistant">Temporary answer</div>';
  const marker=w.document.createElement("div");
  marker.setAttribute("data-temporary-thread","true");
  w.document.body.appendChild(marker);
  assert.equal(T.isTemporaryThread(),true);
  T.captureCurrentPage();
  assert.equal(T.state.chats["id:thread-0"].text,"");
});
test("diagnostics are restored after upgrading from an old saved hide setting",async()=>{
  const stored={google_ai_ui:{open:true,diagHidden:true,diagVersion:"0.4.1"}};
  const {w,T}=await boot({titles:["One"],stored});
  assert.equal(T.uiPrefs.diagHidden,false);
  assert.ok(w.document.getElementById("gsaco-detection-diagnostic"));
});
test("diagnostics can be shown again from the organizer header",async()=>{
  const stored={google_ai_ui:{open:true,diagHidden:true,diagVersion:"0.6.1"}};
  const {w,T}=await boot({titles:["One"],stored});
  assert.equal(w.document.getElementById("gsaco-detection-diagnostic"),null);
  T.toggleDiagnostics();
  assert.ok(w.document.getElementById("gsaco-detection-diagnostic"));
});
test("diagnostics are restored after an extension version upgrade",async()=>{
  const stored={google_ai_ui:{open:true,diagHidden:true,diagVersion:"0.6.0"}};
  const {w}=await boot({titles:["One"],stored});
  assert.ok(w.document.getElementById("gsaco-detection-diagnostic"));
});
test("pinned launcher remains available during history preparation and reports why it is blocked",async()=>{
  const {T}=await boot({kind:"q",titles:["Unclassified search"]});
  const button=T.getLauncher();
  assert.ok(button);
  assert.notEqual(button.style.display,"none");
  assert.equal(button.getAttribute("aria-disabled"),"true");
  button.click();
  assert.ok(T.getPageToast());
  assert.match(T.getPageToast().textContent,/безопасно|загружается/i);
});
test("export of an unindexed chat uses a nonmodal notice instead of a blocking alert",async()=>{
  const {w,T}=await boot({titles:["Unindexed chat"]});
  let alerts=0;
  w.alert=()=>{alerts+=1;};
  T.exportChat("id:thread-0");
  assert.equal(alerts,0);
  assert.ok(T.getPageToast());
  assert.match(T.getPageToast().textContent,/индексирован|извлечь/i);
});

test("opening a stable AI Mode session stores its user-turn count",async()=>{
  const url="https://www.google.com/search?udm=50&mtid=thread-77";
  const {w,T,saved}=await boot({titles:["History item"],url});
  const main=w.document.querySelector("main");
  main.innerHTML=[
    '<div data-message-author-role="user">Question one</div>',
    '<div data-message-author-role="assistant">Answer one</div>',
    '<div data-message-author-role="user">Question two</div>',
    '<div data-message-author-role="assistant">Answer two</div>'
  ].join("");
  T.captureCurrentPage();
  assert.equal(T.state.chats["id:thread-77"].userMessageCount,2);
  assert.equal(T.state.chats["id:thread-77"].classification,"multi-turn");
  await sleep(0);
  assert.equal(saved.google_ai_chats["id:thread-77"].userMessageCount,2);
});

test("external Google add and rename reconcile by stable ID without losing folder binding or indexed text",async()=>{
  const {w,T}=await boot({titles:["Original title","Second chat"]});
  const existing=T.state.chats["id:thread-0"];
  existing.text="Previously indexed content remains associated with the stable ID.";
  existing.userMessageCount=2;
  existing.updatedAt=10;
  T.state.folders.push({id:"work",name:"Work",color:"#4285F4",children:[],chat_urls:["id:thread-0"]});

  const row=w.document.querySelector("nav button[data-thread-id='thread-0']");
  row.textContent="Renamed externally in Google";
  const added=w.document.createElement("button");
  added.setAttribute("data-thread-id","thread-external");
  added.setAttribute("data-rect","8,400,241,40");
  added.textContent="New external Google chat";
  w.document.querySelector("#history-inner").appendChild(added);

  const scan=T.scanHistory();
  scan.complete=true;
  scan.unclassifiedCount=0;
  scan.observationId="external-change-1";
  T.applyScan(scan);

  assert.equal(T.state.chats["id:thread-0"].title,"Renamed externally in Google");
  assert.equal(T.state.chats["id:thread-0"].text,"Previously indexed content remains associated with the stable ID.");
  assert.equal(T.state.chats["id:thread-0"].userMessageCount,2);
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),["id:thread-0"]);
  assert.ok(T.state.chats["id:thread-external"],"a new stable-ID row is added automatically");
  assert.equal(T.state.chats["id:thread-external"].title,"New external Google chat");
});
test("confirmed Google deletion hides a chat but keeps its text and folder binding; returning ID restores it",async()=>{
  const {T}=await boot({titles:["Keep","Remove candidate"]});
  T.state.folders.push({id:"f",name:"Folder",color:"#4285F4",children:[],chat_urls:["id:thread-1"]});
  T.state.chats["id:thread-1"].text="Indexed content must survive a transient or confirmed Google deletion.";
  T.state.chats["id:thread-1"].updatedAt=10;

  const scan1=T.scanHistory();
  scan1.complete=true;
  scan1.unclassifiedCount=0;
  scan1.rows=scan1.rows.filter(row=>row.key==="id:thread-0");
  scan1.observationId="snapshot-A";
  T.applyScan(scan1);
  assert.equal(T.state.chats["id:thread-1"].missingPending,true);
  assert.equal(T.state.chats["id:thread-1"].missing,false,"one absence observation must not hide a chat");

  T.state.chats["id:thread-1"].missingSince=Date.now()-2300;
  T.applyScan(Object.assign({},scan1,{observationId:"snapshot-A"}));
  assert.equal(T.state.chats["id:thread-1"].missing,false,"same snapshot is not independent confirmation");

  T.applyScan(Object.assign({},scan1,{observationId:"snapshot-B"}));
  assert.equal(T.state.chats["id:thread-1"].missing,true,"second distinct complete observation confirms the Google-side deletion");
  assert.ok(T.state.chats["id:thread-1"],"local record is retained as a hidden recovery archive");
  assert.equal(T.state.chats["id:thread-1"].text,"Indexed content must survive a transient or confirmed Google deletion.");
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),["id:thread-1"],"folder binding is retained");
  assert.equal(T.getAllChatUrls().includes("id:thread-1"),false,"confirmed Google-deleted chat is hidden from active list");
  assert.ok(T.buildDataBackup().data.google_ai_chats["id:thread-1"],"backup preserves the hidden local record");

  const restored=T.scanHistory();
  restored.complete=true;
  restored.unclassifiedCount=0;
  restored.observationId="snapshot-C";
  T.applyScan(restored);
  assert.equal(T.state.chats["id:thread-1"].missing,false,"same stable ID returning in Google restores the chat");
  assert.equal(T.state.chats["id:thread-1"].missingPending,false);
  assert.deepEqual(Array.from(T.state.folders[0].chat_urls),["id:thread-1"]);
});
test("partial and ambiguous scans cancel pending Google deletion confirmation",async()=>{
  const {T}=await boot({titles:["Keep","Remove candidate"]});
  const full=T.scanHistory();
  full.complete=true;full.unclassifiedCount=0;
  full.rows=full.rows.filter(row=>row.key==="id:thread-0");
  full.observationId="full-1";
  T.applyScan(full);
  assert.equal(T.state.chats["id:thread-1"].missingPending,true);

  T.applyScan({rows:[],complete:false,unclassifiedCount:1,observationId:"partial"});
  assert.equal(T.state.chats["id:thread-1"].missingPending,false);
  assert.equal(T.state.chats["id:thread-1"].missing,false);

  T.applyScan(Object.assign({},full,{observationId:"full-2"}));
  assert.equal(T.state.chats["id:thread-1"].missingPending,true);
  assert.equal(T.state.chats["id:thread-1"].missing,false);
  assert.ok(T.state.chats["id:thread-1"].text!==undefined);
});
test("concurrent folder edits in separate tabs serialize against the latest stored tree",async()=>{
  const storageStore={
    google_ai_folders:[{id:"base",name:"Base",color:"#4285F4",children:[],chat_urls:[]}],
    google_ai_chats:{}
  };
  const storageBus={listeners:[]};
  let lockQueue=Promise.resolve();
  const lockManager={
    request:(_name,_options,callback)=>{
      const next=lockQueue.then(callback);
      lockQueue=next.catch(()=>{});
      return next;
    }
  };
  const a=await boot({storageStore,storageBus,lockManager});
  const b=await boot({storageStore,storageBus,lockManager});
  await Promise.all([
    a.T.mutateFolderTree((folders)=>{folders.push({id:"tab-a",name:"Tab A",color:"#34A853",children:[],chat_urls:[]});return true;}),
    b.T.mutateFolderTree((folders)=>{folders.push({id:"tab-b",name:"Tab B",color:"#FBBC04",children:[],chat_urls:[]});return true;})
  ]);
  const ids=storageStore.google_ai_folders.map(folder=>folder.id).sort();
  assert.deepEqual(ids,["base","tab-a","tab-b"],"last writer must not erase the other tab's folder edit");
  await sleep(20);
  assert.deepEqual(a.T.state.folders.map(folder=>folder.id).sort(),["base","tab-a","tab-b"]);
  assert.deepEqual(b.T.state.folders.map(folder=>folder.id).sort(),["base","tab-a","tab-b"]);
});
test("cross-tab storage changes merge newer chat records and preserve local unsynced stable-ID entries",async()=>{
  const {T,saved}=await boot({titles:["One"]});
  T.state.chats["id:thread-local"]={
    title:"Local tab capture",text:"A locally captured conversation body longer than forty characters.",
    updatedAt:100,threadId:"thread-local",url:"https://www.google.com/search?mtid=thread-local",
    order:null,missing:false,missingPending:false,missingScanCount:0,missingSince:0,
    missingLastObservationId:"",googleMissingAt:0,userMessageCount:2,countSource:"dom-role",classification:"multi-turn"
  };
  const old=structuredClone(saved.google_ai_chats||{});
  const remote=structuredClone(old);
  remote["id:thread-0"]=Object.assign({},remote["id:thread-0"],{
    title:"Updated from another tab",text:"A newer transcript update from another Google tab is persisted.",
    updatedAt:Date.now()+10000,userMessageCount:3
  });
  remote["id:thread-remote"]={
    title:"Chat created in another tab",text:"",updatedAt:201,threadId:"thread-remote",
    url:"https://www.google.com/search?mtid=thread-remote",order:null,missing:false,missingPending:false,
    userMessageCount:null,countSource:"unknown",classification:"unknown"
  };
  saved.google_ai_chats=structuredClone(remote);
  T.handleExternalStorageChanges({google_ai_chats:{oldValue:old,newValue:remote}},"local");
  await sleep(20);
  assert.equal(T.state.chats["id:thread-0"].title,"Updated from another tab");
  assert.equal(T.state.chats["id:thread-0"].userMessageCount,3);
  assert.ok(T.state.chats["id:thread-remote"],"chat created in another tab appears in this tab");
  assert.ok(T.state.chats["id:thread-local"],"a locally newer chat is not lost when another tab writes");
  assert.ok(saved.google_ai_chats["id:thread-local"],"merged chat map is written back to converge all tabs");
});
test("restoring data in another tab uses the data epoch to replace rather than merge stale records",async()=>{
  const {T,saved}=await boot({titles:["Old tab state"]});
  const oldEpoch=saved.google_ai_data_epoch||"";
  const newEpoch="restore-epoch-test";
  saved.google_ai_folders=[{id:"imported",name:"Imported",color:"#34A853",children:[],chat_urls:["id:thread-imported"]}];
  saved.google_ai_chats={"id:thread-imported":{
    title:"Imported after restore",text:"Imported transcript content preserved in replacement state.",
    updatedAt:500,threadId:"thread-imported",url:"https://www.google.com/search?mtid=thread-imported",
    userMessageCount:2,countSource:"dom-role",classification:"multi-turn"
  }};
  saved.google_ai_data_epoch=newEpoch;
  T.handleExternalStorageChanges({google_ai_data_epoch:{oldValue:oldEpoch,newValue:newEpoch}},"local");
  await sleep(20);
  assert.ok(T.state.chats["id:thread-imported"]);
  assert.equal(T.state.chats["id:thread-0"],undefined,"restore epoch replaces stale chats instead of merging them back");
  assert.equal(T.state.folders[0].id,"imported");
});
test("pending current-chat key waits for changed transcript before capture when Google route has no stable ID",async()=>{
  const {w,T}=await boot({titles:["Clicked history row"]});
  const main=w.document.querySelector("main");
  const baseline=main.textContent;
  w.document.querySelector("nav button[data-thread-id='thread-0']").click();

  const before=await T.captureCurrentPage();
  assert.equal(before.reason,"no-stable-current-key","old transcript must not be captured under the newly clicked key");
  assert.equal(T.state.chats["id:thread-0"].text,"");

  main.innerHTML=[
    '<div data-message-author-role="user">A new conversation question after the native row click.</div>',
    '<div data-message-author-role="assistant">A distinct answer belonging to the opened conversation.</div>'
  ].join("");
  assert.notEqual(main.textContent,baseline);
  const after=await T.captureCurrentPage();
  assert.equal(after.key,"id:thread-0");
  assert.equal(T.state.chats["id:thread-0"].userMessageCount,1);
  assert.match(T.state.chats["id:thread-0"].text,/new conversation question/i);
});
test("pending current-chat key is discarded after an unrelated SPA route change without stable identity",async()=>{
  const {w,T}=await boot({titles:["Previously clicked row"]});
  const main=w.document.querySelector("main");
  main.textContent="Previous chat transcript with enough body text to be a valid conversation transcript.";
  w.document.querySelector("nav button[data-thread-id='thread-0']").click();

  w.history.pushState({},"","/search?udm=50&q=unrelated-new-chat");
  main.innerHTML=[
    '<div data-message-author-role="user">A different question from a different conversation.</div>',
    '<div data-message-author-role="assistant">A different answer from that conversation.</div>'
  ].join("");
  const capture=await T.captureCurrentPage();
  assert.equal(capture.reason,"no-stable-current-key");
  assert.equal(T.state.chats["id:thread-0"].text,"","new transcript must never be attached to a stale pending ID");
  assert.match(T.getLastCaptureDebug(),/no-stable-current-key/);
});
test("fresh native-row click overrides a stale route ID only after the new transcript changes",async()=>{
  const {w,T}=await boot({titles:["Next conversation"],url:"https://www.google.com/search?udm=50&mtid=old-route-id"});
  const main=w.document.querySelector("main");
  const oldRecord=T.state.chats["id:old-route-id"]||{
    title:"Old route record",text:"Previously stored body for the old route ID.",threadId:"old-route-id",
    url:"https://www.google.com/search?udm=50&mtid=old-route-id",userMessageCount:1,
    countSource:"dom-role",classification:"single-turn",updatedAt:10
  };
  T.state.chats["id:old-route-id"]=oldRecord;
  oldRecord.text="Previously stored body for the old route ID.";
  main.textContent=oldRecord.text;
  w.document.querySelector("nav button[data-thread-id='thread-0']").click();

  const before=await T.captureCurrentPage();
  assert.equal(before.reason,"no-stable-current-key","do not keep indexing the old URL transcript");
  assert.equal(T.state.chats["id:old-route-id"].text,"Previously stored body for the old route ID.");

  main.innerHTML=[
    '<div data-message-author-role="user">New user prompt from the clicked history row.</div>',
    '<div data-message-author-role="assistant">New assistant response for the clicked history row.</div>'
  ].join("");
  const after=await T.captureCurrentPage();
  assert.equal(after.key,"id:thread-0");
  assert.equal(T.state.chats["id:thread-0"].threadId,"thread-0","stable row ID remains authoritative; stale URL ID must not replace it");
  assert.equal(T.state.chats["id:thread-0"].threadId,"thread-0","record retains the stable ID from the selected Google history row");
  assert.equal(T.state.chats["id:old-route-id"].text,"Previously stored body for the old route ID.");
  assert.equal(T.state.chats["id:thread-0"].userMessageCount,1);
});
test("history importer starts only from a complete stable-ID scan and persists its queue",async()=>{
  const {T,saved}=await boot({titles:["One","Two"]});
  const scan=T.scanHistory();
  scan.complete=true;
  scan.unclassifiedCount=0;
  T.setImportScanForTest(scan);
  const started=await T.startHistoryImport();
  assert.equal(started.started,true);
  assert.equal(started.total,2);
  assert.equal(T.getImportJob().queue.length,2);
  assert.equal(saved.google_ai_import_job.status,"running");
  await T.pauseHistoryImport("manual");
  assert.equal(saved.google_ai_import_job.status,"paused");
  assert.equal(T.getImportJob().cursor,0);
});
test("history importer refuses incomplete and ambiguous history",async()=>{
  const {T}=await boot({titles:["One"]});
  const scan=T.scanHistory();
  scan.complete=true;
  scan.unclassifiedCount=1;
  T.setImportScanForTest(scan);
  const result=await T.startHistoryImport();
  assert.equal(result.started,false);
  assert.equal(result.reason,"history-incomplete");
  assert.equal(T.getImportJob(),null);
});
test("history importer pauses instead of navigating away from an unsent composer draft",async()=>{
  const {w,T}=await boot({titles:["One"]});
  w.document.querySelector("main").innerHTML='<textarea data-rect="330,300,400,40">unfinished message</textarea>';
  assert.equal(T.hasUnsentDraft(),true);
  const scan=T.scanHistory();
  scan.complete=true;
  scan.unclassifiedCount=0;
  T.setImportScanForTest(scan);
  const result=await T.startHistoryImport();
  assert.equal(result.started,false);
  assert.equal(result.reason,"unsent-draft");
  assert.equal(T.getImportJob(),null);
});
test("history importer resumes the saved cursor after a page reload",async()=>{
  const storedJob={
    schemaVersion:1,status:"paused",queue:["id:thread-0","id:thread-1"],cursor:1,
    processed:[{key:"id:thread-0",status:"complete",textLength:100,userMessageCount:2}],
    failed:[],total:2,skipped:0,positions:{"id:thread-0":1,"id:thread-1":2},
    currentKey:"",phase:"idle",attempts:0,captureRetries:0,locateAttempts:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,
    lastError:"",pauseReason:"manual",createdAt:1,updatedAt:2,finishedAt:0,retryRun:0
  };
  const {T,saved}=await boot({titles:["One","Two"],stored:{google_ai_import_job:storedJob}});
  assert.equal(T.getImportJob().cursor,1);
  const resumed=await T.resumeHistoryImport();
  assert.equal(resumed.resumed,true);
  assert.equal(saved.google_ai_import_job.status,"running");
  assert.equal(saved.google_ai_import_job.cursor,1);
  await T.pauseHistoryImport("manual");
  assert.equal(saved.google_ai_import_job.cursor,1);
});
test("history importer Retry rebuilds a queue from failed records only",async()=>{
  const storedJob={
    schemaVersion:1,status:"completed",queue:[],cursor:0,processed:[],
    failed:[{key:"id:thread-1",error:"transcript unavailable"}],total:2,skipped:1,
    positions:{"id:thread-1":2},currentKey:"",phase:"idle",attempts:0,
    captureRetries:0,locateAttempts:0,baselineUrl:"",baselineFingerprint:"",
    lastFingerprint:"",stablePasses:0,lastError:"",pauseReason:"",
    createdAt:1,updatedAt:2,finishedAt:3,retryRun:0
  };
  const {T,saved}=await boot({titles:["One","Two"],stored:{google_ai_import_job:storedJob}});
  const result=await T.retryFailedHistoryImport();
  assert.equal(result.retried,1);
  assert.deepEqual(Array.from(saved.google_ai_import_job.queue),["id:thread-1"]);
  assert.equal(saved.google_ai_import_job.status,"running");
  await T.pauseHistoryImport("manual");
});
test("history importer requires the new target transcript before treating an SPA URL change as loaded",async()=>{
  const {w,T}=await boot({titles:["First"],url:"https://www.google.com/search?udm=50&mtid=thread-0"});
  const main=w.document.querySelector("main");
  main.textContent="An old conversation transcript with more than forty characters that is already visible.";
  const baseline=T.getPageFingerprint();
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"id:thread-0",positions:{"id:thread-0":1},
    phase:"opening",attempts:1,captureRetries:0,locateAttempts:0,
    baselineUrl:"https://www.google.com/search?mtid=old",baselineFingerprint:baseline,
    lastFingerprint:"",stablePasses:0,lastError:"",pauseReason:"",createdAt:1,updatedAt:1
  });
  assert.equal(T.isImportTargetLoaded("id:thread-0"),false,"new URL alone must not index the previous transcript");
  main.textContent="A completely new target transcript has now arrived with its own conversation content.";
  assert.equal(T.isImportTargetLoaded("id:thread-0"),true);
});
test("history importer capture guard never stores the previous conversation under the queued next ID",async()=>{
  const {w,T}=await boot({titles:["First"],url:"https://www.google.com/search?udm=50&mtid=thread-0"});
  const main=w.document.querySelector("main");
  main.textContent="A previous conversation transcript with enough text to be considered a visible transcript.";
  const baseline=T.getPageFingerprint();
  const previous=T.state.chats["id:thread-0"].text;
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-1"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"id:thread-1",positions:{"id:thread-1":2},
    phase:"opening",attempts:1,captureRetries:0,locateAttempts:0,
    baselineUrl:w.location.href,baselineFingerprint:baseline,lastFingerprint:"",
    stablePasses:0,lastError:"",pauseReason:"",createdAt:1,updatedAt:1
  });
  T.captureCurrentPage();
  assert.equal(T.state.chats["id:thread-0"].text,previous);
  assert.match(T.getLastCaptureDebug(),/import-waiting-for-target/);
  assert.equal(T.state.chats["id:thread-1"],undefined);
});
test("virtualized history locator scrolls toward aria-posinset even when the target row is not mounted",async()=>{
  const {w,T}=await boot({titles:["First","Second"]});
  const buttons=Array.from(w.document.querySelectorAll("nav button[data-thread-id]"));
  buttons.forEach((button,index)=>{
    const wrapper=w.document.createElement("div");
    wrapper.setAttribute("role","listitem");
    wrapper.setAttribute("aria-posinset",String(index+1));
    wrapper.setAttribute("aria-setsize","20");
    wrapper.setAttribute("data-rect",button.getAttribute("data-rect"));
    button.replaceWith(wrapper);
    wrapper.appendChild(button);
  });
  const scan=T.scanHistory();
  assert.equal(scan.rows[0].position,1);
  assert.equal(scan.rows[1].position,2);
  T.setImportScanForTest(scan);
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"id:thread-0",positions:{"id:thread-0":20},
    phase:"locating",attempts:0,captureRetries:0,locateAttempts:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,
    lastError:"",pauseReason:"",createdAt:1,updatedAt:1
  });
  assert.equal(T.scrollToImportRow("id:thread-0"),true);
  assert.ok(scan.scroller.scrollTop>0);
});
test("history importer retries partial transcripts or unknown counts instead of silently completing",async()=>{
  const {T,saved}=await boot({titles:["One"]});
  T.state.chats["id:thread-0"].text="A partial body was captured but user message count is still unknown.";
  T.state.chats["id:thread-0"].userMessageCount=null;
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"id:thread-0",positions:{"id:thread-0":1},
    phase:"stabilizing",attempts:1,captureRetries:3,locateAttempts:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:1,
    lastError:"",pauseReason:"",createdAt:1,updatedAt:1
  });
  await T.completeCurrentImportItem();
  assert.equal(saved.google_ai_import_job.status,"completed");
  assert.equal(saved.google_ai_import_job.processed[0].status,"partial");
  assert.equal(saved.google_ai_import_job.failed.length,1);
  assert.equal(saved.google_ai_import_job.failed[0].partial,true);
});
test("restoring a v2 backup pauses the importer and revalidates the target while preserving its cursor",async()=>{
  const {T,saved}=await boot({titles:["One"]});
  const portable={
    format:"google-search-ai-chat-organizer-backup",formatVersion:2,
    data:{
      google_ai_folders:[],
      google_ai_chats:{},
      google_ai_ui:{messageFilter:"all"},
      google_ai_import_job:{
        schemaVersion:1,status:"running",queue:["id:thread-0","id:thread-1"],cursor:1,
        processed:[{key:"id:thread-0",status:"complete",textLength:100,userMessageCount:2}],
        failed:[],total:2,skipped:0,positions:{"id:thread-0":1,"id:thread-1":2},
        currentKey:"id:thread-1",phase:"opening",attempts:2,captureRetries:1,locateAttempts:3,
        baselineUrl:"https://www.google.com/search?mtid=old",
        baselineFingerprint:"stale-fingerprint",lastFingerprint:"old-fingerprint",stablePasses:1,
        lastError:"",pauseReason:"",createdAt:1,updatedAt:2,finishedAt:0,retryRun:0
      }
    }
  };
  await T.restoreDataBackup(portable,false);
  const job=saved.google_ai_import_job;
  assert.equal(job.status,"paused");
  assert.equal(job.cursor,1);
  assert.equal(job.currentKey,"");
  assert.equal(job.phase,"idle");
  assert.equal(job.baselineFingerprint,"");
  assert.equal(job.baselineUrl,"");
  assert.equal(job.attempts,0);
  assert.equal(job.captureRetries,0);
  assert.equal(job.locateAttempts,0);
});
test("backup v2 carries importer progress and still accepts existing v1 backups",async()=>{
  const importJob={
    schemaVersion:1,status:"paused",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"",positions:{"id:thread-0":1},phase:"idle",
    attempts:0,captureRetries:0,locateAttempts:0,baselineUrl:"",baselineFingerprint:"",
    lastFingerprint:"",stablePasses:0,lastError:"",pauseReason:"manual",
    createdAt:1,updatedAt:1,finishedAt:0,retryRun:0
  };
  const {T}=await boot({titles:["One"],stored:{google_ai_import_job:importJob}});
  const backup=T.buildDataBackup();
  assert.equal(backup.formatVersion,2);
  assert.equal(backup.data.google_ai_import_job.status,"paused");
  const legacy=T.parseDataBackup({
    format:"google-search-ai-chat-organizer-backup",formatVersion:1,
    data:{google_ai_folders:[],google_ai_chats:{},google_ai_ui:{messageFilter:"all"}}
  });
  assert.equal(legacy.importJob,null);
});
test("importer status controls expose Start/Resume, Pause and Retry without auto-starting",async()=>{
  const {T}=await boot({titles:["One"]});
  const root=T.getHost().shadowRoot;
  const start=root.querySelector('[aria-label="Последовательно открыть доступные диалоги и сохранить текст/счётчики"]');
  const pause=root.querySelector('[aria-label="Приостановить импорт с сохранением прогресса"]');
  const retry=root.querySelector('[aria-label="Повторить диалоги, которые не удалось прочитать"]');
  assert.ok(start);
  assert.ok(pause);
  assert.ok(retry);
  assert.equal(pause.hidden,true);
  assert.equal(retry.hidden,true);
});
test("Pause invalidates an in-flight import step before it clicks the next Google row",async()=>{
  const {w,T,saved,setStorageSetHandler}=await boot({titles:["One"],url:"https://www.google.com/search?udm=50&mtid=old"});
  await T.flushStorageForTest();
  T.setImportPrimingForTest();
  const scan=T.scanHistory(); scan.complete=true; scan.unclassifiedCount=0; T.setImportScanForTest(scan);
  const target=w.document.querySelector('nav button[data-thread-id="thread-0"]');
  let clicks=0; target.addEventListener("click",()=>{clicks+=1;});
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"",positions:{"id:thread-0":1},phase:"idle",
    attempts:0,captureRetries:0,locateAttempts:0,busyPasses:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,
    lastError:"",pauseReason:"",createdAt:1,updatedAt:1,finishedAt:0,retryRun:0
  });
  let releaseFirstWrite=null,held=false;
  setStorageSetHandler((value,finish)=>{
    if(!held&&value.google_ai_import_job){
      held=true;
      releaseFirstWrite=()=>finish(null);
    } else finish(null);
  });
  const step=T.stepHistoryImport();
  await sleep(0);
  assert.equal(held,true,"the import step must be waiting for progress persistence");
  const pause=T.pauseHistoryImport("manual");
  releaseFirstWrite();
  await Promise.all([step,pause]);
  assert.equal(clicks,0,"a stale in-flight step must not click after Pause");
  assert.equal(T.getImportJob().status,"paused");
  assert.equal(saved.google_ai_import_job.status,"paused");
});
test("storage failure pauses import before navigation instead of swallowing the error",async()=>{
  const {w,T,setStorageSetHandler}=await boot({titles:["One"],url:"https://www.google.com/search?udm=50&mtid=old"});
  await T.flushStorageForTest();
  T.setImportPrimingForTest();
  const scan=T.scanHistory(); scan.complete=true; scan.unclassifiedCount=0; T.setImportScanForTest(scan);
  const target=w.document.querySelector('nav button[data-thread-id="thread-0"]');
  let clicks=0; target.addEventListener("click",()=>{clicks+=1;});
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"",positions:{"id:thread-0":1},phase:"idle",
    attempts:0,captureRetries:0,locateAttempts:0,busyPasses:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,
    lastError:"",pauseReason:"",createdAt:1,updatedAt:1,finishedAt:0,retryRun:0
  });
  setStorageSetHandler((value,finish)=>{
    if(value.google_ai_import_job) finish("quota exceeded");
    else finish(null);
  });
  await T.stepHistoryImport();
  assert.equal(clicks,0,"navigation must not continue when progress could not be persisted");
  assert.equal(T.getImportJob().status,"paused");
  assert.equal(T.getImportJob().pauseReason,"storage-error");
});
test("chat storage failure does not advance importer cursor or mark the item complete",async()=>{
  const {w,T,setStorageSetHandler}=await boot({titles:["One"],url:"https://www.google.com/search?udm=50&mtid=thread-0"});
  await T.flushStorageForTest();
  T.setImportPrimingForTest();
  const main=w.document.querySelector("main");
  main.innerHTML='<div data-message-author-role="user">A user message with more than forty characters in this transcript.</div><div data-message-author-role="assistant">A sufficiently long answer that forms the current transcript body.</div>';
  const fingerprint=T.getPageFingerprint();
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"id:thread-0",positions:{"id:thread-0":1},phase:"stabilizing",
    attempts:1,captureRetries:0,locateAttempts:0,busyPasses:0,
    baselineUrl:"https://www.google.com/search?mtid=old",baselineFingerprint:"old-fingerprint",
    lastFingerprint:fingerprint,stablePasses:0,lastError:"",pauseReason:"",createdAt:1,updatedAt:1,finishedAt:0,retryRun:0
  });
  setStorageSetHandler((value,finish)=>{
    if(value.google_ai_chats) finish("quota exceeded");
    else finish(null);
  });
  await T.stepHistoryImport();
  assert.equal(T.getImportJob().status,"paused");
  assert.equal(T.getImportJob().pauseReason,"storage-error");
  assert.equal(T.getImportJob().cursor,0);
  assert.equal(T.getImportJob().processed.length,0);
  assert.equal(T.getImportJob().failed.length,0);
});
test("transcripts at the 100000-character cap are flagged partial and remain retryable",async()=>{
  const {w,T,saved}=await boot({titles:["One"],url:"https://www.google.com/search?udm=50&mtid=thread-0"});
  const main=w.document.querySelector("main");
  main.innerHTML='<div data-message-author-role="user">A user question for this long transcript.</div><div data-message-author-role="assistant">'+("Long answer body segment. ".repeat(6000))+'</div>';
  const captured=await T.captureCurrentPage();
  assert.equal(captured.ok,true);
  assert.equal(T.state.chats["id:thread-0"].text.length,100000);
  assert.equal(T.state.chats["id:thread-0"].textTruncated,true);
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,processed:[],failed:[],
    total:1,skipped:0,currentKey:"id:thread-0",positions:{"id:thread-0":1},
    phase:"stabilizing",attempts:1,captureRetries:0,locateAttempts:0,busyPasses:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:1,
    lastError:"",pauseReason:"",createdAt:1,updatedAt:1,finishedAt:0,retryRun:0
  });
  await T.completeCurrentImportItem();
  assert.equal(T.getImportJob().status,"completed");
  assert.equal(T.getImportJob().processed[0].status,"partial");
  assert.equal(T.getImportJob().processed[0].textTruncated,true);
  assert.equal(T.getImportJob().failed[0].partial,true);
  assert.match(T.getImportJob().failed[0].error,/100000/);
});
test("captured transcript bodies are no longer discarded after the former 100-chat rolling cap",async()=>{
  const chats={};
  for(let i=0;i<101;i++){
    chats["id:old-"+i]={title:"Archived "+i,text:"Indexed text body "+i+" stays in local storage.",threadId:"old-"+i,userMessageCount:1,countSource:"dom-role"};
  }
  const {w,T}=await boot({titles:["Current history"],url:"https://www.google.com/search?udm=50&mtid=current",stored:{google_ai_chats:chats}});
  const main=w.document.querySelector("main");
  main.innerHTML='<div data-message-author-role="user">A current user message with enough transcript content to be indexed.</div><div data-message-author-role="assistant">A current answer with enough text to preserve in the body index.</div>';
  T.captureCurrentPage();
  assert.equal(T.state.chats["id:old-0"].text,"Indexed text body 0 stays in local storage.");
  assert.equal(T.state.chats["id:old-100"].text,"Indexed text body 100 stays in local storage.");
  assert.ok(T.state.chats["id:current"].text.length>=40);
});

test("per-chat text extraction keeps transcripts longer than the old 10k cap",async()=>{
  const {w,T}=await boot({titles:["Current history"],url:"https://www.google.com/search?udm=50&mtid=current"});
  const longText="Transcript line with indexed content. ".repeat(400);
  w.document.querySelector("main").textContent=longText;
  T.captureCurrentPage();
  assert.ok(T.state.chats["id:current"].text.length>10000);
  assert.ok(T.state.chats["id:current"].text.startsWith(longText.slice(0,100)),"normalized text should preserve transcript content");
});
test("portable backup contains folders, indexed chats and UI preferences",async()=>{
  const stored={
    google_ai_folders:[{id:"f1",name:"Работа",color:"#4285F4",children:[{id:"f2",name:"Вложенная",color:"#34A853",children:[],chat_urls:["id:thread-0"]}],chat_urls:[]}],
    google_ai_chats:{"id:thread-0":{title:"Рабочий диалог",text:"Indexed response text",threadId:"thread-0",url:"https://www.google.com/search?mtid=thread-0",userMessageCount:3,countSource:"dom-role",classification:"multi-turn",updatedAt:123}},
    google_ai_ui:{open:true,diagHidden:false,diagVersion:"0.4.2",messageFilter:"multi"}
  };
  const {T}=await boot({titles:["One"],stored});
  const backup=T.buildDataBackup();
  assert.equal(backup.format,"google-search-ai-chat-organizer-backup");
  assert.equal(backup.formatVersion,2);
  assert.deepEqual(JSON.parse(JSON.stringify(backup.data.google_ai_folders)),JSON.parse(JSON.stringify(T.state.folders)));
  assert.deepEqual(JSON.parse(JSON.stringify(backup.data.google_ai_chats)),JSON.parse(JSON.stringify(T.state.chats)));
  assert.equal(backup.data.google_ai_ui.messageFilter,"multi");
});
test("backup restore replaces browser-local data while preserving nested folders and indexed text",async()=>{
  const stored={
    google_ai_folders:[{id:"old",name:"Old",color:"#4285F4",children:[],chat_urls:["id:thread-0"]}],
    google_ai_chats:{"id:thread-0":{title:"Old local",text:"Old text",threadId:"thread-0"}},
    google_ai_ui:{open:true,diagHidden:false,messageFilter:"all"}
  };
  const {T,saved}=await boot({titles:["Native chat"],stored});
  const portable={
    format:"google-search-ai-chat-organizer-backup",formatVersion:1,
    data:{
      google_ai_folders:[{id:"new",name:"Импортированная",color:"#34A853",children:[{id:"nested",name:"Подпапка",color:"#4285F4",children:[],chat_urls:["id:thread-9"]}],chat_urls:[]}],
      google_ai_chats:{"id:thread-9":{title:"Imported chat",text:"Full indexed content",threadId:"thread-9",url:"https://www.google.com/search?mtid=thread-9",userMessageCount:4,countSource:"dom-role"}},
      google_ai_ui:{messageFilter:"multi"}
    }
  };
  const result=await T.restoreDataBackup(portable,false);
  assert.equal(result.chatCount,1);
  assert.equal(result.folderCount,2);
  assert.equal(T.state.chats["id:thread-9"].text,"Full indexed content");
  assert.equal(T.state.chats["id:thread-0"],undefined);
  assert.deepEqual(Array.from(T.state.folders[0].children[0].chat_urls),["id:thread-9"]);
  assert.equal(T.uiPrefs.messageFilter,"multi");
  assert.ok(saved.google_ai_chats["id:thread-9"]);
});
test("invalid portable backup is rejected without changing local data",async()=>{
  const {T,saved}=await boot({titles:["Existing chat"]});
  const before=structuredClone(saved.google_ai_chats);
  await assert.rejects(()=>T.restoreDataBackup({format:"not-our-backup",data:{}},false),/не резервная копия/i);
  assert.deepEqual(saved.google_ai_chats,before);
});
test("backup save picker asks the user for a filename and writes the full JSON payload",async()=>{
  const {w,T}=await boot({titles:["Backup source"]});
  let options=null,written="",closed=false;
  w.showSaveFilePicker=async(value)=>{
    options=value;
    return {
      name:"D:\\Organizer\\portable-backup.json",
      createWritable:async()=>({
        write:async(value)=>{written=String(value);},
        close:async()=>{closed=true;}
      })
    };
  };
  const result=await T.saveDataBackup();
  assert.equal(result.method,"file-picker");
  assert.equal(result.filename,"D:\\Organizer\\portable-backup.json");
  assert.match(options.suggestedName,/Google-AI-Chat-Organizer-backup-.*\.json/);
  const parsed=JSON.parse(written);
  assert.equal(parsed.format,"google-search-ai-chat-organizer-backup");
  assert.ok(Array.isArray(parsed.data.google_ai_folders));
  assert.ok(parsed.data.google_ai_chats);
  assert.equal(closed,true);
});
test("organizer exposes separate save and restore backup buttons without an ambiguous menu",async()=>{
  const {T}=await boot({titles:["One"]});
  const root=T.getHost().shadowRoot;
  const save=root.querySelector('[aria-label="Сохранить резервную копию JSON в выбранное место"]');
  const restore=root.querySelector('[aria-label="Восстановить данные из выбранного JSON-файла"]');
  assert.ok(save);
  assert.ok(restore);
  assert.equal(root.querySelector(".data-menu"),null);
  assert.match(save.textContent,/Сохранить/);
  assert.match(restore.textContent,/Восстановить/);
});
test("organizer teardown restores native history when sidebar disappears",async()=>{
  const {w,T}=await boot({titles:["A chat"]});
  T.scanForChats(); assert.ok(T.getHost());
  w.document.querySelector("nav").remove();
  T.scanForChats(); T.scanForChats(); T.scanForChats();
  assert.equal(T.getHost(),null);
});


test("runtime diagnostic version matches the extension manifest and package",async()=>{
  assert.equal(MANIFEST.version,PACKAGE.version);
  const {T}=await boot();
  const snapshot=T.buildSnapshot(T.scanHistory());
  assert.equal(snapshot.split("\n")[0],"--- DOM snapshot (v"+MANIFEST.version+") ---");
});

test("lazy history priming continues beyond 120 viewport steps when aria-setsize declares a large list",async()=>{
  const expectedCount=2500,pageSize=18;
  const titles=Array.from({length:pageSize},(_,index)=>"Large chat "+index);
  const {w,T}=await boot({titles,expectedCount});
  const scroller=w.document.getElementById("scroller");
  const inner=w.document.getElementById("history-inner");
  const initialTop=Number(scroller.scrollTop)||0;
  let top=initialTop,batch=1,maxBatch=1;
  const renderBatch=(start)=>{
    inner.querySelectorAll("button[data-thread-id]").forEach(node=>node.remove());
    for(let i=0;i<pageSize&&start+i<expectedCount;i+=1){
      const id=start+i;
      const row=w.document.createElement("button");
      row.type="button";
      row.setAttribute("data-thread-id","thread-"+id);
      row.setAttribute("data-rect","8,"+(214+(i*40))+",241,40");
      row.textContent="Large chat "+id;
      inner.appendChild(row);
    }
  };
  Object.defineProperty(scroller,"scrollHeight",{get(){return 100000;},configurable:true});
  Object.defineProperty(scroller,"clientHeight",{get(){return 780;},configurable:true});
  Object.defineProperty(scroller,"scrollTop",{get(){return top;},set(value){
    const previousTop=top;
    top=value;
    if(value<previousTop){
      // Returning to the original viewport re-mounts the first virtualized page.
      renderBatch(0);
      batch=1;
      return;
    }
    renderBatch(batch*pageSize);
    batch+=1;
    maxBatch=Math.max(maxBatch,batch);
  },configurable:true});
  T.setPrimingWaitForTest(0);
  const primingDeadline=Date.now()+10000;
  while(!T.lastPrimingSummary&&Date.now()<primingDeadline) await sleep(20);
  const scan=T.scanHistory();
  const details=JSON.stringify({
    batch,maxBatch,top,expectedCount:scroller.getAttribute("aria-setsize"),
    visibleRows:inner.querySelectorAll("button[data-thread-id]").length,
    summary:T.lastPrimingSummary
  });
  assert.equal(scan.complete,true,"a declared long history must not be marked partial at the former 120-step ceiling: "+details);
  assert.ok(scan.rows.length>=expectedCount,"all declared stable IDs must be accumulated across virtualized pages: "+details);
  assert.ok(maxBatch>120,"the fixture must force more than 120 scroll steps: "+details);
  assert.ok(T.lastPrimingSummary&&T.lastPrimingSummary.steps>120,"the full snapshot must be collected after more than 120 priming steps: "+details);
});

test("four-level folder trees survive loading and backup while fifth-level creation is unavailable",async()=>{
  const level=(depth)=>{
    const folder={id:"level-"+depth,name:"Level "+depth,color:"#4285F4",children:[],chat_urls:[]};
    if(depth<5) folder.children.push(level(depth+1));
    return folder;
  };
  const {T}=await boot({titles:["One"],stored:{google_ai_folders:[level(1)]}});
  const depth=(folders)=>Math.max(0,...folders.map(folder=>1+depth(folder.children||[])));
  assert.equal(depth(T.state.folders),4,"loading must enforce the supported four-level maximum");

  T.render();
  const root=T.getHost().shadowRoot;
  const deepest=Array.from(root.querySelectorAll("details.folder"))
    .find(node=>node.querySelector(":scope > summary .folder-name")?.textContent==="Level 4");
  assert.ok(deepest,"the fourth folder level must render");
  assert.equal(deepest.querySelector('button[aria-label="Создать подпапку"]'),null,
    "the deepest supported level must not offer a fifth-level action");
  assert.equal(root.querySelectorAll('button[aria-label="Создать подпапку"]').length,3);

  const backup=T.buildDataBackup();
  assert.equal(depth(backup.data.google_ai_folders),4,"portable backup must preserve all four supported levels");
});

test("folder UI creates four nested levels, edits the deepest folder and persists the tree",async()=>{
  const {w,T,saved}=await boot({titles:["One"]});
  const names=["Level 1","Level 2","Level 3","Level 4"];
  w.prompt=()=>names.shift();

  const root=T.getHost().shadowRoot;
  root.querySelector('button[aria-label="Создать папку верхнего уровня"]').click();
  await sleep(30);

  for(const name of ["Level 1","Level 2","Level 3"]){
    const folder=Array.from(root.querySelectorAll("details.folder"))
      .find(node=>node.querySelector(":scope > summary .folder-name")?.textContent===name);
    assert.ok(folder,"created folder "+name+" must render");
    const create=folder.querySelector('button[aria-label="Создать подпапку"]');
    assert.ok(create,"levels 1–3 must permit creating the next nested level");
    create.click();
    await sleep(30);
  }

  const deepest=Array.from(root.querySelectorAll("details.folder"))
    .find(node=>node.querySelector(":scope > summary .folder-name")?.textContent==="Level 4");
  assert.ok(deepest,"fourth folder level must be created through the UI");
  assert.equal(deepest.querySelector('button[aria-label="Создать подпапку"]'),null,
    "fourth level must not expose a fifth-level action");

  w.prompt=()=>"Level 4 edited";
  deepest.querySelector('button[aria-label="Переименовать папку"]').click();
  await sleep(40);
  await T.flushStorageForTest();

  const depth=folders=>Math.max(0,...folders.map(folder=>1+depth(folder.children||[])));
  assert.equal(depth(saved.google_ai_folders),4);
  const renamed=Array.from(root.querySelectorAll("details.folder"))
    .find(node=>node.querySelector(":scope > summary .folder-name")?.textContent==="Level 4 edited");
  assert.ok(renamed,"renaming the fourth-level folder must persist and rerender");
  assert.equal(depth(T.buildDataBackup().data.google_ai_folders),4,
    "portable backup must retain the fully created four-level tree");
});

test("dragging a stable-ID chat to another folder moves the binding without opening Google",async()=>{
  const sourceFolder={id:"source",name:"Source",color:"#4285F4",children:[],chat_urls:["id:thread-0"]};
  const targetFolder={id:"target",name:"Target",color:"#34A853",children:[],chat_urls:[]};
  const {w,T,saved}=await boot({
    titles:["First chat"],
    stored:{google_ai_folders:[sourceFolder,targetFolder]}
  });
  const nativeRow=w.document.querySelector('nav button[data-thread-id="thread-0"]');
  let nativeClicks=0;
  nativeRow.addEventListener("click",()=>{nativeClicks+=1;});

  const root=T.getHost().shadowRoot;
  const source=root.querySelector('a[data-chat-key="id:thread-0"]');
  const target=Array.from(root.querySelectorAll("details.folder"))
    .find(node=>node.querySelector(":scope > summary .folder-name")?.textContent==="Target");
  assert.ok(source);
  assert.ok(target);

  const transfer={values:{},effectAllowed:"",dropEffect:"",
    setData(type,value){this.values[type]=String(value);},
    getData(type){return this.values[type]||"";}
  };
  const fire=(node,type)=>{
    const event=new w.Event(type,{bubbles:true,cancelable:true});
    Object.defineProperty(event,"dataTransfer",{value:transfer});
    node.dispatchEvent(event);
  };
  fire(source,"dragstart");
  assert.equal(transfer.getData("text/x-google-ai-chat-key"),"id:thread-0");
  fire(target,"dragover");
  fire(target,"drop");
  await sleep(40);

  assert.deepEqual(Array.from(saved.google_ai_folders[0].chat_urls),[]);
  assert.deepEqual(Array.from(saved.google_ai_folders[1].chat_urls),["id:thread-0"]);
  assert.equal(nativeClicks,0,"drag-and-drop must not trigger the native row click or open the chat");
  assert.ok(T.state.chats["id:thread-0"],"the same stable-ID record must remain intact");
});

test("deleting a parent folder promotes its children and leaves direct chats unassigned but intact",async()=>{
  const parent={id:"parent",name:"Parent",color:"#4285F4",chat_urls:["id:thread-0"],children:[
    {id:"child",name:"Child",color:"#34A853",chat_urls:["id:thread-1"],children:[]}
  ]};
  const {w,T,saved}=await boot({
    titles:["First chat","Second chat"],
    stored:{
      google_ai_folders:[parent],
      google_ai_chats:{
        "id:thread-0":{title:"First chat",text:"First indexed body remains available.",updatedAt:10},
        "id:thread-1":{title:"Second chat",text:"Second indexed body remains available.",updatedAt:10}
      }
    }
  });
  w.confirm=()=>true;
  const root=T.getHost().shadowRoot;
  const parentNode=Array.from(root.querySelectorAll("details.folder"))
    .find(node=>node.querySelector(":scope > summary .folder-name")?.textContent==="Parent");
  assert.ok(parentNode);
  parentNode.querySelector('button[aria-label="Удалить папку"]').click();
  await sleep(40);

  assert.equal(saved.google_ai_folders.length,1,"child folder must be promoted to the deleted folder's level");
  assert.equal(saved.google_ai_folders[0].id,"child");
  assert.deepEqual(Array.from(saved.google_ai_folders[0].chat_urls),["id:thread-1"]);
  assert.ok(T.state.chats["id:thread-0"],"the direct chat record must not be deleted");
  assert.ok(T.state.chats["id:thread-1"],"the child chat record must remain intact");
  assert.ok(T.getAllChatUrls().includes("id:thread-0"),"the former direct chat must return to the unassigned group");
});

test("full-text search finds imported transcript content case-insensitively and only matching chats",async()=>{
  const {w,T}=await boot({titles:["Research notes","Meeting notes"]});
  T.state.chats["id:thread-0"].title="Research notes";
  T.state.chats["id:thread-0"].text="A transcript contains the phrase NebulaArchiveMarker in its body.";
  T.state.chats["id:thread-1"].title="Meeting notes";
  T.state.chats["id:thread-1"].text="This other transcript has no matching content.";
  T.render();

  const root=T.getHost().shadowRoot;
  const search=root.querySelector('input[aria-label="Поиск по AI-чатам"]');
  search.value="nebulaarchivemarker";
  search.dispatchEvent(new w.Event("input",{bubbles:true}));

  const matches=Array.from(root.querySelectorAll("a.chat-link")).map(link=>link.dataset.chatKey);
  assert.deepEqual(matches,["id:thread-0"]);
  assert.match(root.querySelector(".search-caption").textContent,/Найдено: 1/);
});

test("Markdown export writes a UTF-8 markdown file with source and a filesystem-safe name",async()=>{
  const {w,T}=await boot({titles:["One"]});
  T.state.chats["id:thread-0"]={
    title:"Unsafe/Title",text:"Indexed transcript body for Markdown export.",
    updatedAt:10,url:"https://www.google.com/search?mtid=thread-0",
    threadId:"thread-0",userMessageCount:2,countSource:"dom-role",classification:"multi-turn"
  };
  let exportedBlob=null,downloadedName="";
  w.URL.createObjectURL=(blob)=>{exportedBlob=blob;return "blob:organizer-export-test";};
  w.URL.revokeObjectURL=()=>{};
  const originalClick=w.HTMLAnchorElement.prototype.click;
  w.HTMLAnchorElement.prototype.click=function(){downloadedName=this.download;};

  try {
    T.exportChat("id:thread-0");
    assert.ok(exportedBlob,"export must construct a Markdown Blob");
    assert.equal(downloadedName,"Unsafe-Title.md");
    const text=await new Promise((resolve,reject)=>{
      const reader=new w.FileReader();
      reader.onload=()=>resolve(reader.result);
      reader.onerror=()=>reject(reader.error);
      reader.readAsText(exportedBlob,"UTF-8");
    });
    assert.match(text,/# Unsafe\/Title/);
    assert.match(text,/Источник: https:\/\/www\.google\.com\/search\?mtid=thread-0/);
    assert.match(text,/Indexed transcript body for Markdown export\./);
    assert.equal(exportedBlob.type,"text/markdown;charset=utf-8");
  } finally {
    w.HTMLAnchorElement.prototype.click=originalClick;
  }
});

test("re-keyed Google history identity preserves transcript, count and folder binding by verified threadId",async()=>{
  const stored={
    google_ai_folders:[{id:"work",name:"Work",color:"#4285F4",children:[],chat_urls:["id:old-key"]}],
    google_ai_chats:{
      "id:old-key":{
        title:"Original title",text:"Previously indexed body remains attached to the same conversation.",
        updatedAt:100,url:"https://www.google.com/search?mtid=old-key",
        threadId:"verified-thread",userMessageCount:3,countSource:"dom-role",classification:"multi-turn"
      }
    }
  };
  const {w,T,saved}=await boot({titles:["Conversation with changed Google key"],stored});
  delete T.state.chats["id:thread-0"];
  T.state.chats["id:old-key"]=Object.assign({},stored.google_ai_chats["id:old-key"]);
  T.state.folders=structuredClone(stored.google_ai_folders);

  const nativeRow=w.document.querySelector('nav button[data-thread-id="thread-0"]');
  nativeRow.setAttribute("data-thread-id","verified-thread");
  const scan=T.scanHistory();
  assert.equal(scan.rows[0].key,"id:verified-thread");
  T.applyScan(scan);
  await sleep(40);

  assert.equal(T.state.chats["id:old-key"],undefined,"the obsolete key must not remain as a duplicate");
  assert.equal(T.state.chats["id:verified-thread"].text,stored.google_ai_chats["id:old-key"].text);
  assert.equal(T.state.chats["id:verified-thread"].userMessageCount,3);
  assert.equal(T.state.chats["id:verified-thread"].threadId,"verified-thread");
  assert.deepEqual(Array.from(saved.google_ai_folders[0].chat_urls),["id:verified-thread"]);
});

test("continuing an open conversation updates transcript and user-turn count in another tab",async()=>{
  const storageStore={};
  const storageBus={listeners:[]};
  const url="https://www.google.com/search?udm=50&mtid=thread-0";
  const first=await boot({titles:["Current conversation"],url,storageStore,storageBus});
  const second=await boot({titles:["Current conversation"],url,storageStore,storageBus});

  const main=first.w.document.querySelector("main");
  main.innerHTML=[
    '<div data-message-author-role="user">First user question with enough content for indexing.</div>',
    '<div data-message-author-role="assistant">First assistant answer with enough content for indexing too.</div>'
  ].join("");
  const firstCapture=await first.T.captureCurrentPage();
  assert.equal(firstCapture.key,"id:thread-0");
  await sleep(15);
  await second.T.flushStorageForTest();
  assert.equal(second.T.state.chats["id:thread-0"].userMessageCount,1);
  assert.match(second.T.state.chats["id:thread-0"].text,/First user question/);

  main.innerHTML=[
    '<div data-message-author-role="user">First user question with enough content for indexing.</div>',
    '<div data-message-author-role="assistant">First assistant answer with enough content for indexing too.</div>',
    '<div data-message-author-role="user">Second user question adds a new turn to this same conversation.</div>',
    '<div data-message-author-role="assistant">Second assistant answer extends the existing transcript with more text.</div>'
  ].join("");
  await sleep(5);
  const continued=await first.T.captureCurrentPage();
  assert.equal(continued.key,"id:thread-0");
  await sleep(20);
  await second.T.flushStorageForTest();

  assert.equal(second.T.state.chats["id:thread-0"].userMessageCount,2,
    "the cross-tab record must receive the updated user-turn count");
  assert.match(second.T.state.chats["id:thread-0"].text,/Second user question/,
    "the cross-tab record must receive the continued transcript");
});

test("cross-tab chat merge converges deterministically when concurrent records share updatedAt",async()=>{
  const updatedAt=123456;
  const makeRecord=(title,text,userMessageCount)=>({
    title,text,textTruncated:false,updatedAt,
    url:"https://www.google.com/search?mtid=shared-thread",
    threadId:"shared-thread",order:0,
    missing:false,missingPending:false,missingScanCount:0,missingSince:0,
    missingLastObservationId:"",googleMissingAt:0,
    userMessageCount,countSource:"dom-role",
    classification:userMessageCount>=2?"multi-turn":"single-turn"
  });
  const first=makeRecord("Concurrent title A","Transcript snapshot A with a complete indexed conversation body.",1);
  const second=makeRecord("Concurrent title B","Transcript snapshot B with a later visible conversation body.",2);

  const left=await boot();
  left.T.state.chats["id:shared-thread"]=structuredClone(first);
  left.T.handleExternalStorageChanges({
    google_ai_chats:{newValue:{"id:shared-thread":structuredClone(second)}}
  },"local");

  const right=await boot();
  right.T.state.chats["id:shared-thread"]=structuredClone(second);
  right.T.handleExternalStorageChanges({
    google_ai_chats:{newValue:{"id:shared-thread":structuredClone(first)}}
  },"local");

  assert.deepEqual(
    JSON.parse(JSON.stringify(left.T.state.chats["id:shared-thread"])),
    JSON.parse(JSON.stringify(right.T.state.chats["id:shared-thread"])),
    "the merge result must not depend on which tab receives the other record"
  );
});

test("equal-timestamp cross-tab merge prefers active record over hidden recovery state",async()=>{
  const updatedAt=223344;
  const active={
    title:"Visible active conversation",
    text:"Visible transcript must not disappear due to an equal-timestamp merge.",
    textTruncated:false,updatedAt,
    url:"https://www.google.com/search?mtid=active-thread",
    threadId:"active-thread",order:0,
    missing:false,missingPending:false,missingScanCount:0,missingSince:0,
    missingLastObservationId:"",googleMissingAt:0,
    userMessageCount:2,countSource:"dom-role",classification:"multi-turn"
  };
  const hidden=Object.assign({},active,{
    title:"Hidden recovery snapshot",
    missing:true,missingPending:false,missingScanCount:2,
    missingSince:updatedAt-3000,missingLastObservationId:"complete-scan-2",
    googleMissingAt:updatedAt
  });

  const left=await boot();
  left.T.state.chats["id:active-thread"]=structuredClone(active);
  left.T.handleExternalStorageChanges({
    google_ai_chats:{newValue:{"id:active-thread":structuredClone(hidden)}}
  },"local");

  const right=await boot();
  right.T.state.chats["id:active-thread"]=structuredClone(hidden);
  right.T.handleExternalStorageChanges({
    google_ai_chats:{newValue:{"id:active-thread":structuredClone(active)}}
  },"local");

  const leftResult=left.T.state.chats["id:active-thread"];
  const rightResult=right.T.state.chats["id:active-thread"];
  assert.deepEqual(
    JSON.parse(JSON.stringify(leftResult)),
    JSON.parse(JSON.stringify(rightResult)),
    "the equal-timestamp merge must converge regardless of which tab had the hidden snapshot"
  );
  assert.equal(leftResult.missing,false,"an active record must win over a hidden recovery snapshot");
  assert.equal(leftResult.missingPending,false,"an active record must not inherit stale pending-delete state");
  assert.match(leftResult.text,/Visible transcript/);
});

test("history importer completes a stable-ID transcript end-to-end and persists the successful result",async()=>{
  const {w,T,saved}=await boot({
    titles:["Imported conversation"],
    url:"https://www.google.com/search?udm=50&mtid=thread-0"
  });
  const main=w.document.querySelector("main");
  main.innerHTML=[
    '<div data-message-author-role="user">A complete imported user question with enough body text.</div>',
    '<div data-message-author-role="assistant">A complete assistant response with enough body text for indexing.</div>'
  ].join("");
  const scan=T.scanHistory();
  scan.complete=true;
  scan.unclassifiedCount=0;
  T.setImportScanForTest(scan);
  T.setImportPrimingForTest();

  const fingerprint=T.getPageFingerprint();
  T.setImportJobForTest({
    schemaVersion:1,status:"running",queue:["id:thread-0"],cursor:0,
    processed:[],failed:[],total:1,skipped:0,
    positions:{"id:thread-0":1},currentKey:"id:thread-0",
    phase:"stabilizing",attempts:1,captureRetries:0,locateAttempts:0,busyPasses:0,
    baselineUrl:"https://www.google.com/search?udm=50&mtid=previous",
    baselineFingerprint:"previous-conversation-fingerprint",
    lastFingerprint:fingerprint,stablePasses:1,
    lastError:"",pauseReason:"",createdAt:1,updatedAt:1,finishedAt:0,retryRun:0
  });

  await T.stepHistoryImport();
  await T.flushStorageForTest();

  assert.equal(T.getImportJob().status,"completed");
  assert.equal(T.getImportJob().cursor,1);
  assert.equal(T.getImportJob().processed[0].status,"complete");
  assert.equal(T.getImportJob().processed[0].key,"id:thread-0");
  assert.equal(T.getImportJob().failed.length,0);
  assert.equal(saved.google_ai_import_job.status,"completed");
  assert.equal(saved.google_ai_chats["id:thread-0"].userMessageCount,1);
  assert.match(saved.google_ai_chats["id:thread-0"].text,/complete imported user question/i);
});

test("history importer processes multiple stable-ID chats sequentially through native navigation",async()=>{
  const {w,T,saved}=await boot({
    titles:["First conversation","Second conversation"],
    url:"https://www.google.com/search?udm=50&mtid=thread-0",
    skipPriming:true
  });
  const main=w.document.querySelector("main");
  const firstHtml=[
    '<div data-message-author-role="user">First conversation user question with enough content for indexing.</div>',
    '<div data-message-author-role="assistant">First conversation assistant answer with enough content for indexing.</div>'
  ].join("");
  const secondHtml=[
    '<div data-message-author-role="user">Second conversation user question with enough content for indexing.</div>',
    '<div data-message-author-role="assistant">Second conversation assistant answer with enough content for indexing.</div>',
    '<div data-message-author-role="user">Second conversation follow-up question with enough content for counting.</div>'
  ].join("");
  main.innerHTML=firstHtml;

  const secondNativeRow=w.document.querySelector('nav button[data-thread-id="thread-1"]');
  let clickedSecond=0;
  secondNativeRow.addEventListener("click",()=>{
    clickedSecond+=1;
    w.history.pushState({},"","/search?udm=50&mtid=thread-1");
    main.innerHTML=secondHtml;
  });

  const scan=T.scanHistory();
  scan.complete=true;
  scan.unclassifiedCount=0;
  T.setImportScanForTest(scan);
  T.setImportStepWaitForTest(0);

  const started=await T.startHistoryImport();
  assert.equal(started.started,true);
  assert.equal(started.total,2);
  assert.equal(started.queued,2);

  await new Promise((resolve,reject)=>{
    const startedAt=Date.now();
    const poll=()=>{
      if(T.getImportJob()&&T.getImportJob().status==="completed"){resolve();return;}
      if(Date.now()-startedAt>20000){
        const job=T.getImportJob()||{};
        reject(new Error("Importer did not complete two-session queue within 20 seconds: "+JSON.stringify({
          url:w.location.href,
          clickedSecond,
          status:job.status,cursor:job.cursor,currentKey:job.currentKey,phase:job.phase,
          attempts:job.attempts,locateAttempts:job.locateAttempts,busyPasses:job.busyPasses,
          stablePasses:job.stablePasses,baselineFingerprint:job.baselineFingerprint,
          lastFingerprint:job.lastFingerprint,lastError:job.lastError,pauseReason:job.pauseReason,
          processed:job.processed,failed:job.failed,
          captureDebug:T.getLastCaptureDebug(),
          chats:Object.fromEntries(Object.entries(T.state.chats).map(([key,item])=>[key,{title:item.title,textLength:item.text&&item.text.length,count:item.userMessageCount,updatedAt:item.updatedAt}]))
        })));
        return;
      }
      w.setTimeout(poll,40);
    };
    poll();
  });
  await T.flushStorageForTest();

  assert.equal(saved.google_ai_import_job.status,"completed");
  assert.equal(saved.google_ai_import_job.cursor,2);
  assert.equal(saved.google_ai_import_job.processed.length,2);
  assert.equal(saved.google_ai_import_job.failed.length,0);
  assert.deepEqual(
    Array.from(saved.google_ai_import_job.processed.map(item=>item.key)),
    ["id:thread-0","id:thread-1"]
  );
  assert.match(saved.google_ai_chats["id:thread-0"].text,/First conversation user question/);
  assert.equal(saved.google_ai_chats["id:thread-0"].userMessageCount,1);
  assert.match(saved.google_ai_chats["id:thread-1"].text,/Second conversation user question/);
  assert.equal(saved.google_ai_chats["id:thread-1"].userMessageCount,2);
});

test("importer normalization preserves queues, progress and positions beyond the former 20000-item cap",async()=>{
  const count=20005;
  const keys=Array.from({length:count},(_,index)=>"id:large-history-"+index);
  const processed=keys.map(key=>({key,status:"complete",textLength:80,userMessageCount:1}));
  const failed=keys.map(key=>({key,error:"retryable test failure"}));
  const positions=Object.fromEntries(keys.map((key,index)=>[key,index+1]));
  const {T}=await boot();
  T.setImportJobForTest({
    schemaVersion:1,status:"paused",queue:keys,cursor:count,
    processed,failed,total:count,skipped:0,positions,
    currentKey:"",phase:"idle",attempts:0,captureRetries:0,locateAttempts:0,busyPasses:0,
    baselineUrl:"",baselineFingerprint:"",lastFingerprint:"",stablePasses:0,
    lastError:"",pauseReason:"manual",createdAt:1,updatedAt:2,finishedAt:0,retryRun:0
  });
  const normalized=T.getImportJob();
  assert.equal(normalized.queue.length,count,"reload normalization must retain all stable IDs");
  assert.equal(normalized.processed.length,count,"processed records must not be truncated at the legacy limit");
  assert.equal(normalized.failed.length,count,"retryable failures must not be silently discarded");
  assert.equal(Object.keys(normalized.positions).length,count,"virtualized row positions must survive reload");
  assert.equal(normalized.queue[count-1],keys[count-1]);
  assert.equal(normalized.positions[keys[count-1]],count);
  assert.equal(normalized.cursor,count);
});

(async()=>{
  let failed=0;
  for(const [name,run] of tests){
    try{await run();console.log("ok  "+name);}
    catch(error){failed++;console.error("FAIL "+name+"\n"+(error.stack||error).toString().split("\n").slice(0,7).join("\n"));}
  }
  console.log(failed ? String(failed)+" failed of "+tests.length : "all "+tests.length+" passed");
  process.exit(failed?1:0);
})();
