"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.createServantAccount = void 0;
const https_1 = require("firebase-functions/v2/https");
const app_1 = require("firebase-admin/app");
const firestore_1 = require("firebase-admin/firestore");
const auth_1 = require("firebase-admin/auth");
(0, app_1.initializeApp)();
const db = (0, firestore_1.getFirestore)();
const auth = (0, auth_1.getAuth)();
function isActiveUser(value) {
    if (typeof value === "boolean") {
        return value;
    }
    if (typeof value === "string") {
        return value.trim().toLowerCase() == "true";
    }
    return false;
}
exports.createServantAccount = (0, https_1.onCall)({ region: "us-central1" }, async (request) => {
    if (!request.auth) {
        throw new https_1.HttpsError("unauthenticated", "Login required.");
    }
    const callerUid = request.auth.uid;
    const callerDoc = await db.collection("users").doc(callerUid).get();
    const callerData = callerDoc.data();
    if (!callerData || !isActiveUser(callerData.active)) {
        throw new https_1.HttpsError("permission-denied", "Active owner account required.");
    }
    const callerRole = String(callerData.role ?? "").toLowerCase();
    if (callerRole !== "owner" && callerRole !== "admin") {
        throw new https_1.HttpsError("permission-denied", "Only owner/admin can create servant accounts.");
    }
    const input = request.data;
    const name = String(input.name ?? "").trim();
    const email = String(input.email ?? "").trim().toLowerCase();
    const password = String(input.password ?? "");
    if (!name) {
        throw new https_1.HttpsError("invalid-argument", "Name is required.");
    }
    if (!email || !email.includes("@")) {
        throw new https_1.HttpsError("invalid-argument", "A valid email is required.");
    }
    if (password.length < 6) {
        throw new https_1.HttpsError("invalid-argument", "Password must be at least 6 characters.");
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
            createdAt: firestore_1.FieldValue.serverTimestamp(),
            createdBy: callerUid,
        });
        return {
            uid: user.uid,
            email,
            role: "servant",
            message: "Servant account created.",
        };
    }
    catch (error) {
        const authError = error;
        const code = String(authError.code ?? "");
        if (code == "auth/email-already-exists") {
            throw new https_1.HttpsError("already-exists", "A user with this email already exists.");
        }
        if (code == "auth/invalid-password") {
            throw new https_1.HttpsError("invalid-argument", "Password must be at least 6 characters.");
        }
        if (code == "auth/invalid-email") {
            throw new https_1.HttpsError("invalid-argument", "A valid email is required.");
        }
        throw new https_1.HttpsError("internal", authError.message ?? "Unable to create servant account.", authError);
    }
});
//# sourceMappingURL=index.js.map