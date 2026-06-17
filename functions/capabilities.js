/**
 * Subscription capabilities — determines full vs minimal feature access.
 * No grace period; enforcement is strict based on subscriptionEndDate.
 */

const { Timestamp } = require("firebase-admin/firestore");

/** Trial days by shuttle number tier */
const TRIAL_TIERS = [
  { maxNumber: 5, days: 30 },   // 1-5: 1 month
  { maxNumber: 10, days: 14 },  // 6-10: 2 weeks
  { maxNumber: Infinity, days: 7 }, // 11+: 1 week
];

/** First-time driver always gets 30 days regardless of shuttleNumber */
const FIRST_TIME_DRIVER_TRIAL_DAYS = 30;

function istanbulStartOfDay(reference = new Date()) {
  const key = reference.toLocaleDateString("en-CA", { timeZone: "Europe/Istanbul" });
  return new Date(`${key}T00:00:00+03:00`);
}

function addDays(date, days) {
  const copy = new Date(date.getTime());
  copy.setUTCDate(copy.getUTCDate() + days);
  return copy;
}

/**
 * Determine trial days for a new group.
 * @param {number} shuttleNumber - Global shuttle number (1-based)
 * @param {boolean} isFirstTimeDriver - True if user has never created a group
 */
function trialDaysForShuttleNumber(shuttleNumber, isFirstTimeDriver) {
  if (isFirstTimeDriver) {
    return FIRST_TIME_DRIVER_TRIAL_DAYS;
  }
  for (const tier of TRIAL_TIERS) {
    if (shuttleNumber <= tier.maxNumber) {
      return tier.days;
    }
  }
  return 7;
}

/**
 * Check if group has full features (subscription active).
 * @param {object} groupData - Firestore group document data
 * @returns {boolean}
 */
function hasFullFeatures(groupData) {
  if (!groupData) return false;
  
  const endDate = groupData.subscriptionEndDate?.toDate?.() 
    || (groupData.subscriptionEndDate instanceof Date ? groupData.subscriptionEndDate : null);
  
  if (!endDate) return false;
  
  const today = istanbulStartOfDay();
  const endDay = istanbulStartOfDay(endDate);
  
  return endDay >= today;
}

/**
 * Get days remaining until subscription ends.
 * @param {object} groupData - Firestore group document data
 * @returns {number|null} - Days remaining, or null if no subscription
 */
function daysRemaining(groupData) {
  if (!groupData) return null;
  
  const endDate = groupData.subscriptionEndDate?.toDate?.()
    || (groupData.subscriptionEndDate instanceof Date ? groupData.subscriptionEndDate : null);
  
  if (!endDate) return null;
  
  const today = istanbulStartOfDay();
  const endDay = istanbulStartOfDay(endDate);
  
  const diffMs = endDay.getTime() - today.getTime();
  return Math.floor(diffMs / (1000 * 60 * 60 * 24));
}

/**
 * Check if subscription is expiring soon (within 2 days).
 * @param {object} groupData - Firestore group document data
 * @returns {boolean}
 */
function isExpiringSoon(groupData) {
  const days = daysRemaining(groupData);
  return days !== null && days >= 0 && days <= 2;
}

/**
 * Compute subscription dates for a new trial.
 * @param {number} trialDays - Number of trial days
 * @returns {{ startDate: Timestamp, endDate: Timestamp }}
 */
function computeTrialDates(trialDays) {
  const today = istanbulStartOfDay();
  const endDate = addDays(today, trialDays);
  return {
    startDate: Timestamp.fromDate(today),
    endDate: Timestamp.fromDate(endDate),
  };
}

module.exports = {
  TRIAL_TIERS,
  FIRST_TIME_DRIVER_TRIAL_DAYS,
  trialDaysForShuttleNumber,
  hasFullFeatures,
  daysRemaining,
  isExpiringSoon,
  computeTrialDates,
  istanbulStartOfDay,
  addDays,
};
