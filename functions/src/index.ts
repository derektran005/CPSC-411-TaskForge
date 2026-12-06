
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { initializeApp } from "firebase-admin/app";
import {
  getFirestore,
  FieldValue
} from "firebase-admin/firestore";

initializeApp();

const db = getFirestore();

// Keep this region consistent with the iOS Functions client.
const REGION = "us-central1";

const ATTACK_COST = 50;
const ATTACK_DAMAGE = 25;
const DEFEND_COST = 30;

const TASK_REWARDS: Record<string, number> = {
  easy: 10,
  medium: 25,
  hard: 50
};

// MARK: - Authentication

function requireUser(request: { auth?: { uid: string } | null }): string {
  const uid = request.auth?.uid;

  if (!uid) {
    throw new HttpsError(
      "unauthenticated",
      "You must be logged in to perform this action."
    );
  }

  return uid;
}

// MARK: - Complete Task

export const completeTask = onCall(
  { region: REGION },
  async (request) => {

    const uid = requireUser(request);

    const data = request.data as {
      taskId?: unknown;
    };

    if (
      typeof data.taskId !== "string" ||
      data.taskId.trim().length === 0
    ) {
      throw new HttpsError(
        "invalid-argument",
        "A valid task ID is required."
      );
    }

    const taskId = data.taskId.trim();

    const userRef = db.collection("users").doc(uid);
    const taskRef = userRef.collection("tasks").doc(taskId);

    return db.runTransaction(async (transaction) => {

      const userSnapshot = await transaction.get(userRef);
      const taskSnapshot = await transaction.get(taskRef);

      if (!userSnapshot.exists) {
        throw new HttpsError(
          "not-found",
          "Player profile not found."
        );
      }

      if (!taskSnapshot.exists) {
        throw new HttpsError(
          "not-found",
          "Task not found."
        );
      }

      const userData = userSnapshot.data()!;
      const taskData = taskSnapshot.data()!;

      if (taskData.isCompleted === true) {
        throw new HttpsError(
          "already-exists",
          "This task has already been completed."
        );
      }

      const reward = TASK_REWARDS[taskData.priority];

      if (!reward) {
        throw new HttpsError(
          "failed-precondition",
          "The task has an invalid priority."
        );
      }

      const currentPoints = Number(userData.points ?? 0);
      const currentExperience = Number(userData.experience ?? 0);

      if (
        !Number.isSafeInteger(currentPoints) ||
        !Number.isSafeInteger(currentExperience) ||
        currentPoints < 0 ||
        currentExperience < 0
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Player statistics are invalid."
        );
      }

      const newPoints = currentPoints + reward;
      const newExperience = currentExperience + reward;
      const newLevel = Math.floor(newExperience / 1000) + 1;

      // Complete the task.
      transaction.update(taskRef, {
        isCompleted: true,
        completedAt: FieldValue.serverTimestamp()
      });

      // Award points and experience.
      transaction.update(userRef, {
        points: newPoints,
        experience: newExperience,
        level: newLevel,
        updatedAt: FieldValue.serverTimestamp()
      });

      return {
        success: true,
        reward,
        points: newPoints,
        experience: newExperience,
        level: newLevel
      };
    });
  }
);

// MARK: - Attack Player

export const attackPlayer = onCall(
  { region: REGION },
  async (request) => {

    const attackerUID = requireUser(request);

    const data = request.data as {
      targetUserID?: unknown;
    };

    if (
      typeof data.targetUserID !== "string" ||
      data.targetUserID.trim().length === 0
    ) {
      throw new HttpsError(
        "invalid-argument",
        "A valid target player ID is required."
      );
    }

    const targetUID = data.targetUserID.trim();

    if (attackerUID === targetUID) {
      throw new HttpsError(
        "invalid-argument",
        "You cannot attack yourself."
      );
    }

    const attackerRef = db.collection("users").doc(attackerUID);
    const targetRef = db.collection("users").doc(targetUID);

    return db.runTransaction(async (transaction) => {

      const attackerSnapshot = await transaction.get(attackerRef);
      const targetSnapshot = await transaction.get(targetRef);

      if (!attackerSnapshot.exists || !targetSnapshot.exists) {
        throw new HttpsError(
          "not-found",
          "One of the players could not be found."
        );
      }

      const attackerData = attackerSnapshot.data()!;
      const targetData = targetSnapshot.data()!;

      const attackerPoints = Number(attackerData.points ?? 0);
      const targetPoints = Number(targetData.points ?? 0);
      const shieldCount = Number(targetData.shieldCount ?? 0);

      if (attackerPoints < ATTACK_COST) {
        throw new HttpsError(
          "failed-precondition",
          "You do not have enough points to attack."
        );
      }

      if (
        !Number.isSafeInteger(attackerPoints) ||
        !Number.isSafeInteger(targetPoints) ||
        !Number.isSafeInteger(shieldCount) ||
        attackerPoints < 0 ||
        targetPoints < 0 ||
        shieldCount < 0
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Player statistics are invalid."
        );
      }

      const remainingPoints = attackerPoints - ATTACK_COST;

      // Every attack costs 50 points.
      transaction.update(attackerRef, {
        points: remainingPoints,
        updatedAt: FieldValue.serverTimestamp()
      });

      let shieldBlocked = false;
      let pointsLost = 0;

      if (shieldCount > 0) {

        // Consume one shield charge.
        shieldBlocked = true;

        transaction.update(targetRef, {
          shieldCount: shieldCount - 1,
          updatedAt: FieldValue.serverTimestamp()
        });

      } else {

        // No shield: apply damage.
        const newTargetPoints = Math.max(
          0,
          targetPoints - ATTACK_DAMAGE
        );

        pointsLost = targetPoints - newTargetPoints;

        transaction.update(targetRef, {
          points: newTargetPoints,
          updatedAt: FieldValue.serverTimestamp()
        });
      }

      return {
        success: true,
        pointsSpent: ATTACK_COST,
        pointsLost,
        shieldBlocked,
        attackerPoints: remainingPoints
      };
    });
  }
);

// MARK: - Defend

export const defend = onCall(
  { region: REGION },
  async (request) => {

    const uid = requireUser(request);

    const userRef = db.collection("users").doc(uid);

    return db.runTransaction(async (transaction) => {

      const userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        throw new HttpsError(
          "not-found",
          "Player profile not found."
        );
      }

      const userData = userSnapshot.data()!;

      const points = Number(userData.points ?? 0);
      const shieldCount = Number(userData.shieldCount ?? 0);

      if (points < DEFEND_COST) {
        throw new HttpsError(
          "failed-precondition",
          "You do not have enough points to defend."
        );
      }

      if (
        !Number.isSafeInteger(points) ||
        !Number.isSafeInteger(shieldCount) ||
        points < 0 ||
        shieldCount < 0
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Player statistics are invalid."
        );
      }

      const newPoints = points - DEFEND_COST;
      const newShieldCount = shieldCount + 1;

      transaction.update(userRef, {
        points: newPoints,
        shieldCount: newShieldCount,
        updatedAt: FieldValue.serverTimestamp()
      });

      return {
        success: true,
        pointsSpent: DEFEND_COST,
        shieldCount: newShieldCount,
        points: newPoints
      };
    });
  }
);
