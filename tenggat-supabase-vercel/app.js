const db = supabase.createClient(CONFIG.url, CONFIG.key);
const $ = (id) => document.getElementById(id);
const say = (text) => { $("msg").textContent = text; };
const check = ({ data, error }) => { if (error) { say("Gagal: " + error.message); throw error; } return data; };
const creds = () => ({ email: $("email").value.trim(), password: $("pass").value });

async function load() {
  const rows = check(await db.from("tasks").select("*").order("deadline", { nullsFirst: false }));
  $("list").replaceChildren(...rows.map((t) => {
    const li = document.createElement("li");
    li.className = t.done ? "done" : "";
    const box = Object.assign(document.createElement("input"), { type: "checkbox", checked: t.done, ariaLabel: "Selesai" });
    box.onchange = async () => { check(await db.from("tasks").update({ done: box.checked }).eq("id", t.id)); load(); };
    const text = document.createElement("span");
    text.textContent = t.title + (t.deadline ? " (" + t.deadline + ")" : "");
    const del = Object.assign(document.createElement("button"), { textContent: "Hapus" });
    del.onclick = async () => { check(await db.from("tasks").delete().eq("id", t.id)); load(); };
    li.append(box, text, del);
    return li;
  }));
  if (!rows.length) say("Belum ada tugas. Tambahkan yang pertama.");
}

db.auth.onAuthStateChange((_event, session) => setTimeout(() => {
  $("auth").hidden = !!session;
  $("app").hidden = !session;
  $("list").replaceChildren();
  $("who").textContent = session ? "Masuk sebagai " + session.user.email : "";
  if (session) load();
}));

$("login").onclick = async () => { say(""); check(await db.auth.signInWithPassword(creds())); };
$("signup").onclick = async () => {
  check(await db.auth.signUp({ ...creds(), options: { data: { full_name: $("name").value.trim() }, emailRedirectTo: location.origin } }));
  say("Cek email untuk konfirmasi, lalu masuk.");
};
$("add").onclick = async () => {
  check(await db.from("tasks").insert({ title: $("title").value, deadline: $("deadline").value || null }));
  $("title").value = ""; say(""); load();
};
$("logout").onclick = () => db.auth.signOut();
$("remove").onclick = async () => {
  if (!confirm("Hapus akun beserta semua tugas?")) return;
  check(await db.functions.invoke("delete-account"));
  await db.auth.signOut({ scope: "local" });
  say("Akun dihapus.");
};
