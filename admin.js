
const defaults = {
  studioName: "SOMNEX STUDIOS",
  tagline: "WE CREATE WORLDS THAT STAY WITH YOU.",
  heroTitle: "STEP INTO THE UNKNOWN.",
  heroText: "Independent game development. Atmospheric worlds, unsettling stories and immersive horror experiences.",
  gameTitle: "UNTITLED HORROR PROJECT",
  gameSubtitle: "A psychological horror experience in development.",
  gameDescription: "A place that should feel familiar. A silence that feels wrong. We are developing an original horror experience in Unity, focused on atmosphere, exploration and environmental storytelling. The story, title and final gameplay details are still being developed.",
  genre: "Psychological horror",
  engine: "Unity",
  platform: "To be announced",
  status: "IN DEVELOPMENT",
  progress: 10,
  progressNote: "Early development. The first playable prototype is not available yet.",
  devlogTitle: "THE FIRST STEPS",
  devlogText: "SOMNEX STUDIOS is taking shape. We are building the foundations of our first horror project and will share real development milestones here.",
  contactText: "For studio enquiries and future announcements, check back soon.",
  contactEmail: "",
  screenshots: []
};

const cfg = window.SOMNEX_CONFIG || {};

const form = document.getElementById("editor");
const msg = document.getElementById("message");
const progress = document.getElementById("progress");
const out = document.getElementById("progressOutput");

const loginPanel = document.getElementById("loginPanel");
const editorPanel = document.getElementById("editorPanel");
const emailInput = document.getElementById("adminEmail");
const passwordInput = document.getElementById("adminPassword");

let supabase = null;
let published = { ...defaults };
let currentUser = null;

const configured =
  cfg.SUPABASE_URL?.startsWith("https://") &&
  !cfg.SUPABASE_URL.includes("PASTE_") &&
  cfg.SUPABASE_ANON_KEY &&
  !cfg.SUPABASE_ANON_KEY.includes("PASTE_") &&
  cfg.ADMIN_USER_ID &&
  !cfg.ADMIN_USER_ID.includes("PASTE_");

function say(message) {
  if (msg) msg.textContent = message;
}

function showEditor(user) {
  currentUser = user;

  const isAdmin = user?.id === cfg.ADMIN_USER_ID;

  loginPanel.hidden = true;
  editorPanel.hidden = !isAdmin;

  document.getElementById("signedInAs").textContent =
    user?.email || "";

  document.getElementById("notAdmin").hidden = isAdmin;

  if (!isAdmin) {
    say("This account is not authorized to access the studio editor.");
  }
}

function fill(data) {
  Object.keys(data).forEach(key => {
    const element = form.elements.namedItem(key);

    if (element) {
      element.value = data[key] ?? "";
    }
  });

  out.value = (progress.value || 0) + "%";
}

async function loadPublished() {
  const { data, error } = await supabase
    .from("site_content")
    .select("content")
    .eq("id", "main")
    .maybeSingle();

  if (error) throw error;

  if (data?.content) {
    published = {
      ...defaults,
      ...data.content
    };
  } else {
    published = { ...defaults };
  }

  fill(published);
}

function values() {
  const data = { ...published };

  for (const element of form.elements) {
    if (element.name) {
      data[element.name] =
        element.name === "progress"
          ? Number(element.value)
          : element.value;
    }
  }

  return data;
}

async function init() {
  if (!configured) {
    document.getElementById("setupWarning").hidden = false;
    document.getElementById("loginForm").hidden = true;
    return;
  }

  try {
    const { createClient } = await import(
      "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm"
    );

    supabase = createClient(
      cfg.SUPABASE_URL,
      cfg.SUPABASE_ANON_KEY,
      {
        auth: {
          persistSession: true,
          autoRefreshToken: true,
          detectSessionInUrl: true
        }
      }
    );

    const {
      data: { session },
      error
    } = await supabase.auth.getSession();

    if (error) throw error;

    if (session) {
      showEditor(session.user);

      if (session.user.id === cfg.ADMIN_USER_ID) {
        await loadPublished();
      }
    } else {
      loginPanel.hidden = false;
      editorPanel.hidden = true;
    }

    supabase.auth.onAuthStateChange((event, session) => {
      if (session) {
        showEditor(session.user);

        if (session.user.id === cfg.ADMIN_USER_ID) {
          loadPublished().catch(error => {
            say("Could not load content: " + error.message);
          });
        }
      } else {
        currentUser = null;
        loginPanel.hidden = false;
        editorPanel.hidden = true;
      }
    });

  } catch (error) {
    say("Could not initialize secure admin: " + error.message);
  }
}

// Progress slider
progress.addEventListener("input", () => {
  out.value = progress.value + "%";
});

// EMAIL + PASSWORD LOGIN
document.getElementById("loginForm").addEventListener("submit", async event => {
  event.preventDefault();

  if (!supabase) {
    say("Supabase is not initialized.");
    return;
  }

  const email = emailInput.value.trim();
  const password = passwordInput.value;

  if (!email || !password) {
    say("Enter your email and password.");
    return;
  }

  say("Signing in...");

  const { data, error } = await supabase.auth.signInWithPassword({
    email,
    password
  });

  if (error) {
    say("Sign-in failed: " + error.message);
    return;
  }

  if (data.user.id !== cfg.ADMIN_USER_ID) {
    await supabase.auth.signOut();
    say("This account is not authorized.");
    return;
  }

  say("Successfully signed in.");

  try {
    await loadPublished();
  } catch (error) {
    say("Signed in, but could not load content: " + error.message);
  }
});

// LOGOUT
document.getElementById("logout").addEventListener("click", async () => {
  if (!supabase) return;

  await supabase.auth.signOut();
  location.reload();
});

// SAVE / PUBLISH CONTENT
document.getElementById("saveRemote").addEventListener("click", async () => {
  if (!currentUser || currentUser.id !== cfg.ADMIN_USER_ID) {
    say("Not authorized.");
    return;
  }

  const data = values();

  say("Publishing securely...");

  const { error } = await supabase
    .from("site_content")
    .upsert(
      {
        id: "main",
        content: data,
        updated_at: new Date().toISOString()
      },
      {
        onConflict: "id"
      }
    );

  if (error) {
    say("Save blocked: " + error.message);
    return;
  }

  published = { ...data };

  say("Published! The public website will load the updated content.");
});

// DOWNLOAD BACKUP
document.getElementById("download").addEventListener("click", () => {
  const data = values();

  const blob = new Blob(
    [JSON.stringify(data, null, 2)],
    { type: "application/json" }
  );

  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");

  link.href = url;
  link.download = "content.json";
  link.click();

  URL.revokeObjectURL(url);

  say("Backup exported. This does not publish changes.");
});

// RESET FORM
document.getElementById("reset").addEventListener("click", async () => {
  try {
    await loadPublished();
    say("Loaded the currently published version.");
  } catch (error) {
    say("Could not reload: " + error.message);
  }
});

// START APPLICATION
init();
