const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { FieldValue, Timestamp, getFirestore } = require("firebase-admin/firestore");

const WEEKLY_TARGET = 50;
const MONTHLY_TARGET = 99;
const ANNUAL_TARGET = 999;
const WEEKLY_DAYS = 7;
const MONTHLY_DAYS = 30;
const ANNUAL_DAYS = 365;

function istanbulStartOfDay(reference = new Date()) {
  const parts = reference.toLocaleDateString("en-CA", { timeZone: "Europe/Istanbul" }).split("-");
  return new Date(Date.UTC(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2])));
}

function addDays(date, days) {
  const next = new Date(date.getTime());
  next.setUTCDate(next.getUTCDate() + days);
  return next;
}

function allowedContributionAmount(productId) {
  const match = String(productId || "").match(/\.pool\.(\d+)$/);
  if (!match) return null;
  const amount = Number.parseInt(match[1], 10);
  const allowed = [50, 100, 250, 500, 1000];
  return allowed.includes(amount) ? amount : null;
}

async function assertGroupMember(db, groupId, uid) {
  const groupRef = db.collection("groups").doc(groupId);
  const groupSnap = await groupRef.get();

  if (!groupSnap.exists) {
    throw new HttpsError("not-found", "group_not_found");
  }

  const memberSnap = await groupRef.collection("members").doc(uid).get();
  if (memberSnap.exists) {
    return { groupRef, groupSnap, memberDoc: memberSnap };
  }

  const membersByUserID = await groupRef.collection("members")
    .where("userID", "==", uid)
    .limit(1)
    .get();
  if (!membersByUserID.empty) {
    return { groupRef, groupSnap, memberDoc: membersByUserID.docs[0] };
  }

  throw new HttpsError("permission-denied", "not_group_member");
}

async function resolveMemberName(db, groupRef, uid) {
  const memberSnap = await groupRef.collection("members").doc(uid).get();
  if (memberSnap.exists) {
    return String(memberSnap.data()?.name || "").trim() || "—";
  }

  const membersByUserID = await groupRef.collection("members")
    .where("userID", "==", uid)
    .limit(1)
    .get();
  if (!membersByUserID.empty) {
    return String(membersByUserID.docs[0].data()?.name || "").trim() || "—";
  }

  return "—";
}

function resolvePoolMode(data) {
  if (data.poolMode === "annual") return "annual";
  if (data.poolMode === "weekly") return "weekly";
  return "monthly";
}

function resolvePoolTarget(data, poolMode) {
  if (Number.isFinite(data.poolTarget)) {
    return Number(data.poolTarget);
  }
  switch (poolMode) {
    case "annual":
      return ANNUAL_TARGET;
    case "weekly":
      return WEEKLY_TARGET;
    default:
      return MONTHLY_TARGET;
  }
}

function extensionDaysForMode(poolMode) {
  switch (poolMode) {
    case "annual":
      return ANNUAL_DAYS;
    case "weekly":
      return WEEKLY_DAYS;
    default:
      return MONTHLY_DAYS;
  }
}

function computeSubscriptionDates(
  existingData,
  poolMode,
  periodCount = 1,
  today = istanbulStartOfDay()
) {
  const extensionDaysPerPeriod = extensionDaysForMode(poolMode);
  const totalExtensionDays = extensionDaysPerPeriod * Math.max(1, periodCount);
  const existingEnd = existingData.subscriptionEndDate?.toDate?.();
  let startDate = existingData.subscriptionStartDate?.toDate?.() || today;

  if (existingEnd) {
    const existingEndDay = istanbulStartOfDay(existingEnd);
    const base = existingEndDay >= today ? existingEndDay : today;
    return {
      startDate,
      endDate: addDays(base, totalExtensionDays),
    };
  }

  return {
    startDate: today,
    endDate: addDays(today, totalExtensionDays),
  };
}

function applyPoolCredit(groupData, poolMode, totalCollected) {
  const poolTarget = resolvePoolTarget(groupData, poolMode);
  const fullPeriods = Math.floor(totalCollected / poolTarget);
  const remainder = totalCollected % poolTarget;

  if (fullPeriods <= 0) {
    return {
      activated: false,
      poolCollected: totalCollected,
      subscriptionStartDate: null,
      subscriptionEndDate: null,
    };
  }

  const dates = computeSubscriptionDates(groupData, poolMode, fullPeriods);
  return {
    activated: true,
    poolCollected: remainder,
    subscriptionStartDate: dates.startDate,
    subscriptionEndDate: dates.endDate,
  };
}

function targetForPoolMode(poolMode) {
  switch (poolMode) {
    case "annual":
      return ANNUAL_TARGET;
    case "weekly":
      return WEEKLY_TARGET;
    default:
      return MONTHLY_TARGET;
  }
}

async function purchasePoolMembership(request) {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "auth_required");
  }

  const groupId = String(request.data?.groupId || "").trim();
  const poolMode = String(request.data?.poolMode || "").trim();

  if (!groupId || !["weekly", "monthly", "annual"].includes(poolMode)) {
    throw new HttpsError("invalid-argument", "invalid_pool_membership_payload");
  }

  const db = getFirestore();
  const uid = request.auth.uid;
  const { groupRef } = await assertGroupMember(db, groupId, uid);
  const poolTarget = targetForPoolMode(poolMode);

  return db.runTransaction(async (tx) => {
    const freshGroup = await tx.get(groupRef);
    const groupData = freshGroup.data() || {};
    const poolCollected = groupData.poolCollected || 0;

    if (poolCollected < poolTarget) {
      throw new HttpsError("failed-precondition", "insufficient_pool_balance");
    }

    const dates = computeSubscriptionDates(groupData, poolMode, 1);
    const updates = {
      poolCollected: poolCollected - poolTarget,
      poolMode,
      poolTarget,
      poolUpdatedAt: FieldValue.serverTimestamp(),
      subscriptionStartDate: Timestamp.fromDate(dates.startDate),
      subscriptionEndDate: Timestamp.fromDate(dates.endDate),
      subscriptionUpdatedAt: FieldValue.serverTimestamp(),
    };

    tx.set(groupRef, updates, { merge: true });

    return {
      success: true,
      activated: true,
      poolCollected: updates.poolCollected,
      poolTarget,
      poolMode,
      subscriptionEndDate: updates.subscriptionEndDate,
    };
  });
}

async function recordPoolIAP(request) {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "auth_required");
  }

  const groupId = String(request.data?.groupId || "").trim();
  const productId = String(request.data?.productId || "").trim();
  const transactionId = String(request.data?.transactionId || "").trim();
  const contributionAmount = allowedContributionAmount(productId);

  if (!groupId || !productId || !transactionId || !contributionAmount) {
    throw new HttpsError("invalid-argument", "invalid_pool_payment_payload");
  }

  const db = getFirestore();
  const uid = request.auth.uid;
  const { groupRef } = await assertGroupMember(db, groupId, uid);
  const memberName = await resolveMemberName(db, groupRef, uid);
  const txRef = groupRef.collection("poolIAPTransactions").doc(transactionId);

  return db.runTransaction(async (tx) => {
    const [existingTx, freshGroup] = await Promise.all([
      tx.get(txRef),
      tx.get(groupRef),
    ]);

    if (existingTx.exists) {
      const groupData = freshGroup.data() || {};
      return {
        success: true,
        duplicate: true,
        poolCollected: groupData.poolCollected || 0,
        poolTarget: resolvePoolTarget(groupData, resolvePoolMode(groupData)),
      };
    }

    const groupData = freshGroup.data() || {};
    const poolCollected = (groupData.poolCollected || 0) + contributionAmount;
    const poolMode = resolvePoolMode(groupData);
    const poolTarget = resolvePoolTarget(groupData, poolMode);

    const updates = {
      poolCollected,
      poolUpdatedAt: FieldValue.serverTimestamp(),
    };

    tx.set(groupRef, updates, { merge: true });
    tx.set(txRef, {
      uid,
      memberName,
      productId,
      contributionAmount,
      createdAt: FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      activated: false,
      poolCollected: updates.poolCollected,
      poolTarget,
      subscriptionEndDate: groupData.subscriptionEndDate || null,
    };
  });
}

async function listPoolContributions(request) {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "auth_required");
  }

  const groupId = String(request.data?.groupId || "").trim();
  if (!groupId) {
    throw new HttpsError("invalid-argument", "invalid_pool_contributions_payload");
  }

  const db = getFirestore();
  const uid = request.auth.uid;
  const { groupRef } = await assertGroupMember(db, groupId, uid);

  const snapshot = await groupRef.collection("poolIAPTransactions").get();

  const totalsByUID = new Map();
  for (const doc of snapshot.docs) {
    const data = doc.data() || {};
    const payerUID = String(data.uid || doc.id);
    const amount = Number(data.contributionAmount) || 0;
    if (!totalsByUID.has(payerUID)) {
      totalsByUID.set(payerUID, {
        uid: payerUID,
        memberName: String(data.memberName || "").trim(),
        totalAmount: 0,
      });
    }
    const entry = totalsByUID.get(payerUID);
    entry.totalAmount += amount;
    if (!entry.memberName && data.memberName) {
      entry.memberName = String(data.memberName).trim();
    }
  }

  const contributions = await Promise.all(
    [...totalsByUID.values()].map(async (entry) => {
      let memberName = entry.memberName;
      if (!memberName) {
        memberName = await resolveMemberName(db, groupRef, entry.uid);
      }
      return {
        id: entry.uid,
        memberName: memberName || "—",
        amount: entry.totalAmount,
      };
    })
  );

  contributions.sort((left, right) => right.amount - left.amount);

  return {
    success: true,
    contributions,
  };
}

module.exports = {
  recordPoolIAP,
  purchasePoolMembership,
  listPoolContributions,
};
