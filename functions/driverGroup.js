/**
 * Driver group creation with atomic shuttle number assignment and trial subscription.
 */

const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const { trialDaysForShuttleNumber, computeTrialDates } = require("./capabilities");

const SHUTTLE_REGISTRY_DOC = "config/shuttleRegistry";
const ALLOWED_CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

function generateGroupCode(length = 6) {
  let code = "";
  for (let i = 0; i < length; i++) {
    code += ALLOWED_CODE_CHARS.charAt(Math.floor(Math.random() * ALLOWED_CODE_CHARS.length));
  }
  return code;
}

async function isCodeUnique(db, code) {
  const snapshot = await db
    .collection("groups")
    .where("code", "==", code)
    .limit(1)
    .get();
  return snapshot.empty;
}

async function generateUniqueCode(db, maxAttempts = 10) {
  for (let i = 0; i < maxAttempts; i++) {
    const code = generateGroupCode();
    if (await isCodeUnique(db, code)) {
      return code;
    }
  }
  throw new HttpsError("internal", "code_generation_failed");
}

/**
 * Creates a driver group with atomic shuttle number and trial subscription.
 * 
 * Request data:
 * - serviceName: string (required)
 * - driverName: string (required)
 * 
 * Returns:
 * - groupId: string
 * - code: string
 * - shuttleNumber: number
 * - trialDays: number
 * - subscriptionStartDate: Timestamp
 * - subscriptionEndDate: Timestamp
 */
async function createDriverGroup(request) {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "auth_required");
  }

  const uid = request.auth.uid;
  const serviceName = String(request.data?.serviceName || "").trim();
  const driverName = String(request.data?.driverName || "").trim();

  if (!serviceName) {
    throw new HttpsError("invalid-argument", "service_name_required");
  }
  if (!driverName) {
    throw new HttpsError("invalid-argument", "driver_name_required");
  }

  const db = getFirestore();

  // Check if user already has a profile (already in a group)
  const userDoc = await db.collection("users").doc(uid).get();
  const existingUser = userDoc.data();
  
  if (existingUser?.groupID || existingUser?.primaryGroupID) {
    throw new HttpsError("already-exists", "already_in_group");
  }

  // Generate unique code
  const code = await generateUniqueCode(db);
  const groupId = db.collection("groups").doc().id;

  // Atomic transaction: increment shuttle number + check first-time driver + create group
  const result = await db.runTransaction(async (tx) => {
    // Get or create shuttle registry
    const registryRef = db.doc(SHUTTLE_REGISTRY_DOC);
    const registryDoc = await tx.get(registryRef);
    
    let nextNumber = 1;
    if (registryDoc.exists) {
      nextNumber = (registryDoc.data()?.nextNumber || 1);
    }

    // Check if first-time driver (hasEverCreatedGroup flag)
    const isFirstTimeDriver = !existingUser?.hasEverCreatedGroup;
    
    // Calculate trial days
    const trialDays = trialDaysForShuttleNumber(nextNumber, isFirstTimeDriver);
    const { startDate, endDate } = computeTrialDates(trialDays);

    // Update registry
    tx.set(registryRef, { nextNumber: nextNumber + 1 }, { merge: true });

    // Create group document
    const groupRef = db.collection("groups").doc(groupId);
    tx.set(groupRef, {
      name: serviceName,
      code: code,
      driverMemberID: uid,
      shuttleNumber: nextNumber,
      trialDaysGranted: trialDays,
      subscriptionStartDate: startDate,
      subscriptionEndDate: endDate,
      subscriptionSource: "trial",
      createdAt: FieldValue.serverTimestamp(),
    });

    // Create driver member document
    const memberRef = groupRef.collection("members").doc(uid);
    tx.set(memberRef, {
      userID: uid,
      name: driverName,
      role: "driver",
      joinedAt: FieldValue.serverTimestamp(),
    });

    // Create/update user profile
    const userRef = db.collection("users").doc(uid);
    tx.set(userRef, {
      memberID: uid,
      name: driverName,
      role: "driver",
      groupID: groupId,
      primaryGroupID: groupId,
      groupIDs: FieldValue.arrayUnion(groupId),
      activeGroupIDs: FieldValue.arrayUnion(groupId),
      groupCode: code,
      groupName: serviceName,
      hasEverCreatedGroup: true,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });

    return {
      groupId,
      code,
      shuttleNumber: nextNumber,
      trialDays,
      subscriptionStartDate: startDate,
      subscriptionEndDate: endDate,
    };
  });

  console.log("[createDriverGroup] created", {
    uid,
    groupId: result.groupId,
    shuttleNumber: result.shuttleNumber,
    trialDays: result.trialDays,
  });

  return result;
}

/**
 * Get group capabilities for client.
 * Returns hasFullFeatures, daysRemaining, isExpiringSoon.
 */
async function getGroupCapabilities(request) {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "auth_required");
  }

  const groupId = String(request.data?.groupId || "").trim();
  if (!groupId) {
    throw new HttpsError("invalid-argument", "group_id_required");
  }

  const db = getFirestore();
  const groupDoc = await db.collection("groups").doc(groupId).get();
  
  if (!groupDoc.exists) {
    throw new HttpsError("not-found", "group_not_found");
  }

  const { hasFullFeatures, daysRemaining, isExpiringSoon } = require("./capabilities");
  const groupData = groupDoc.data();

  return {
    hasFullFeatures: hasFullFeatures(groupData),
    daysRemaining: daysRemaining(groupData),
    isExpiringSoon: isExpiringSoon(groupData),
    shuttleNumber: groupData.shuttleNumber || null,
    subscriptionSource: groupData.subscriptionSource || null,
  };
}

module.exports = {
  createDriverGroup,
  getGroupCapabilities,
};
