// Écrit sur la sortie standard le .env de /opt/keyzavia, à envoyer directement par ssh sans l'afficher :
//   node infrastructure/vps/create-env.mjs | ssh ocd-vps "umask 077; cat > /opt/keyzavia/.env"
// Comme infrastructure/scripts/env/init-env.mjs, en version serveur : secrets neufs, clés d'API
// signées, paire de clés ECDSA des droits hors ligne (ADR-044).
import { createHmac, generateKeyPairSync, randomBytes } from "node:crypto";
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const jwtSecret = randomBytes(32).toString("hex");
const iat = Math.floor(Date.now() / 1000);
const jwt = (role) => {
  const body = `${b64({ alg: "HS256", typ: "JWT" })}.${b64({ role, iss: "supabase", iat, exp: iat + 10 * 365 * 24 * 3600 })}`;
  return `${body}.${createHmac("sha256", jwtSecret).update(body).digest("base64url")}`;
};
const { privateKey, publicKey } = generateKeyPairSync("ec", { namedCurve: "P-256" });
process.stdout.write([
  "PUBLIC_URL=https://keyzavia-api.kelenix.com",
  `POSTGRES_PASSWORD=${randomBytes(24).toString("hex")}`,
  `JWT_SECRET=${jwtSecret}`,
  `ANON_KEY=${jwt("anon")}`,
  `SERVICE_ROLE_KEY=${jwt("service_role")}`,
  "# Signe les droits hors ligne du clavier ; la moitié publique va dans l'app (mobile/env/*.json).",
  `RIGHTS_SIGNING_KEY=${privateKey.export({ type: "pkcs8", format: "der" }).toString("base64")}`,
  `RIGHTS_PUBLIC_KEY=${publicKey.export({ type: "spki", format: "der" }).toString("base64")}`,
  `PLAY_NOTIFICATIONS_TOKEN=${randomBytes(32).toString("hex")}`,
  "# Compte de service Google Play (JSON en base64), à créer (docs/manual-tasks.md) :",
  "GOOGLE_PLAY_SERVICE_ACCOUNT=",
  "# Envoi des codes par e-mail (Brevo…), vide pour l'instant :",
  "SMTP_HOST=",
  "SMTP_PORT=587",
  "SMTP_USER=",
  "SMTP_PASS=",
  "SMTP_SENDER_EMAIL=",
].join("\n") + "\n");
