const admin = require("firebase-admin");

function getPrivateKey() {
  const privateKey = process.env.FIREBASE_PRIVATE_KEY;

  if (!privateKey) {
    throw new Error("Missing FIREBASE_PRIVATE_KEY environment variable.");
  }

  return privateKey.replace(/\\n/g, "\n");
}

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert({
      projectId: process.env.FIREBASE_PROJECT_ID,
      clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
      privateKey: getPrivateKey(),
    }),
  });
}

const db = admin.firestore();
const auth = admin.auth();

function sendJson(res, statusCode, payload) {
  res.status(statusCode).setHeader("Content-Type", "application/json");
  res.end(JSON.stringify(payload));
}

function isActiveUser(value) {
  if (typeof value === "boolean") {
    return value;
  }

  if (typeof value === "string") {
    return value.trim().toLowerCase() === "true";
  }

  return false;
}

async function verifyOwnerRequest(req) {
  const authHeader = req.headers.authorization || "";
  const prefix = "Bearer ";

  if (!authHeader.startsWith(prefix)) {
    throw new Error("Missing Firebase ID token.");
  }

  const idToken = authHeader.slice(prefix.length).trim();
  if (!idToken) {
    throw new Error("Missing Firebase ID token.");
  }

  const decoded = await auth.verifyIdToken(idToken);
  const callerUid = decoded.uid;
  const callerDoc = await db.collection("users").doc(callerUid).get();
  const callerData = callerDoc.data();

  if (!callerData || !isActiveUser(callerData.active)) {
    throw new Error("Active owner account required.");
  }

  const callerRole = String(callerData.role ?? "").trim().toLowerCase();
  if (callerRole !== "owner" && callerRole !== "admin") {
    throw new Error("Only owner/admin can create servant accounts.");
  }

  return { callerUid };
}

module.exports = async function handler(req, res) {
  if (req.method !== "POST") {
    return sendJson(res, 405, { error: "Method not allowed." });
  }

  try {
    const { callerUid } = await verifyOwnerRequest(req);
    const { name, email, password } = req.body || {};

    const trimmedName = String(name ?? "").trim();
    const trimmedEmail = String(email ?? "").trim().toLowerCase();
    const rawPassword = String(password ?? "");

    if (!trimmedName) {
      return sendJson(res, 400, { error: "Name is required." });
    }

    if (!trimmedEmail || !trimmedEmail.includes("@")) {
      return sendJson(res, 400, { error: "A valid email is required." });
    }

    if (rawPassword.length < 6) {
      return sendJson(res, 400, { error: "Password must be at least 6 characters." });
    }

    const user = await auth.createUser({
      displayName: trimmedName,
      email: trimmedEmail,
      password: rawPassword,
      emailVerified: true,
    });

    await db.collection("users").doc(user.uid).set({
      uid: user.uid,
      name: trimmedName,
      email: trimmedEmail,
      role: "servant",
      active: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      createdBy: callerUid,
    });

    return sendJson(res, 200, {
      uid: user.uid,
      email: trimmedEmail,
      role: "servant",
      message: "Servant account created.",
    });
  } catch (error) {
    const code = String(error && error.code ? error.code : "");
    if (code === "auth/email-already-exists") {
      return sendJson(res, 409, { error: "A user with this email already exists." });
    }

    if (code === "auth/invalid-email") {
      return sendJson(res, 400, { error: "A valid email is required." });
    }

    if (code === "auth/invalid-password") {
      return sendJson(res, 400, { error: "Password must be at least 6 characters." });
    }

    if (error && typeof error.message === "string" && error.message) {
      const statusCode = error.message.includes("owner") || error.message.includes("token")
          ? 403
          : 500;
      return sendJson(res, statusCode, { error: error.message });
    }

    return sendJson(res, 500, { error: "Unable to create servant account." });
  }
};
