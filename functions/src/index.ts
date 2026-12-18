import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

function isActiveRecord(data: FirebaseFirestore.DocumentData | undefined): boolean {
  if (!data) return false;
  if (!("IsActive" in data)) return true;
  return data.IsActive !== 0 && data.IsActive !== "0";
}

async function isAuthorizedNotificationSender(email: string): Promise<boolean> {
  const db = admin.firestore();
  const [adminDoc, medicoDoc, hospitalDoc] = await Promise.all([
    db.collection("Admin").doc(email).get(),
    db.collection("Medico").doc(email).get(),
    db.collection("Hospital").doc(email).get(),
  ]);

  if (adminDoc.exists) return true;
  if (medicoDoc.exists && isActiveRecord(medicoDoc.data())) return true;
  if (hospitalDoc.exists && isActiveRecord(hospitalDoc.data())) return true;
  return false;
}

function isValidFcmToken(token: unknown): token is string {
  return typeof token === "string" && token.trim().length >= 32 && token.trim().length <= 4096;
}

export const sendNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth || !context.auth.token.email) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Autenticação obrigatória para enviar notificações."
    );
  }

  const callerEmail = context.auth.token.email;
  const authorized = await isAuthorizedNotificationSender(callerEmail);
  if (!authorized) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Sem permissão para enviar notificações push."
    );
  }

  const title = typeof data?.title === "string" ? data.title.trim() : "";
  const body = typeof data?.body === "string" ? data.body.trim() : "";

  if (!title || title.length > 120 || !body || body.length > 500) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Título ou mensagem da notificação inválidos."
    );
  }

  const targetTokens: string[] = [];
  if (isValidFcmToken(data?.token)) {
    targetTokens.push(data.token.trim());
  } else if (Array.isArray(data?.tokens)) {
    for (const t of data.tokens) {
      if (isValidFcmToken(t)) {
        targetTokens.push(t.trim());
      }
    }
  }

  if (targetTokens.length === 0 || targetTokens.length > 500) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Lista de destinatários inválida."
    );
  }

  try {
    await admin.messaging().sendEachForMulticast({
      tokens: targetTokens,
      notification: {title, body},
    });
    return {success: true};
  } catch (error) {
    console.error("Error sending push notification:", error);
    throw new functions.https.HttpsError(
      "internal",
      "Não foi possível enviar a notificação."
    );
  }
});

export const sendNotificationOnCargoDelete = functions.firestore
  .document("Cargo/{cargoId}")
  .onDelete(async (_snap, context) => {
    const cargoId = String(context.params.cargoId || "").slice(0, 100);
    if (!cargoId) return;

    try {
      const querySnapshot = await admin
        .firestore()
        .collection("Medico")
        .where("Cargos", "array-contains", cargoId)
        .get();

      const tokens: string[] = [];
      querySnapshot.forEach((doc) => {
        const token = doc.data().token;
        if (isValidFcmToken(token)) {
          tokens.push(token.trim());
        }
      });

      if (tokens.length === 0) return;

      await admin.messaging().sendEachForMulticast({
        tokens: tokens.slice(0, 500),
        notification: {
          title: "Especialidade Removida",
          body: `A especialidade ${cargoId} foi removida.`,
        },
      });
    } catch (error) {
      console.error("Error sending cargo deletion notification:", error);
    }
  });
