import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";

const root=process.cwd();
const read=p=>fs.readFileSync(path.join(root,p),"utf8");
const index=read("index.html"), admin=read("admin.html"), config=read("supabase-config.js"), sql=read("supabase-setup.sql");
JSON.parse(read("content.json"));
for (const file of ["index.html","admin.html"]) {
  const html=read(file);
  const ids=[...html.matchAll(/\bid=["']([^"']+)["']/g)].map(m=>m[1]);
  const duplicates=ids.filter((id,i)=>ids.indexOf(id)!==i);
  assert.deepEqual([...new Set(duplicates)],[],file+" contains duplicate IDs");
  for (const match of html.matchAll(/<(?:script|link)[^>]+(?:src|href)=["']\.\/([^"']+)["']/g)) {
    const asset=match[1].split(/[?#]/,1)[0];
    if (!asset.startsWith("http") && !asset.startsWith("#")) assert.ok(fs.existsSync(path.join(root,asset)),file+" references missing asset "+asset);
  }
}
for (const view of ["dashboard","game","content","media","analytics","system","news","updates","tasks"]) {
  assert.ok(admin.includes('data-view="'+view+'"'),"Missing admin nav item "+view);
  assert.ok(admin.includes('id="view-'+view+'"'),"Missing admin view "+view);
}
for (const id of ["gamesList","gameEditor","newsList","newsEditor","taskList","mediaGrid","analyticsChart","revisionList","serverActivity"]) {
  assert.ok(admin.includes('id="'+id+'"'),"Missing admin UI target "+id);
}
assert.ok(config.includes("SUPABASE_URL")&&config.includes("SUPABASE_ANON_KEY")&&config.includes("ADMIN_USER_ID"));
assert.ok(!config.includes("SUPABASE_SERVICE_ROLE_KEY")&&!config.includes("SUPABASE_SECRET_KEY"),"Secret key configuration must not be added to the browser config");
assert.ok(!sql.includes("YOUR_ADMIN_USER_UUID"));
for (const table of ["site_content","studio_games","studio_news","studio_game_updates","studio_tasks","media_assets","studio_activity","studio_revisions","studio_drafts","analytics_events"]) {
  assert.ok(sql.includes("alter table public."+table+" enable row level security"),"RLS missing for "+table);
}
assert.ok(sql.includes("64581f3a-7c17-478d-87c9-aa8499a6135a"),"Admin UID not bound in migration");
assert.ok(index.includes('rel="canonical" href="https://somnex.studio/"'));
console.log("SOMNEX validation passed: JSON, HTML IDs, local assets, admin modules, public config and RLS declarations.");
