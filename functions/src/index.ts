import { onCall, HttpsError } from "firebase-functions/v2/https";
import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { getAuth } from "firebase-admin/auth";

initializeApp();

const db = getFirestore();
const auth = getAuth();

function isActiveUser(value: unknown): boolean {
  if (typeof value === "boolean") {
    return value;
  }

  if (typeof value === "string") {
    return value.trim().toLowerCase() == "true";
  }

  return false;
}

export const createServantAccount = onCall({ region: "us-central1" }, async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Login required.");
  }

  const callerUid = request.auth.uid;
  const callerDoc = await db.collection("users").doc(callerUid).get();
  const callerData = callerDoc.data();

  if (!callerData || !isActiveUser(callerData.active)) {
    throw new HttpsError("permission-denied", "Active owner account required.");
  }

  const callerRole = String(callerData.role ?? "").toLowerCase();
  if (callerRole !== "owner" && callerRole !== "admin") {
    throw new HttpsError("permission-denied", "Only owner/admin can create servant accounts.");
  }

  const input = request.data as {
    name?: unknown;
    email?: unknown;
    password?: unknown;
  };

  const name = String(input.name ?? "").trim();
  const email = String(input.email ?? "").trim().toLowerCase();
  const password = String(input.password ?? "");

  if (!name) {
    throw new HttpsError("invalid-argument", "Name is required.");
  }

  if (!email || !email.includes("@")) {
    throw new HttpsError("invalid-argument", "A valid email is required.");
  }

  if (password.length < 6) {
    throw new HttpsError("invalid-argument", "Password must be at least 6 characters.");
  }

  try {
    const user = await auth.createUser({
      displayName: name,
      email,
      password,
      emailVerified: true,
    });

    await db.collection("users").doc(user.uid).set({
      uid: user.uid,
      name,
      email,
      role: "servant",
      active: true,
      createdAt: FieldValue.serverTimestamp(),
      createdBy: callerUid,
    });

    return {
      uid: user.uid,
      email,
      role: "servant",
      message: "Servant account created.",
    };
  } catch (error) {
    const authError = error as { code?: string; message?: string };
    const code = String(authError.code ?? "");

    if (code == "auth/email-already-exists") {
      throw new HttpsError("already-exists", "A user with this email already exists.");
    }

    if (code == "auth/invalid-password") {
      throw new HttpsError("invalid-argument", "Password must be at least 6 characters.");
    }

    if (code == "auth/invalid-email") {
      throw new HttpsError("invalid-argument", "A valid email is required.");
    }

    throw new HttpsError(
      "internal",
      authError.message ?? "Unable to create servant account.",
      authError,
    );
  }
});
