const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();

async function requireOwner(auth) {
  if (!auth || !auth.uid) {
    throw new HttpsError("unauthenticated", "Sign in first.");
  }

  const ownerSnap = await db.collection("users").doc(auth.uid).get();
  if (!ownerSnap.exists) {
    throw new HttpsError("permission-denied", "Owner profile not found.");
  }

  const owner = ownerSnap.data();
  if (
    owner.role !== "owner" ||
    owner.active !== true ||
    !owner.businessId
  ) {
    throw new HttpsError(
      "permission-denied",
      "Only an active business owner can perform this action."
    );
  }

  return {
    uid: auth.uid,
    ...owner,
  };
}

exports.createWorkerAccount = onCall(async (request) => {
  const owner = await requireOwner(request.auth);
  const data = request.data || {};

  const name = String(data.name || "").trim();
  const email = String(data.email || "").trim().toLowerCase();
  const temporaryPassword = String(data.temporaryPassword || "");
  const role = String(data.role || "cashier");
  const shopIds = Array.isArray(data.shopIds)
    ? data.shopIds.map(String)
    : [];

  if (!name || !email || temporaryPassword.length < 6) {
    throw new HttpsError(
      "invalid-argument",
      "Name, valid email and a 6+ character temporary password are required."
    );
  }

  if (!["cashier", "manager"].includes(role)) {
    throw new HttpsError(
      "invalid-argument",
      "Worker role must be cashier or manager."
    );
  }

  if (shopIds.length === 0) {
    throw new HttpsError(
      "invalid-argument",
      "Assign at least one shop."
    );
  }

  // Verify every requested shop belongs to this owner's business.
  const businessRef = db.collection("businesses").doc(owner.businessId);

  for (const shopId of shopIds) {
    const shopSnap = await businessRef.collection("shops").doc(shopId).get();
    if (!shopSnap.exists) {
      throw new HttpsError(
        "permission-denied",
        "One or more selected shops do not belong to your business."
      );
    }
  }

  let createdUser = null;

  try {
    createdUser = await admin.auth().createUser({
      email,
      password: temporaryPassword,
      displayName: name,
      disabled: false,
    });

    await db.collection("users").doc(createdUser.uid).set({
      uid: createdUser.uid,
      name,
      email,
      role,
      active: true,
      businessId: owner.businessId,
      ownerId: owner.uid,
      shopIds,
      mustChangePassword: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      uid: createdUser.uid,
      email,
      role,
      shopIds,
    };
  } catch (error) {
    // Avoid orphaning an Authentication user if Firestore creation fails.
    if (createdUser) {
      try {
        await admin.auth().deleteUser(createdUser.uid);
      } catch (_) {}
    }

    if (error.code === "auth/email-already-exists") {
      throw new HttpsError(
        "already-exists",
        "A Firebase account already uses this email."
      );
    }

    throw new HttpsError(
      "internal",
      error.message || "Could not create worker account."
    );
  }
});

exports.setWorkerActive = onCall(async (request) => {
  const owner = await requireOwner(request.auth);
  const data = request.data || {};

  const workerUid = String(data.workerUid || "");
  const active = data.active === true;

  if (!workerUid) {
    throw new HttpsError("invalid-argument", "workerUid is required.");
  }

  const workerRef = db.collection("users").doc(workerUid);
  const workerSnap = await workerRef.get();

  if (!workerSnap.exists) {
    throw new HttpsError("not-found", "Worker not found.");
  }

  const worker = workerSnap.data();

  if (
    worker.businessId !== owner.businessId ||
    worker.role === "owner"
  ) {
    throw new HttpsError(
      "permission-denied",
      "You cannot manage this account."
    );
  }

  await admin.auth().updateUser(workerUid, {
    disabled: !active,
  });

  await workerRef.update({
    active,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return {
    workerUid,
    active,
  };
});
