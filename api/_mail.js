// Every mail Brickworks sends goes to Resend through here (mailcause, 2026-12-17).
//
// polishC found the link-watch sender logging only "fetch failed" for a mail that never went: node's fetch
// puts the reason (a name not found, a refused connection, a reset) on the error's cause, and the code
// dropped it. The eight other senders did the same, or logged a bare status, and each had its own idea of
// what "sent" was. Now there is one call, one line in the log with the reason when a mail does not go, and
// one answer: sent or failed. Sent is Resend's 2xx and nothing else, so a mail that did not go is never
// recorded as sent, and one Resend took is never called failed and sent again.
//
// The senders: sign-in codes (api/otp.js, and the daily canary's through it), the beta's mails, feedback
// answers and welcome notes (api/_beta.js resend), the owner's notifications (api/_notify.js), the report
// digest (api/_trust.js), comment digests (api/_comments.js), sign-in change notices (api/_oc.js), the
// canary's alarm (api/_canary.js), announcements (api/_announce.js) and link-watch mail (api/_link_watch.js).
// What each does with a failure (tells the person waiting, or tries again later) stays with it.

export const SENDER = "Brickworks <noreply@brickworks.diy>";
const RESEND = "https://api.resend.com";

/// How long Resend is waited on, s.
export const SECONDS = 10;

/// Why a send failed, in a line: Resend's refusal (its status, name and message), a call that got no answer
/// in [seconds], or one that never got through and its cause (polishC's whyFailed, from api/_link_watch.js).
export function whyFailed({ reply = null, said = null, trouble = null, seconds = SECONDS }) {
  if (reply) {
    const name = said && typeof said === "object" && said.name ? ` ${String(said.name)}` : "";
    const message = said && typeof said === "object" && said.message ? `: ${String(said.message)}` : "";
    return `Resend ${reply.status}${name}${message}`.slice(0, 300);
  }
  if (trouble?.name === "TimeoutError" || trouble?.name === "AbortError") {
    return `unanswered: no answer from Resend in ${seconds} s`;
  }
  const cause = trouble?.cause;
  const why = cause ? [cause.code, cause.message].filter(Boolean).join(" ") : "";
  return `unreached: ${String(trouble?.message || trouble || "no reason")}${why ? ` (${why})` : ""}`.slice(0, 300);
}

/// A 429 that is Resend's per-second limit, not a used-up quota: it took nothing, so asking once more, a
/// moment later, cannot send anything twice. Every sender above shares the limit (two a second), so a digest
/// round and a sign-in code can meet.
const LIMITED = (status, said) => status === 429 && !/quota/i.test(String(said?.name || said?.type || ""));
export const LIMIT_WAIT = { ms: 1100 };

/// [mail] (Resend's own fields: to, subject, html, text, and any of reply_to, headers, tags; from is the
/// site's sender unless given), or a list of them with [batch], sent through Resend. [what] names it in the
/// log. [once], an idempotency key: Resend sends one mail a key in 24 hours however often it is asked.
/// Never throws. {state, id, status, said, why}: state "sent" (Resend answered 2xx; id its id, or with
/// [batch] said.data its ids) or "failed" (status Resend's, 0 when it never answered; why the reason, also
/// logged in one line).
export async function sendMail(what, mail, { batch = false, once = null, seconds = SECONDS } = {}) {
  const key = process.env.RESEND_API_KEY;
  const failed = (why, status = 0, said = null) => {
    console.error(`mail ${what}: not sent: ${why}`);
    return { state: "failed", id: null, status, said, why };
  };
  if (!key) return failed("no RESEND_API_KEY here");
  const from = process.env.EMAIL_FROM || SENDER;
  const body = JSON.stringify(batch ? mail.map((one) => ({ from, ...one })) : { from, ...mail });
  for (let tried = 1; ; tried += 1) {
    let reply;
    try {
      reply = await fetch(`${RESEND}/emails${batch ? "/batch" : ""}`, {
        method: "POST",
        headers: { authorization: `Bearer ${key}`, "content-type": "application/json",
          ...(once ? { "Idempotency-Key": once } : {}) },
        body,
        signal: AbortSignal.timeout(seconds * 1000),
      });
    } catch (trouble) {
      return failed(whyFailed({ trouble, seconds }));
    }
    const said = await reply.json().catch(() => null);
    if (reply.ok) return { state: "sent", id: typeof said?.id === "string" ? said.id : null, status: reply.status, said, why: "" };
    // A batch is not asked again here: api/_announce.js leaves it for a later round, paced.
    if (tried === 1 && !batch && LIMITED(reply.status, said)) {
      await new Promise((resolve) => setTimeout(resolve, LIMIT_WAIT.ms));
      continue;
    }
    return failed(whyFailed({ reply, said, seconds }), reply.status, said);
  }
}
