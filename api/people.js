// People in the directory (2026-10-13): profiles, likes, favourites and
// collections. supabase/people.sql has the tables and the functions.
//
//   GET  ?op=me                   (session) the caller's profile, if they
//                                 made one, and their collections
//   POST ?op=profile              (session) {handle, name, bio?}: made, or
//                                 changed
//   GET  ?op=profile&handle=X     a profile as anyone sees it, with its first
//                                 page of models (&page=N for more), its
//                                 links, banner and pinned models
//   GET  ?op=page&handle=X        /u/X: the profile's page; &tab=builds,
//                                 &tab=lists (&tab=collections before
//                                 lists2a, still landing) or &tab=likes
//                                 tabs, &page=N for the models' (or the
//                                 likes') page N
//   GET  ?op=likes&handle=X&page=N  the models X liked, when X chose to
//                                 show them (supabase/avatars.sql)
//   GET  ?op=avatar&id=P          picture P, a person's own avatar, while
//                                 it may be shown
//   GET  ?op=avatar&handle=X      the minifigure made from X's handle, a
//                                 JPEG (api/_minifig.js): the image their
//                                 page's structured data names when they
//                                 have no picture
//   POST ?op=avatar               (session) {picture: base64, type,
//                                 minifig?}: the caller's own picture as
//                                 their avatar, the square Edit profile
//                                 cropped or the minifigure its maker drew
//                                 with its recipe, at most 2 MB
//                                 (api/_avatars.js)
//   POST ?op=avatar_remove        (session) that picture taken off: the
//                                 avatar made from the handle again
//   POST ?op=mould                (session) {id, slot, text, replaces?}: a
//                                 mould made in the studio's minifig
//                                 builder, kept on the caller's account
//                                 (api/_moulds.js), held to what a mould is
//                                 before anything is kept; in place of
//                                 replaces, the one it was shaped from
//   POST ?op=mould_remove         (session) {id}: that mould taken off the
//                                 caller's account; an avatar wearing it
//                                 wears the part it was shaped from
//   GET  ?op=moulds               (session) the caller's moulds, without
//                                 their text: what Edit profile's maker lists
//   GET  ?op=mould&id=M           (session) the caller's own mould M's text,
//                                 nobody else's; kept by the browser for
//                                 good (an id is its text)
//   POST ?op=likes_choice         (session) {shows}: show on my profile the
//                                 models I liked
//   POST ?op=showcase             (session) {links?, banner?, pins?}: what
//                                 the caller's profile shows besides its
//                                 name: one or two https links, one of
//                                 their models' pictures across the top,
//                                 up to three of their models pinned
//                                 (supabase/profile_shows.sql)
//   GET  ?op=marks&id=X           (session) whether the caller likes and
//                                 keeps model X, and which of their lists
//                                 have it
//   POST ?op=like&id=X            (session) {on}: liked or not, and the count
//   POST ?op=favourite&id=X       (session) {on}: kept or not
//   GET  ?op=favourites&page=N    (session) what the caller keeps
//   POST ?op=collection           (session) {id?, name, description?,
//                                 public?}: a list made, or changed
//   POST ?op=uncollection&id=X    (session) a list deleted
//   POST ?op=collect              (session) {collection, model, on}
//   GET  ?op=collection&id=X      a list and a page of its models: public,
//                                 or the caller's own (&page=N)
//   GET  ?op=list_page&id=X       /c/X: a public list's page: its cover,
//                                 Follow, Share and its models; &link=K a
//                                 list shared by a link with key K, never
//                                 kept by the CDN, never indexed
//   GET  ?op=list_follows&id=X    X's followers, and whether the caller
//                                 follows it and may (api/_lists.js)
//   POST ?op=list_follow          (session) {id, on}: follow a public list,
//                                 or let it go; what is put in it is then
//                                 in the caller's feed
//   POST ?op=report               {model | handle | collection | comment | photo,
//                                 reason, note?, contact?}: somebody saying
//                                 it should not be there, to the site's
//                                 owner (api/admin.js); signed in or not.
//                                 Emailed to them within the hour
//                                 (api/_trust.js sendDigest)
//   POST ?op=digest               the hourly knock (supabase/trust.sql's
//                                 cron job): this hour's one email of what
//                                 was reported, if it has not gone, and
//                                 the day's email of new comments to each
//                                 owner who asked for one, and one summary
//                                 to each link's owner who asked to be told
//                                 of its opens (api/_link_watch.js) whose
//                                 day's email went. Needs no secret: it can
//                                 send nothing else
//   GET  ?op=comments&id=X&v=N    the comments on a model, and on its steps
//   POST ?op=comment, reply, pin, comment_change, comments_open&id=X, mail
//                                 (session) a comment, a reply or a comment on a
//                                 part (a pin) written, changed, hidden or
//                                 removed; comments on a model turned on or
//                                 off; the comments' email chosen
//                                 (api/_comments.js)
//   POST ?op=pin_resolve          (session) a pin's model's owner done with it,
//                                 or not (supabase/comment_pins.sql)
//   GET  ?op=photos&id=X          the photos of real builds of model X that
//                                 may be shown; with the session, also the
//                                 caller's own on it, and for its owner the
//                                 hidden ones (api/_builds.js)
//   GET  ?op=photo_file&id=P      photo P, the JPEG made from what was sent;
//                                 &size=card its copy at most 480 px wide,
//                                 for the cards and strips that show it small
//   GET  ?op=builds&page=N        the gallery's Builds tab: everybody's
//                                 photos of real builds, newest first, 24
//                                 a page, each with its model and builder
//                                 (api/_builds.js galleryBuilds)
//   POST ?op=photo_start          (session) {model, type, size}: where the
//                                 phone sends a photo of its build, at most
//                                 8 MB, straight to storage
//   POST ?op=photo                (session) {model, ticket, words?}: that
//                                 photo made safe and kept (api/_photo.js)
//   POST ?op=photo_hide           (session) {photo, on}: the model's owner
//                                 hides a photo on it, or shows it again
//   GET  ?op=follows&handle=X     X's counts, and whether the caller follows
//                                 them and may (api/_follows.js)
//   POST ?op=follow               (session) {handle, on}: follow, or let go
//   GET  ?op=following&handle=X   whom X follows, when they chose to show it
//   GET  ?op=people_find&q=P      (session) up to six profiles that may be
//                                 named in a comment whose handle or name
//                                 starts with P (2 to 23 characters), for @
//                                 in a comment's box (peopleFound); counted
//   GET  ?op=alike&handle=X       up to six designers whose work is closest
//                                 to X's, to follow; with the session never
//                                 the caller nor whom they follow, and
//                                 yours: true on the caller's own page
//                                 (api/_alike.js)
//   POST ?op=follow_choice        (session) {shows}: show whom I follow
//   GET  ?op=blocks               (session) whom the caller blocked, newest
//                                 first (api/_blocks.js)
//   POST ?op=block                (session) {handle, on}: block somebody, or
//                                 unblock them (supabase/block.sql): their
//                                 models leave your gallery and feed, their
//                                 comments on yours are hidden, follows
//                                 between you end, and they are never told
//   GET  ?op=feed&before=ISO      (session) the caller's feed, newest first,
//                                 each row with its model's card; its first
//                                 page counts as the feed opened
//   GET  ?op=latest               the newest models, photos of builds and
//                                 designers to follow, for a feed with
//                                 nothing of its own (api/_follows.js)
//   GET  ?op=feed_count           (session) what is new: notifications and
//                                 the feed, apart and together, and who the
//                                 caller is, for the avatar in the header;
//                                 admin: true for the site's owner alone
//                                 (the account menu's Admin), no key else
//   GET  ?op=notifications        (session) what happened to the caller's
//                                 models, grouped by model; opening it
//                                 clears its count (api/_notifications.js)
//   GET  ?op=studio_start         (session) the studio's first screen: what
//                                 came back on the caller's models and this
//                                 week's quick build, nothing marked read
//                                 (api/_notifications.js studioStart); with
//                                 none, the week's build and the counts of
//                                 the links a browser made (&links=A,B,C)
//   POST ?op=notifications_read  (session) {model}, {challenge}, {announcement, clicked?}, {achievements: true}
//                                 or {all: true}: read
//   POST ?op=news                 (session) {news}: Brickworks' news by email or not, off until chosen
//   GET  ?op=notifications&view=done | &most=5   what was marked done; the newest few for the account menu
//   POST ?op=notifications_done   (session) {group | all: true, at, undo?}: done up to then (notification_prefs.sql)
//   POST ?op=notification_mute    (session) {model, on}: that model's notifications stop, or start again
//   GET  ?op=notification_prefs   (session) each kind here, by push and by email, and the models muted
//   POST ?op=notification_prefs   (session) {kind, channel, on}: one of those choices
//   GET  ?op=responses_mail       (session) {ready, asked, on, email}: Share's ask at a first public act,
//                                 the day's email of comments, own versions and follows (responses_reach.sql)
//   POST ?op=responses_mail       (session) {on}: its answer, or Turn off
//   POST ?op=digest_stop&a&t      the day's email's one-press stop, no sign-in (RFC 8058); GET of it goes
//                                 to Settings, which asks (api/_comments.js)
//   GET  ?op=push[&endpoint=]     whether this deployment pushes, its key, and (session) whether
//                                 this device is on for the caller (api/_push.js)
//   POST ?op=push                 (session) {on, endpoint, p256dh, auth, lang}: this device's
//                                 notifications as pushes, on or off (supabase/push.sql); (session)
//                                 {on: false, all: true}: every device off; no session,
//                                 {on: false, endpoint, auth}: a device forgotten by its secret
//   POST ?op=push_send            the knock (push.sql's triggers and cron job): what is due is
//                                 pushed, 204. Needs no secret: it can push nothing else. Only
//                                 at brickworks.diy; elsewhere a check's own account, signed in
//   POST ?op=news_unsubscribe&a&t a news mail's one-click unsubscribe, no sign-in (RFC 8058); GET of
//                                 it goes to Settings, which asks (api/_announce.js)
//   GET  ?op=mail_picture&name=N  a picture the owner put in a mail (/mail/p/N), from storage,
//                                 kept by the CDN a year: its name is its bytes' hash (api/_mail_desk.js)
//   GET  ?op=designs             (session) the caller's own models' last 30
//                                 days: opens, builds finished, remixes,
//                                 comments, and who built them; &handle=X
//                                 only when X is theirs (api/_designers.js).
//                                 Never kept by the CDN
//   GET  ?op=challenge            /challenge: this month's challenge, its
//                                 rules, its entries in their two groups and
//                                 once it ended its winners; with the
//                                 session, whom the caller voted for
//   GET  ?op=challenge_page&id=N  /challenge?id=N: the page itself, its head
//                                 challenge N's own (api/_challenges.js),
//                                 its body drawn before any script
//                                 (api/_challenge_page.js)
//   GET  ?op=challenge_card&id=N  /challenge/N.png: its card where its link
//                                 is shared (api/_challenge_card.js)
//   GET  ?op=challenge_entry&id=X (session) the challenge open now, for X's
//                                 own designer: whether X is in, and what its
//                                 rules say of X
//   POST ?op=enter, withdraw, vote  (session) a model entered or taken back,
//                                 a vote cast (api/_challenges.js)
//   GET  ?op=challenge_rules      the month's challenge open now and its
//                                 rules, its set's parts as kept: what the
//                                 studio ticks on the model as it is built
//                                 (api/_challenges.js challengeRules)
//   GET  ?op=prompt_of&model=X    the weekly quick build open now whose
//                                 template X is, or null: what the studio and
//                                 its publish dialog say (api/_prompts.js)
//   GET  ?op=talk_page, talk, talk_thread, talk_latest, talk_rss, talk_model,
//        talk_photo, talk_sitemap Talk, the builders' forum: /talk, a board,
//                                 a thread, its feeds and photos, and
//                                 /sitemaps/talk.xml (api/_talk.js)
//   GET  ?op=challenge_sitemap   /sitemaps/challenges.xml: /challenge and each
//                                 month's and week's page (api/_challenges.js)
//   GET  ?op=talk_asks          (session) a model's asks and their answers on
//                                 parts, for its studio (api/_asks.js)
//   POST ?op=talk_ask           (session) Ask the builders: a Help thread about
//                                 the open step of a shared model (api/_asks.js)
//   GET  ?op=talk_set_asks      a set's asks, newest first, answered or not,
//                                 and what its step picker offers (api/_asks.js)
//   POST ?op=talk_set_ask       (session) Ask the builders on a set's page: a
//                                 Help thread about a step of the set, its
//                                 versions' builders told (supabase/set_asks.sql)
//   POST ?op=talk_start, talk_reply, talk_change, talk_follow, talk_read,
//        talk_photo_start         (session) a thread started, a post written,
//                                 edited or removed, a thread followed or
//                                 read, a photo sent (api/_talk.js); a post
//                                 is reported with ?op=report {post}
//   POST ?op=talk_answer          (session) a Help thread's starter marks the
//                                 reply that answered them (talk2.sql)
//   POST ?op=talk_view            a thread opened by a person, counted once a
//                                 day each (talk2.sql)
//
// Challenges (2026-10-19, supabase/challenges.sql): one at a time, set by the
// site's owner on /admin, with rules the database checks on the stored
// model; a designer's page and a winning model's card say what it won.
//
// Designers (2026-10-19, supabase/designers.sql): a profile with models in
// the gallery is a designer's page, and leads with what those models
// earned: builds finished, remixes, Tested, comments, models, followers,
// each the sum of what its cards say; the models by Top builds, each card
// with its own builds, remixes and comments; and the photos other people
// posted of their builds of them. The designer, signed in, sees on their
// own page and on /profile how each of their models is doing, which
// nobody else is shown.
//
// Follows and the feed (2026-10-18, supabase/follows.sql): an account 13 or
// over follows a profile shown in public; a profile shows only how many
// follow it and how many it follows, and whom it follows only when its
// owner chose to show that. /feed is what concerns the caller, read from
// the tables that hold it, and Account counts what came since they last
// opened it. api/_follows.js has the rules.
//
// Real builds (2026-10-18, supabase/builds.sql): a photo of somebody's real
// build of a model, with a line, by an account 13 or over, at most three on
// a model; shown on the model's page and on their profile; hidden by the
// model's owner, reported like anything else ("photo"), and taken out by
// the site's owner with its file (api/admin.js). api/_builds.js has the
// rules, api/_photo.js how a photo is made safe.
//
// The ground rules (2026-10-18, supabase/trust.sql): a profile and a public
// collection need the age question answered 13 or over. Accounts are for 13
// and over (2026-11-03): an account whose row still says under 13 makes no
// collection, public or not, and nothing of it is shown as a profile.
// Refused here in words, and anything public by the database again.
//
// Since the directory's moderation (supabase/moderation.sql): names are
// checked for abuse and for names somebody else owns (api/_names.js); each
// thing a person does is counted, so many an hour and a day (may_act); and
// an account the site's owner took out has no profile and no public list.
//
// A test account's models (api/share.js) are left out of a profile, a list
// and their counts unless asked for with tests=1, as the gallery's are; such
// an answer is never kept by the CDN (supabase/test_models.sql).
//
// The profile's page (2026-10-22, docs/SOCIAL.md U5, supabase/profile_shows.sql):
// a person-shaped page, the same for everybody it shows, the site's house
// account too. Their avatar (made from the handle, web/card.js avatarHtml),
// name, handle, words and links, one row of numbers (each said once there
// is one), Follow, Share and More; then tabs, each a page of its own,
// under the banner on the first screen (pagekit): Models (the ones they
// pinned, then every one, page by page), Builds (photos of real builds,
// theirs and of their models) and Lists (each a card with its pictures). Never a list of who follows them. Until profile_shows.sql is
// applied it has no links, banner or pins, and is otherwise the same.
//
// A profile is by a name its owner chooses, never one made from their
// address, and lists only the models they listed and chose to be credited
// for: a model shared without a name is not tied to anybody here. Likes
// are counted on the model; favourites and private lists are their owner's
// alone, and a private list answers anybody else exactly as one that does
// not exist. Every word a person typed is checked here and escaped on every
// page that shows it.

import { noted } from "./_noted.js";
import { randomBytes } from "node:crypto";
import { AuthError, bearer, isTestAccount, verify } from "./_auth.js";
import { billingMode } from "./_billing.js";
import { STALE_IF_ERROR, db, dbConfigured, dbCount, drawReads, orUnknown, withReads } from "./_db.js";
import { betaSaid, sayBeta } from "./_settings.js";
import { originOf } from "./_oauth.js";
import {
  PAGE_KEPT, PAGE_SHORT, PAGE_TAGS, SITE_LANGS, STYLES, TESTS_CACHE, keptFor, madeMarked, tagged, unDrawn, Unacceptable, asText,
  cardOf, escapeHtml, inLanguage, sayHtml, siteChrome,
  fitTitle, siteWords, summary, testsAsked, visitorKey, wordsScript, linkPicture, linkPictureSized,
} from "./_directory.js";
import { handleTrouble, namesTrouble } from "./_names.js";
import { mayBeNamed, publicTrouble, sendDigest, shownPublicly } from "./_trust.js";
import { PICTURE_CACHE } from "./_photo.js";
import {
  BuildRefusal, MAX_WORDS, galleryBuilds, hidePhoto, keepPhoto, photoFile, photoRow, photosWhere, reportPhoto,
  startPhoto,
} from "./_builds.js";
import {
  addComment, addPin, addReply, changeComment, chooseMail, commentModel, digestStop, listComments, mailChoice, resolvePin,
  sendCommentDigests,
  setCommentsOpen,
} from "./_comments.js";
import { chooseNews, newsOf, newsUnsubscribe } from "./_announce.js";
import { sendLinkSummaries } from "./_link_watch.js";
import { mailPicture } from "./_mail_desk.js";
import {
  feed, follow, followChoice, followChoiceOf, followingOf, followsOf, getFollowing, getFollows, latest,
} from "./_follows.js";
import { chooseNotification, feedCount, notificationMute, notificationPrefs, notifications, notificationsDone, notificationsRead,
  responsesMail, studioStart } from "./_notifications.js";
import { DIRECTORY_PAGE, coversOf, directoryOf, getListFollows, listCardHtml, listFollow, listFollowsOf } from "./_lists.js";
import {
  ITEMS_PAGE, KEY, LINK as LIST_LINK, MOST_MODELS_IN_A_LIST, OWNED_SIZES, OWNED_SORTS, importPreview, itemsOf, keep, keeps, listCsv,
  listItems, listLink, listOrder, listShown, myCollection, ownedChoice, ownedShowcase, ownedShown, setCounts, yourLists,
} from "./_mylists.js";
import { designerOf, designs } from "./_designers.js";
import { blockedHandles, getBlocks, refuseFor, setBlock, standing } from "./_blocks.js";
import { designersAlike } from "./_alike.js";
import {
  AvatarRefusal, avatarFile, avatarOf, avatarSaid, chooseLikes, dropAvatar, keepAvatar, likedRows, likesChoiceOf,
  likesCount, recipeShape,
} from "./_avatars.js";
import { withFaces } from "./_faces.js";
import { MouldRefusal, keepMould, mouldOf, mouldText, mouldsOf, removeMould, wearsOwn } from "./_moulds.js";
import { ownMould } from "./_minifig_parts.js";
// The one model card, the browser's too (web/card.js): the page needs no
// script to show its models.
// counted as countedSaid: "1 part", "1.234 Teile", in the page's language.
import { FIRST_SCREEN, GRID_SIZES, cardHtml, counted as countedSaid, marksOf, number, quietMarks, say, skeletonHtml, themeSaid } from "./_card.js";
// The kit, made in the card's file: an avatar made from a handle, the
// icons and an icon button, drawn as a browser draws them.
import { avatarHtml, awardsHtml, iconButtonHtml, iconHtml, langAt, levelAwards, mosaicHtml, photoAttrs, photoUrls, pickNoteHtml, shareSheetHtml, minifigOf, HOUSE_HANDLE } from "./_card.js";
import { minifigJpeg } from "./_minifig.js";
// The site's one pager (web/pager.js), on every list these pages draw.
import { pagerHtml, pagerLinks } from "./_pager.js";
import { PAGE_CACHE, challenge, challengeCard, challengeEntry, challengePageHtml, challengeRules, challengeSitemap, enter, vote, winsBy, withWins, withdraw,
  wonSaid } from "./_challenges.js";
import { promptOfAnswer } from "./_prompts.js";
import { FOUNDERS, founderNextOf, founderOf } from "./_village.js";
import {
  reportPost, talkAnswer, talkAsk, talkAsks, talkChange, talkFollow, talkLatest, talkList, talkModel, talkPage, talkPhoto, talkPhotoStart,
  talkRead, talkReply, talkRss, talkSetAsk, talkSetAsks, talkSitemap, talkStart, talkThread, talkView,
} from "./_talk.js";
import { pushChoose, pushSend, pushState } from "./_push.js";

const ID = /^[A-Za-z0-9]{10}$/;
const HANDLE = /^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$/;
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
export const PER_PAGE = 24;
const MOST_PAGES = 400;
// Kept briefly by the CDN, as the gallery's list is (api/share.js).
const SHARED_CACHE = "public, max-age=0, s-maxage=30, stale-while-revalidate=30";
export const MOST_LISTS = 50;
export const MOST_IN_A_LIST = MOST_MODELS_IN_A_LIST;
export const MOST_FAVOURITES = 2000;
// How often a person may do each thing: [an hour, a day].
export const LIMITS = { profile: [20, 60], like: [300, 2000], favourite: [300, 2000],
  collection: [20, 60], collect: [300, 3000], report: [6, 20], photo: [12, 40], photo_hide: [60, 300],
  showcase: [20, 60], avatar: [12, 40], likes_choice: [20, 60], people_find: [600, 3000], mould: [60, 200],
  mould_read: [240, 1000], mould_remove: [60, 300] };
// What a profile shows besides its name (supabase/profile_shows.sql).
export const MOST_LINKS = 2;
export const MOST_PINS = 3;
const REASONS = new Set(["spam", "offensive", "sexual", "violent", "copied", "trademark", "personal", "other"]);

class Refusal extends Error {
  constructor(message, status = 400) {
    super(message);
    this.status = status;
  }
}

function newId() {
  let id = "";
  for (const byte of randomBytes(10)) id += ALPHABET[byte % ALPHABET.length];
  return id;
}

/// One printable line, its runs of space made one, cut to its limit.
function cleanLine(given, limit) {
  if (typeof given !== "string") return "";
  return given.replace(/[\u0000-\u001f\u007f​-‏‪-‮⁦-⁩]+/g, " ")
    .replace(/\s+/g, " ").trim().slice(0, limit).trim();
}

/// A few lines: printable, blank lines made one, at most [limit]; null for none.
function cleanLines(given, limit, what) {
  if (given === undefined || given === null || given === "") return null;
  if (typeof given !== "string") throw new Refusal(`${what} is text`);
  const text = given.replace(/\r\n?/g, "\n")
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f​-‏‪-‮⁦-⁩]+/g, " ")
    .split("\n").map((line) => line.replace(/\s+/g, " ").trim()).join("\n")
    .replace(/\n{3,}/g, "\n\n").trim();
  if (text.length > limit) throw new Refusal(`${what} is at most ${limit} characters; that is ${text.length}`);
  return text || null;
}

async function signedIn(request) {
  const claims = await verify(bearer(request), request);
  return claims.sub;
}

/// Once more of [act] by [who] (an account, or a visitor's key), or 429.
async function counted(who, act) {
  const [hour, day] = LIMITS[act];
  const allowed = await db("rpc/may_act", { method: "POST", body: { actor: who, act, per_hour: hour, per_day: day } });
  if (allowed !== true) throw new Refusal(`that is a lot of that in a short time: try again in an hour`, 429);
}

/// Names checked for what the gallery does not show (api/_names.js).
function checkNames(said) {
  const trouble = namesTrouble(said);
  if (trouble) throw new Refusal(trouble);
}

/// A model anybody with its link may see: {id, listed}, or null.
async function publishedModel(id) {
  if (!ID.test(id || "")) return null;
  const rows = await db(`shared_models?id=eq.${id}&published=is.true&barred=is.false&select=id,listed`);
  return rows[0] || null;
}

/// A profile anybody may see: none for an account the site's owner took
/// out of the gallery, nor for one under 13.
async function personOf(handle) {
  if (!HANDLE.test(handle || "")) return null;
  const rows = await db(`people?handle=eq.${handle}&select=account,handle,name,bio,created_at`);
  if (!rows[0]) return null;
  return (await shownPublicly(rows[0].account)) ? rows[0] : null;
}

function pageOf(query) {
  const page = Number(query.page ?? 1);
  if (!Number.isInteger(page) || page < 1 || page > MOST_PAGES) {
    throw new Refusal(`page is a whole number from 1 to ${MOST_PAGES}`);
  }
  return page;
}

/// A page of models from directory_models, as cards.
async function models(origin, asked, page) {
  const rows = await db("rpc/directory_models", { method: "POST",
    body: { query: { ...asked, size: PER_PAGE + 1, skip: (page - 1) * PER_PAGE } } });
  return { page, per_page: PER_PAGE, more: rows.length > PER_PAGE,
    models: rows.slice(0, PER_PAGE).map((row) => cardOf(origin, row)) };
}

// ---------------------------------------------------------------------------
// What a profile shows besides its name (supabase/profile_shows.sql).

const NOT_THERE = /: 404$/;
export const SHOWCASE_NOT_YET = "Links, a banner and pinned models are not open on Brickworks yet.";
// A link as profile_shows keeps one: https, a host with a dot, no password.
const LINK = /^https:\/\/[^/?#@\s]+\.[^/?#@\s]+([/?#]\S*)?$/;

/// What [account]'s profile shows: {ready, links, banner, pins}, as kept;
/// ready false, and nothing, before profile_shows.sql is applied.
async function showsOf(account) {
  try {
    const row = (await db(`profile_shows?account=eq.${account}&select=links,banner,pins`))[0] || {};
    return { ready: true, links: (Array.isArray(row.links) ? row.links : []).filter((one) => LINK.test(String(one))),
      banner: ID.test(String(row.banner || "")) ? row.banner : null,
      pins: (Array.isArray(row.pins) ? row.pins : []).filter((one) => ID.test(String(one))) };
  } catch (trouble) {
    if (NOT_THERE.test(String(trouble?.message || ""))) return { ready: false, links: [], banner: null, pins: [] };
    throw trouble;
  }
}

/// A link as a profile shows it: its domain and path, "flickr.com/photos/robin".
export function linkSaid(href) {
  const url = new URL(href);
  const said = `${url.hostname.replace(/^www\./, "")}${`${url.pathname}${url.search}`.replace(/\/$/, "")}`;
  return said.length > 48 ? `${said.slice(0, 47)}…` : said;
}

/// A link somebody typed, as kept: https, with "https://" put first when
/// they left it off; or a refusal in words.
export function cleanLink(given) {
  if (typeof given !== "string") throw new Refusal("a link is text");
  const text = given.trim();
  let url;
  try {
    url = new URL(/^[a-z][a-z0-9+.-]*:/i.test(text) ? text : `https://${text}`);
  } catch {
    throw new Refusal(`“${text.slice(0, 60)}” is not a web address`);
  }
  if (url.protocol !== "https:") throw new Refusal("a link is a web address starting https://");
  if (url.username || url.password) throw new Refusal("a link carries no name or password");
  url.hash = "";
  const href = url.href;
  if (href.length > 200) throw new Refusal("a link is at most 200 characters");
  if (!LINK.test(href)) throw new Refusal(`“${text.slice(0, 60)}” is not a web address`);
  return href;
}

/// Of [ids], those that are [account]'s own and may be on their profile:
/// published, listed, credited to them, not taken out, and a test model's
/// only when [tests]. id -> {id, has_image}.
async function ownShown(account, ids, tests = false) {
  const wanted = [...new Set(ids.filter((id) => ID.test(String(id))))];
  if (!wanted.length) return new Map();
  const rows = await db(`shared_models?id=in.(${wanted.join(",")})&owner=eq.${account}&published=is.true`
    + "&listed=is.true&barred=is.false&author=not.is.null&select=id,has_image,test");
  return new Map(rows.filter((row) => tests || !row.test).map((row) => [row.id, row]));
}

/// What [person]'s page shows of what they chose: {links: [{href, said}],
/// banner: id of a model of theirs with a picture, or null, pins: cards},
/// each only while it may be shown; null when [shows] could not be read.
async function showcaseOf(origin, person, shows, tests) {
  if (!shows) return null;
  const shown = await ownShown(person.account, [...shows.pins, ...(shows.banner ? [shows.banner] : [])], tests);
  const pins = (await Promise.all(shows.pins.filter((id) => shown.has(id)).map((id) =>
    db("rpc/directory_model", { method: "POST", body: { model_id: id } }).catch(() => null))))
    .filter((row) => row && ID.test(String(row.id))).map((row) => cardOf(origin, row));
  return { links: shows.links.map((href) => ({ href, said: linkSaid(href) })),
    banner: shows.banner && shown.get(shows.banner)?.has_image ? shows.banner : null,
    pins: await withWins(pins, tests) };
}

/// POST ?op=showcase: what the caller's profile shows besides its name.
/// Each of links, banner and pins is changed when given and kept when not.
async function saveShowcase(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const changed = {};
  if (body.links !== undefined) {
    if (!Array.isArray(body.links)) throw new Refusal("links is a list of web addresses");
    const links = body.links.filter((one) => typeof one !== "string" || one.trim()).map(cleanLink);
    if (links.length > MOST_LINKS) throw new Refusal(`a profile shows at most ${MOST_LINKS} links`);
    checkNames({ "A link": [links.map(linkSaid), "words"] });
    changed.links = [...new Set(links)];
  }
  if (body.pins !== undefined) {
    if (!Array.isArray(body.pins) || body.pins.some((id) => !ID.test(String(id)))) {
      throw new Refusal("pins is a list of your models' ids");
    }
    const pins = [...new Set(body.pins.map(String))];
    if (pins.length > MOST_PINS) throw new Refusal(`pin at most ${MOST_PINS} models`);
    changed.pins = pins;
  }
  if (body.banner !== undefined) {
    if (body.banner !== null && body.banner !== "" && !ID.test(String(body.banner))) {
      throw new Refusal("the banner is one of your models, by its id, or none");
    }
    changed.banner = body.banner ? String(body.banner) : null;
  }
  const chosen = [...(changed.pins || []), ...(changed.banner ? [changed.banner] : [])];
  // Their own, in the gallery with their name: a test account's own test
  // models too, which only a page asked with tests=1 shows.
  const theirs = await ownShown(account, chosen, true);
  const notTheirs = chosen.find((id) => !theirs.has(id));
  if (notTheirs) throw new Refusal("pin and choose only your own models in the gallery, shown with your name", 422);
  if (changed.banner && !theirs.get(changed.banner).has_image) throw new Refusal("that model has no picture to show", 422);
  const person = (await db(`people?account=eq.${account}&select=handle`))[0];
  if (!person) throw new Refusal("make your profile first: a name and a handle", 409);
  const young = await publicTrouble(account, { profile: true });
  if (young) throw new Refusal(young, 422);
  await counted(account, "showcase");
  try {
    await db("profile_shows?on_conflict=account", { method: "POST",
      body: { account, ...changed, updated_at: new Date().toISOString() }, prefer: "resolution=merge-duplicates" });
  } catch (trouble) {
    if (NOT_THERE.test(String(trouble?.message || ""))) throw new Unacceptable(SHOWCASE_NOT_YET, 503);
    throw trouble;
  }
  const shows = await showsOf(account);
  return response.status(200).json({ links: shows.links, banner: shows.banner, pins: shows.pins,
    url: `${originOf(request)}/u/${person.handle}` });
}

// ---------------------------------------------------------------------------
// Profiles.

async function me(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const claims = await verify(bearer(request), request);
  const account = claims.sub;
  const [people, lists, mail, follows, shows, theirs, avatar, likes, news, founderNo, founderNext] = await Promise.all([
    db(`people?account=eq.${account}&select=handle,name,bio,created_at`),
    db(`model_collections?owner=eq.${account}&select=id,name,description,public,kind,updated_at&order=updated_at.desc`),
    mailChoice(account),
    followChoiceOf(account),
    showsOf(account),
    // What they may pin or put across the top: their models in the gallery
    // with their name, newest first.
    db(`shared_models?owner=eq.${account}&published=is.true&listed=is.true&barred=is.false&author=not.is.null`
      + "&select=id,name,has_image&order=listed_at.desc&limit=200"),
    avatarOf(account),
    likesChoiceOf(account),
    newsOf(account),
    founderOf(account),
    // In their own numbering: a check's account among the checks' (supabase/founders.sql).
    founderNextOf(isTestAccount(claims)),
  ]);
  const counts = await Promise.all(lists.map((list) =>
    db("rpc/collection_count", { method: "POST", body: { list: list.id, private: true } })));
  const said = avatarSaid(avatar);
  const billing = billingMode();
  return response.status(200).json({
    // Plans, only while this deployment has them on (api/_billing.js), so
    // /settings draws the plan's row (web/plan.js); off, not a word of it.
    ...(billing === "off" ? {} : { billing }),
    profile: people[0] ? { ...people[0], ...(said.picture ? { picture: said.picture } : {}) } : null,
    // Their own picture as their avatar, and whether their profile shows
    // the models they liked (supabase/avatars.sql).
    avatar: said,
    likes,
    collections: lists.map((list, at) => ({ ...list, count: Number(counts[at]) || 0 })),
    // What is emailed: comments on their models and the feed's kinds, once
    // a day, each when chosen; and Brickworks' news (api/_announce.js).
    mail,
    news,
    // Whether their profile shows whom they follow (supabase/follows.sql).
    follows,
    // What their profile shows besides its name (supabase/profile_shows.sql),
    // and the models they may choose from for it.
    showcase: { ...shows, models: theirs.filter((one) => ID.test(String(one.id)))
      .map((one) => ({ id: one.id, name: one.name, picture: one.has_image === true })) },
    // Their founding number, or null, and the number the next founding
    // builder gets (null once the hundred are): a new profile's first card
    // says it (web/profile.js firstAct; uxaudit16 #8).
    founder: { no: founderNo, next: founderNext },
  });
}

async function saveProfile(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const handle = String(body.handle ?? "").trim().toLowerCase();
  if (!HANDLE.test(handle) || handle.includes("--")) {
    throw new Refusal("a handle is 3 to 24 letters, digits and single hyphens, starting and ending "
      + "with a letter or a digit");
  }
  const handleSaid = handleTrouble(handle);
  if (handleSaid) throw new Refusal(handleSaid, 409);
  const name = cleanLine(body.name, 40);
  if (!name) throw new Refusal("give the name to show on your profile: whatever you like to be called here");
  const bio = cleanLines(body.bio, 300, "what you say about yourself");
  checkNames({ "That name": [name, "name"], "What you say about yourself": [bio, "words"] });
  const young = await publicTrouble(account, { profile: true });
  if (young) throw new Refusal(young, 422);
  await counted(account, "profile");
  const now = new Date().toISOString();
  try {
    const rows = await db("people?on_conflict=account", { method: "POST",
      body: { account, handle, name, bio, updated_at: now },
      prefer: "resolution=merge-duplicates,return=representation" });
    const saved = rows[0] || {};
    // Named so at once in a Build together session they are in, as the
    // others see them there (api/together.js shownName). A poll looks at
    // its person's name again only once it has waited 5 s, and a session
    // with a change every 2 s from anyone never named them (2026-10-31).
    if (await shownPublicly(account).catch(() => false)) {
      await db(`together_people?account=eq.${account}&left_at=is.null&removed_at=is.null`, {
        method: "PATCH", body: { name: String(saved.name || name).slice(0, 40) } }).catch(() => {});
    }
    return response.status(200).json({ handle: saved.handle, name: saved.name, bio: saved.bio,
      url: `${originOf(request)}/u/${saved.handle}` });
  } catch (trouble) {
    if (/: 409$/.test(trouble.message)) throw new Refusal("somebody already has that handle: choose another", 409);
    throw trouble;
  }
}

async function profile(request, response) {
  const handle = String(request.query?.handle || "").toLowerCase();
  // What they earned is said in the language the page asks in (?lang=).
  const lang = String(request.query?.lang || "en");
  const tests = testsAsked(request.query);
  const person = await personOf(handle);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : "no-cache");
  if (!person) return response.status(404).json({ error: "nobody has that handle" });
  const origin = originOf(request);
  // Who they are and their models are what was asked for; the rest is
  // beside them, and one not read is null (orUnknown), said as unknown.
  const unknown = (read) => orUnknown("people", read);
  const [page, about, built, follows, designer, shows, liked, wins, levels, founder] = await Promise.all([
    models(origin, { owner: person.account, tests, sort: "top" }, pageOf(request.query || {})),
    unknown(db("rpc/profile_page", { method: "POST", body: { wanted: handle, tests } })),
    unknown(builtBy(origin, person, tests)),
    unknown(followsOf(handle)),
    unknown(designerOf(originOf(request), handle, tests)),
    unknown(showsOf(person.account)),
    likedShown(person.account, tests),
    unknown(winsBy(person.account, tests)),
    unknown(levelsOf(person.account, tests)),
    founderOf(person.account),
  ]);
  // What their models earned (supabase/designers.sql), and each card's
  // comments beside its builds and remixes, and what it won: the same
  // cards as the page's, for its Show more.
  const earned = designer && designer.ready ? designer : null;
  const cards = (await withWins(page.models, tests))
    .map((card) => (earned ? { ...card, comments: earned.cards[card.id]?.comments ?? 0 } : card));
  const showcase = await unknown(showcaseOf(origin, person, shows, tests));
  return response.status(200).json(await withFaces({ handle: person.handle, name: person.name, bio: person.bio,
    since: person.created_at, models_count: about ? about.models ?? 0 : null, likes: about ? about.likes ?? 0 : null,
    // How many models they liked, when they chose to show which: else null.
    liked_count: liked,
    followers: follows ? follows.followers : null, following: follows ? follows.following : null,
    designer: earned ? { models: earned.models, builds: earned.builds, remixes: earned.remixes,
      comments: earned.comments, tested: earned.tested, likes: earned.likes, builders: earned.builders,
      followers: follows ? follows.followers : null, photos: earned.photos } : null,
    collections: about ? about.collections ?? [] : null, built, url: `${origin}/u/${person.handle}`,
    links: showcase && showcase.links, banner: showcase && showcase.banner, pins: showcase && showcase.pins,
    // What they earned (docs/SOCIAL.md U13), as their page has it, and
    // their level on every track, for your own profile's Achievements tab:
    // null before supabase/achievements.sql.
    achievements: inLanguage(lang, lang === "en" ? null : siteWords(lang), () => achievementsOf({ about, earned, built, wins, levels, founder })),
    levels, founder, ...page, models: cards }));
}

/// How many models [account] liked, when they chose to show which (and
/// avatars.sql is applied); else null, and no Likes tab.
async function likedShown(account, tests) {
  const choice = (await orUnknown("people", likesChoiceOf(account))) || { ready: false };
  return choice.ready && choice.shows_likes ? orUnknown("people", likesCount(account, tests)) : null;
}

/// A page of the models [person] liked, as cards: only when they chose to
/// show them; null when they did not.
async function likedPage(origin, person, page, tests) {
  if ((await likedShown(person.account, tests)) === null) return null;
  const { rows, more } = await likedRows(person.account, { size: PER_PAGE, skip: (page - 1) * PER_PAGE, tests });
  return { page, per_page: PER_PAGE, more, models: rows.map((row) => cardOf(origin, row)) };
}

/// GET ?op=likes&handle=X&page=N: the models X liked, when X shows them.
async function likes(request, response) {
  const handle = String(request.query?.handle || "").toLowerCase();
  const tests = testsAsked(request.query);
  const person = await personOf(handle);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : "no-cache");
  if (!person) return response.status(404).json({ error: "nobody has that handle" });
  const page = await likedPage(originOf(request), person, pageOf(request.query || {}), tests);
  if (!page) return response.status(404).json({ error: "they do not show the models they liked" });
  return response.status(200).json(await withFaces({ handle: person.handle, ...page,
    models: await withWins(page.models, tests) }));
}

/// POST ?op=likes_choice {shows}: whether the caller's profile shows the
/// models they liked. Off until they turn it on.
async function saveLikesChoice(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const shows = request.body?.shows;
  if (typeof shows !== "boolean") throw new Refusal("say shows: true or shows: false");
  const person = (await db(`people?account=eq.${account}&select=handle`))[0];
  if (!person) throw new Refusal("make your profile first: a name and a handle", 409);
  const young = await publicTrouble(account, { profile: true });
  if (young) throw new Refusal(young, 422);
  await counted(account, "likes_choice");
  return response.status(200).json(await chooseLikes(account, shows));
}

// ---------------------------------------------------------------------------
// Your own picture as your avatar (api/_avatars.js).

/// POST ?op=avatar {picture, type, minifig?}: the square Edit profile
/// cropped, or the minifigure its maker drew with what it was made of
/// (api/_avatars.js recipeShape), kept as the caller's avatar.
async function saveAvatar(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const recipe = body.minifig === undefined || body.minifig === null ? null : recipeShape(body.minifig);
  if (body.minifig !== undefined && body.minifig !== null && !recipe) {
    throw new Refusal("that is not a minifigure the maker makes: a face, hair or a hat, a print and colours from its lists");
  }
  // A hair of their own only if it is theirs: a mould kept on this account
  // for a minifigure's hair (api/_moulds.js).
  if (recipe && ownMould(recipe.hd) && !(await wearsOwn(account, recipe.hd))) {
    throw new Refusal("that hair is not one of your own moulds: save it in the studio's minifig builder, signed in, first", 403);
  }
  const kept = await keepAvatar(account, body.picture, String(body.type || ""), async () => {
    const person = (await db(`people?account=eq.${account}&select=handle`))[0];
    if (!person) throw new Refusal("make your profile first: a name and a handle", 409);
    const young = await publicTrouble(account, { profile: true });
    if (young) throw new Refusal(young, 422);
    await counted(account, "avatar");
  }, recipe);
  return response.status(200).json(kept);
}

/// POST ?op=avatar_remove: the caller's own picture taken off.
async function dropOwnAvatar(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  await counted(account, "avatar");
  return response.status(200).json(await dropAvatar(account));
}

// ---------------------------------------------------------------------------
// Your own moulds (api/_moulds.js, supabase/own_moulds.sql).

/// POST ?op=mould {id, slot, text}: a mould the studio saved, kept on the
/// caller's account.
async function saveMould(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const mould = mouldOf(request.body);
  return response.status(200).json(await keepMould(account, mould, () => counted(account, "mould")));
}

/// GET ?op=moulds: the caller's moulds, without their text.
async function ownMoulds(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const account = await signedIn(request);
  return response.status(200).json(await mouldsOf(account));
}

/// POST ?op=mould_remove {id}: that mould taken off the caller's account.
async function dropMould(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  await counted(account, "mould_remove");
  return response.status(200).json(await removeMould(account, request.body));
}

/// GET ?op=mould&id=M: its text, for its owner alone (hairreview M1: a worn
/// mould of 2 MB was read by anybody, uncached, unlimited). An id is its
/// text, so a browser keeps it for good and never asks again; the CDN never
/// keeps it. Each read is counted, as a look for people is.
async function mouldServe(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const account = bearer(request) ? await signedIn(request) : null;
  if (account) await counted(account, "mould_read");
  const found = await mouldText(String(request.query?.id || ""), account);
  if (!found) {
    return response.status(404).json({ error: "there is no mould of that name you may see" });
  }
  // No Vary on the session: the text is the id's whoever asks, and the
  // token a browser sends is new every hour.
  response.setHeader("Cache-Control", "private, max-age=31536000, immutable");
  return response.status(200).json({ id: String(request.query.id), text: found.text });
}

// The minifigure made from a handle never changes (web/card.js minifigOf),
// so its picture is kept a day in a browser and a month at the CDN.
const MINIFIG_CACHE = `public, max-age=86400, s-maxage=2592000, ${STALE_IF_ERROR}`;

/// GET ?op=avatar&id=P: a person's own picture, while it may be shown.
/// &handle=X instead: the minifigure made from their handle, the avatar
/// everybody without a picture of their own is shown as (api/_minifig.js),
/// while their page may be shown: a search engine's image of them (seo2),
/// as another site's default avatar is.
async function avatarServe(request, response) {
  if (request.query?.handle !== undefined) {
    const person = await personOf(String(request.query.handle).toLowerCase());
    if (!person) return response.status(404).setHeader("Cache-Control", "no-store").end("");
    // Brickworks' own account is its mark, never a minifigure (web/card.js avatarHtml).
    if (person.handle === HOUSE_HANDLE) {
      return response.status(302).setHeader("Location", "/favicon-512.png").setHeader("Cache-Control", MINIFIG_CACHE).end("");
    }
    const jpeg = await minifigJpeg(minifigOf(person.handle));
    response.setHeader("Content-Type", "image/jpeg");
    response.setHeader("X-Content-Type-Options", "nosniff");
    response.setHeader("Cache-Control", MINIFIG_CACHE);
    return response.status(200).end(jpeg);
  }
  const file = await avatarFile(String(request.query?.id || ""), shownPublicly);
  if (!file) return response.status(404).setHeader("Cache-Control", "no-store").end("");
  response.setHeader("Content-Type", "image/jpeg");
  response.setHeader("X-Content-Type-Options", "nosniff");
  // Kept at the CDN for PICTURE_KEPT seconds, never stale, so a picture
  // taken out or taken off is gone from every cache that soon: one gone
  // answers 404, which no copy stands in for. A new picture has a new
  // address. Only while this answers 5xx (storage in a burst of 429s and
  // 502s, uxaudit8 #8) does the CDN show its last copy, ten minutes at most.
  response.setHeader("Cache-Control", AVATAR_CACHE);
  return response.status(200).end(file);
}

/// A person's own picture as the CDN keeps it (avatarServe).
const AVATAR_CACHE = `${PICTURE_CACHE}, stale-if-error=600`;

// ---------------------------------------------------------------------------
// Likes, favourites and lists.

async function marks(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const account = await signedIn(request);
  const id = String(request.query?.id || "");
  if (!ID.test(id)) throw new Refusal("name a link: ?id=<ten characters>");
  const [liked, kept, lists] = await Promise.all([
    db(`model_likes?model=eq.${id}&account=eq.${account}&select=model`),
    db(`model_favourites?model=eq.${id}&account=eq.${account}&select=model`),
    db(`model_collections?owner=eq.${account}&select=id,name,public&order=updated_at.desc`),
  ]);
  // Which of the caller's own lists hold it: every list's would stop at
  // 1,000 rows for a model in more than that many (review of lists1).
  const ids = lists.map((list) => list.id).filter((one) => ID.test(String(one)));
  const holding = ids.length ? await db(`model_collection_items?model=eq.${id}&collection=in.(${ids.join(",")})&select=collection`) : [];
  const has = new Set(holding.map((row) => row.collection));
  return response.status(200).json({ liked: liked.length > 0, favourite: kept.length > 0,
    collections: lists.map((list) => ({ ...list, has: has.has(list.id) })) });
}

async function toggle(request, response, table) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const id = String(request.query?.id || "");
  const on = request.body?.on;
  if (typeof on !== "boolean") throw new Refusal("say on: true or on: false");
  if (!(await publishedModel(id))) throw new Refusal("there is no shared model at that link", 404);
  await counted(account, table === "model_likes" ? "like" : "favourite");
  // No like across a block, either way (supabase/block.sql's trigger says
  // it whatever writes): the one blocked is told only that it can't be.
  if (on && table === "model_likes") refuseFor(await standing(account, { model: id }), "like");
  if (on) {
    if (table === "model_favourites") {
      // Counted by the database: a read stops at 1,000 rows (review of lists1).
      const kept = await dbCount(`model_favourites?account=eq.${account}`);
      if (kept >= MOST_FAVOURITES) throw new Refusal(`you keep ${MOST_FAVOURITES} already: let one go first`, 409);
    }
    await db(`${table}?on_conflict=model,account`, { method: "POST", body: { model: id, account },
      prefer: "resolution=ignore-duplicates" });
  } else {
    await db(`${table}?model=eq.${id}&account=eq.${account}`, { method: "DELETE" });
  }
  // The like is kept: a new count that cannot be read is null, unknown,
  // not a like refused (shareread, 2026-11-03).
  if (table === "model_likes") {
    const stats = await orUnknown("people", db(`model_stats?model=eq.${id}&select=likes`));
    return response.status(200).json({ id, liked: on, likes: stats && (Number(stats[0]?.likes) || 0) });
  }
  return response.status(200).json({ id, favourite: on });
}

async function favourites(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const account = await signedIn(request);
  return response.status(200).json(await withFaces(await models(originOf(request),
    { favourites: account, private: true, sort: "added" }, pageOf(request.query || {}))));
}

/// A list, as its owner or anybody may see it: {id, name, description,
/// public, owner, by, count, all}, or null when the asker may not. Its
/// counts have test models in them only when asked for (tests).
async function listFor(id, account, tests = false) {
  if (!ID.test(id || "")) return null;
  const list = await db("rpc/collection_page", { method: "POST", body: { list: id, tests } });
  if (!list || typeof list !== "object") return null;
  if (!list.public && list.owner !== account) return null;
  return list;
}

async function ownList(id, account) {
  if (!ID.test(id || "")) return null;
  const rows = await db(`model_collections?id=eq.${id}&owner=eq.${account}&select=id,name,public,kind,taken_down_at`);
  return rows[0] || null;
}

async function saveList(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const name = cleanLine(body.name, 80);
  if (!name) throw new Refusal("give the list a name");
  const description = cleanLines(body.description, 500, "a list's description");
  if (body.public !== undefined && typeof body.public !== "boolean") throw new Refusal("public is true or false");
  checkNames({ "The collection's name": [name, "name"], "Its description": [description, "words"] });
  let id = body.id === undefined || body.id === null || body.id === "" ? "" : String(body.id);
  const was = id ? await ownList(id, account) : null;
  if (id && !was) throw new Refusal("there is no list of yours at that id", 404);
  // Taken down by the site's owner (/admin, supabase/lists.sql): theirs
  // still, and never public again.
  if (was?.taken_down_at && body.public === true) {
    throw new Refusal("Brickworks took this list down, so it stays private: it is still yours, with everything in it.", 403);
  }
  // Its order and the item it leads with (supabase/lists.sql), each kept
  // when not given: the cover one of what is in it, or none (its first four).
  if (body.sort !== undefined && body.sort !== "added" && body.sort !== "manual") throw new Refusal("sort is added or manual");
  let cover;
  if (body.cover === null || body.cover === "") cover = null;
  else if (body.cover !== undefined) {
    if (!id || !KEY.test(String(body.cover))) throw new Refusal("the cover is one of what is in the list");
    const [kind, key] = String(body.cover).split(/:(.*)/);
    const held = kind === "set" ? await db(`collection_sets?collection=eq.${id}&set_num=eq.${encodeURIComponent(key)}&select=set_num`)
      : await db(`model_collection_items?collection=eq.${id}&model=eq.${key}&select=model`);
    if (!held.length) throw new Refusal("the cover is one of what is in the list");
    cover = String(body.cover);
  }
  // Public, newly or still, and any at all for a row under 13: the age rule
  // (api/_trust.js).
  const young = await publicTrouble(account, { account: "kept", collection: body.public === true
    ? (was && was.public ? "kept" : true) : body.public === undefined && was?.public ? "kept" : false });
  if (young) throw new Refusal(young, 422);
  await counted(account, "collection");
  const now = new Date().toISOString();
  if (id) {
    const changed = { name, description, updated_at: now };
    if (body.public !== undefined) changed.public = body.public;
    if (body.sort !== undefined) changed.sort = body.sort;
    if (cover !== undefined) changed.cover = cover;
    await db(`model_collections?id=eq.${id}&owner=eq.${account}`, { method: "PATCH", body: changed });
  } else {
    const lists = await db(`model_collections?owner=eq.${account}&select=id&limit=${MOST_LISTS + 1}`);
    if (lists.length >= MOST_LISTS) throw new Refusal(`you have ${MOST_LISTS} lists already: delete one first`, 409);
    id = newId();
    await db("model_collections", { method: "POST",
      body: { id, owner: account, name, description, public: body.public === true, updated_at: now } });
  }
  const [saved, counts] = await Promise.all([listShown(id, account), setCounts([id])]);
  const n = counts.get(id) || { sets: 0, models: 0 };
  return response.status(200).json({ id, name: saved.name, description: saved.description,
    public: saved.public, kind: saved.kind === "want" ? "want" : null, sort: saved.sort, cover: saved.cover || null,
    down: Boolean(saved.taken_down_at), sets: n.sets, models: n.models, count: n.sets + n.models,
    url: `${originOf(request)}/c/${id}` });
}

async function dropList(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const id = String(request.query?.id || "");
  if (!(await ownList(id, account))) throw new Refusal("there is no list of yours at that id", 404);
  await db(`model_collections?id=eq.${id}&owner=eq.${account}`, { method: "DELETE" });
  return response.status(200).json({ id, deleted: true });
}

async function collect(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const list = await ownList(String(body.collection || ""), account);
  if (!list) throw new Refusal("there is no list of yours at that id", 404);
  const model = String(body.model || "");
  if (typeof body.on !== "boolean") throw new Refusal("say on: true or on: false");
  await counted(account, "collect");
  if (body.on) {
    if (!(await publishedModel(model))) throw new Refusal("there is no shared model at that link", 404);
    // Not a model of somebody either of them blocked: a public collection,
    // named as its owner likes, is shown on the model's page.
    refuseFor(await standing(account, { model }), "collect");
    const held = await db(`model_collection_items?collection=eq.${list.id}&select=model&limit=${MOST_IN_A_LIST + 1}`);
    if (held.length >= MOST_IN_A_LIST) throw new Refusal(`a list holds ${MOST_IN_A_LIST} models at most`, 409);
    await db("model_collection_items?on_conflict=collection,model", { method: "POST",
      body: { collection: list.id, model }, prefer: "resolution=ignore-duplicates" });
  } else {
    if (!ID.test(model)) throw new Refusal("name a model by its link's id");
    await db(`model_collection_items?collection=eq.${list.id}&model=eq.${model}`, { method: "DELETE" });
  }
  await db(`model_collections?id=eq.${list.id}`, { method: "PATCH", body: { updated_at: new Date().toISOString() } });
  return response.status(200).json({ collection: list.id, model, has: body.on });
}

/// A list and a page of it. Its owner, signed in, sees every published
/// model in it; anybody else, if it is public, the listed ones.
async function collection(request, response) {
  let account = null;
  if (bearer(request)) account = await signedIn(request);
  const tests = testsAsked(request.query);
  response.setHeader("Cache-Control", account ? "private, no-store" : tests ? TESTS_CACHE : "no-cache");
  const id = String(request.query?.id || "");
  const list = await listFor(id, account, tests);
  if (!list) return response.status(404).json({ error: "there is no list at that id" });
  const mine = list.owner === account;
  const origin = originOf(request);
  const page = await models(origin, { collection: id, private: mine, sort: "added", tests },
    pageOf(request.query || {}));
  return response.status(200).json(await withFaces({ id, name: list.name, description: list.description, public: list.public,
    by: list.by, count: mine ? list.all : list.count, mine, url: `${origin}/c/${id}`, ...page }));
}

// ---------------------------------------------------------------------------
// Reports.

/// What somebody says should not be in the gallery: a model, a profile, a
/// public collection or a comment, a reason, a note and a way to reach
/// them, kept for the site's owner. Signed in or not; counted by the
/// account, or by the visitor's key for the day when there is none. A
/// comment's report names its model too (supabase/comments.sql).
async function report(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const body = request.body && typeof request.body === "object" ? request.body : {};
  let account = null;
  if (bearer(request)) account = await signedIn(request);
  // A post in Talk: reported to Talk's own list (api/_talk.js, /admin › Talk).
  if (body.post !== undefined && body.post !== "") return reportPost(request, response, { account, reasons: REASONS });
  const named = ["model", "handle", "collection", "comment", "photo"].filter((key) => body[key] !== undefined && body[key] !== "");
  if (named.length !== 1) throw new Refusal("name one thing: a model, a profile's handle, a collection, a comment or a photo");
  const target = {};
  // A counter-notice (web/takedown.html): about a model, which may be out
  // of the gallery already, with a way to reach whoever sends it.
  const counter = body.counter === true;
  if (counter && named[0] !== "model") throw new Refusal("a counter-notice is about a model: give its link");
  if (counter && !cleanLine(body.contact, 200)) throw new Refusal("a counter-notice needs a way to reach you");
  if (named[0] === "model") {
    const there = counter
      ? ID.test(String(body.model)) && (await db(`shared_models?id=eq.${String(body.model)}&select=id`)).length > 0
      : await publishedModel(String(body.model));
    if (!there) throw new Refusal("there is no shared model at that link", 404);
    target.model = String(body.model);
  } else if (named[0] === "comment") {
    const comment = Number(body.comment);
    const model = await commentModel(comment);
    if (!model) throw new Refusal("there is no such comment", 404);
    target.model = model;
    target.comment = comment;
  } else if (named[0] === "photo") {
    // A photo of a build: about its model as far as the reports' own check
    // goes, and report_photos says which photo.
    const photo = await photoRow(String(body.photo));
    if (!photo || photo.removed_at || photo.hidden_at || !(await publishedModel(photo.model))) {
      throw new Refusal("there is no photo at that id", 404);
    }
    target.model = photo.model;
    target.photo = photo.id;
  } else if (named[0] === "handle") {
    const person = await personOf(String(body.handle).toLowerCase());
    if (!person) throw new Refusal("nobody has that handle", 404);
    target.handle = person.handle;
  } else {
    // A list shared by a link is reported from its page, with its key.
    const list = (await listFor(String(body.collection), account))
      || (LIST_LINK.test(String(body.link || "")) ? await listShown(String(body.collection), account, String(body.link)) : null);
    if (!list) throw new Refusal("there is no list at that id", 404);
    target.collection = list.id;
  }
  const reason = counter ? "other" : String(body.reason || "");
  if (!REASONS.has(reason)) throw new Refusal(`a reason is one of ${[...REASONS].join(", ")}`);
  let note = cleanLines(body.note, 1000, "a note");
  if (counter && !/^Counter-notice\b/.test(note || "")) note = `Counter-notice. ${note || ""}`.trim().slice(0, 1000);
  const contact = cleanLine(body.contact, 200) || null;
  const visitor = account ? null : visitorKey(request, "report");
  await counted(account || visitor, "report");
  const { photo: aboutPhoto, ...about } = target;
  const made = await db("reports", { method: "POST", body: { ...about, reason, note, contact: contact && contact.length >= 3 ? contact : null,
    reporter: account, visitor }, prefer: "return=representation" });
  if (aboutPhoto && Array.isArray(made) && made[0]?.id) await reportPhoto(made[0].id, aboutPhoto);
  // A house reported from the village (api/_village.js) hides there at once,
  // until the owner dismisses the report in /admin › Moderation.
  if (body.village === true && about.model && Array.isArray(made) && made[0]?.id) {
    await db(`village_houses?model=eq.${about.model}`, { method: "PATCH", body: { hidden_by: made[0].id } }).catch((trouble) => {
      console.error(`people: village hide: ${String(trouble?.message || trouble).slice(0, 160)}`);
    });
  }
  // To the owner, by email, if this hour has not had its one (a test's,
  // rendered and recorded only). A digest that does not go is no reason
  // to tell the person their report did not: it is kept, and goes next.
  let digest = { state: "none" };
  try {
    if (Array.isArray(made) && made[0]?.id) digest = await sendDigest({ origin: originOf(request), report: made[0].id });
  } catch (trouble) {
    console.error(`people: report digest: ${String(trouble?.message || trouble).slice(0, 160)}`);
  }
  return response.status(200).json({ reported: true, ...(digest.state === "dry"
    ? { digest: { state: "dry", id: digest.digest, reports: digest.reports } } : {}) });
}

/// The hourly knock: this hour's email of the owner's reports, if any
/// wait and it has not gone, and the day's email of new comments to each
/// model's owner who asked for one and has not had it today. Anybody may
/// knock; nothing else can be sent.
async function knock(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const origin = originOf(request);
  const sent = await sendDigest({ origin });
  let comments = [];
  try {
    comments = (await sendCommentDigests({ origin })).digests;
  } catch (trouble) {
    console.error(`people: comment digests: ${String(trouble?.message || trouble).slice(0, 160)}`);
  }
  // A link's owner who asked to be told (api/_link_watch.js): one summary of what came since its day's mail.
  let links = [];
  try {
    links = (await sendLinkSummaries({ origin })).links;
  } catch (trouble) {
    console.error(`people: link summaries: ${String(trouble?.message || trouble).slice(0, 160)}`);
  }
  return response.status(200).json({ state: sent.state, reports: sent.reports || 0,
    comments: comments.map((one) => one.state), links: links.map((one) => one.state) });
}

// ---------------------------------------------------------------------------
// Photos of real builds (api/_builds.js).

/// Said of a photo to anybody: never whose account it is, only the name
/// they show, if they made a profile.
export function photoSaid(origin, photo) {
  return { id: photo.id, model: photo.model, words: photo.words, width: photo.width, height: photo.height,
    at: photo.at, by: photo.by, ...photoUrls(origin, photo.id),
    page: `${origin}/m/${photo.model}#photo-${photo.id}`, ...(photo.hidden ? { hidden: true } : {}) };
}

/// The age rule for a photo, in words, before the database's.
const oldEnough = (account) => async () => {
  const young = await publicTrouble(account, { photo: true });
  if (young) throw new Refusal(young, 422);
};

/// The model a photo is of: published, not taken out; with its owner.
async function photoModel(id) {
  if (!ID.test(id || "")) return null;
  const rows = await db(`shared_models?id=eq.${id}&published=is.true&barred=is.false&select=id,owner,listed`);
  return rows[0] || null;
}

async function photoStart(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const model = await photoModel(String(body.model || ""));
  if (!model) throw new Refusal("there is no shared model at that link", 404);
  // Not on the models of somebody who blocked them, nor of whom they blocked.
  refuseFor(await standing(account, { model: model.id }), "photo");
  const started = await startPhoto(account, model.id, { type: String(body.type || ""), size: Number(body.size) },
    async () => {
      await oldEnough(account)();
      await counted(account, "photo");
    });
  return response.status(200).json(started);
}

async function photoKeep(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  const model = await photoModel(String(body.model || ""));
  if (!model) throw new Refusal("there is no shared model at that link", 404);
  const words = cleanLine(body.words, MAX_WORDS) || null;
  checkNames({ "What you say about it": [words, "words"] });
  refuseFor(await standing(account, { model: model.id }), "photo");
  const kept = await keepPhoto(account, model.id, String(body.ticket || ""), words, oldEnough(account));
  const origin = originOf(request);
  return response.status(201).json(photoSaid(origin, { ...kept, model: model.id, at: new Date().toISOString(),
    by: (await db(`people?account=eq.${account}&select=handle,name`))[0] || null }));
}

/// The photos of a model that may be shown; signed in, the caller's own on
/// it (how many more they may add) and, for its owner, the hidden ones.
async function photos(request, response) {
  const model = await photoModel(String(request.query?.id || ""));
  let account = null;
  if (bearer(request)) account = await signedIn(request);
  response.setHeader("Cache-Control", account ? "private, no-store" : "public, max-age=0, s-maxage=30, stale-while-revalidate=30");
  if (!model) return response.status(404).json({ error: "there is no shared model at that link" });
  const owner = account !== null && model.owner === account;
  const origin = originOf(request);
  const shown = await photosWhere(`model=eq.${model.id}`, shownPublicly, { hidden: owner });
  const mine = account ? await photosWhere(`model=eq.${model.id}&account=eq.${account}`, async () => true,
    { hidden: true, limit: 3 }) : [];
  return response.status(200).json(await withFaces({ model: model.id, owner, photos: shown.map((one) => photoSaid(origin, one)),
    mine: mine.map((one) => photoSaid(origin, one)), left: account ? Math.max(0, 3 - mine.length) : null }));
}

/// More like X: the designers closest to X's work, each with how the caller
/// stands with them, so Follow is drawn at once. Signed out the same for
/// everybody, so kept briefly by the CDN; signed in, the caller's own.
async function alike(request, response) {
  const asker = bearer(request) ? await signedIn(request) : null;
  const tests = testsAsked(request.query);
  const person = await personOf(String(request.query?.handle || "").toLowerCase());
  response.setHeader("Cache-Control", asker || tests ? "private, no-store" : SHARED_CACHE);
  if (!person) return response.status(404).json({ error: "nobody here has that handle" });
  const designers = await designersAlike(person, asker, tests);
  // On their own page they are offered designers like them to follow.
  return response.status(200).json(await withFaces({ handle: person.handle, name: person.name, designers,
    yours: Boolean(asker) && asker === person.account }));
}

// ---------------------------------------------------------------------------
// @ in a comment's box (socialtails, 2026-11-06): the people on the page
// first (web/model-page.js pickMentions), then anybody whose profile may be
// named, as Behance and Sketchfab offer, found by what follows the @.

/// What may follow an @ to be looked for beyond the page: 2 to 23 of a
/// handle's letters, digits and hyphens. One letter would list a good part
/// of everybody, a page of 40 at a time.
export const NAMED = /^[a-z0-9-]{2,23}$/;
/// [q] as people_find looks for it, cut to a handle's 23 characters and in
/// lower case; null for one it does not look for.
export function namedOf(q) {
  const asked = String(q || "").toLowerCase().slice(0, 23);
  return NAMED.test(asked) ? asked : null;
}
/// How many people the box offers.
export const NAMED_MOST = 6;

/// [rows] ({account, handle, name}) that [q] may mean, best first: the
/// handle typed whole, then one it starts, then a name it starts, then a
/// word of a name; the shorter handle first between equals, then by
/// handle. Pure.
export function peopleRanked(rows, q) {
  const asked = String(q || "").toLowerCase();
  const rank = (one) => {
    const handle = String(one.handle || "");
    const name = String(one.name || "").toLowerCase();
    if (handle === asked) return 0;
    if (handle.startsWith(asked)) return 1;
    if (name.startsWith(asked)) return 2;
    return name.split(/[^\p{L}\p{N}]+/u).some((word) => word.startsWith(asked)) ? 3 : 4;
  };
  return (rows || []).map((one) => ({ one, at: rank(one) })).filter(({ at }) => at < 4)
    .sort((a, b) => a.at - b.at || a.one.handle.length - b.one.handle.length || (a.one.handle < b.one.handle ? -1 : 1))
    .map(({ one }) => one);
}

/// The profiles [q] may mean that may be named, at most NAMED_MOST:
/// [{handle, name}]. [may] says whether an account may be (api/_trust.js
/// mayBeNamed). The handles it starts are asked apart and first, eight at
/// most, so a handle typed whole is never crowded out by names that sort
/// before it; then the names.
export async function peopleFound(q, may) {
  const asked = namedOf(q);
  if (!asked) return [];
  const names = `(name.ilike.${asked}*,name.ilike."* ${asked}*")`;
  const [handles, named] = await Promise.all([
    db(`people?handle=like.${asked}*&select=account,handle,name&order=handle&limit=8`),
    db(`people?or=${encodeURIComponent(names)}&select=account,handle,name&order=handle&limit=40`),
  ]);
  const rows = [...handles, ...named.filter((one) => !handles.some((own) => own.account === one.account))];
  const out = [];
  // In order, a few at a time, asked together, until six may be named.
  const waiting = peopleRanked(rows, asked);
  while (out.length < NAMED_MOST && waiting.length) {
    const batch = waiting.splice(0, NAMED_MOST - out.length + 2);
    const allowed = await Promise.all(batch.map((one) => may(one.account)));
    batch.forEach((one, i) => {
      if (allowed[i] && out.length < NAMED_MOST) out.push({ handle: one.handle, name: one.name });
    });
  }
  return out;
}

/// GET ?op=people_find&q=P: asked by somebody signed in, each look counted
/// (a page of profiles is not for anybody to read through), and each answer
/// theirs alone; a probe's (tests=1) offers test accounts too.
async function peopleFind(request, response) {
  response.setHeader("Cache-Control", "private, no-store");
  const who = await signedIn(request);
  const tests = testsAsked(request.query);
  const q = String(request.query?.q || "").toLowerCase().slice(0, 23);
  if (!namedOf(q)) return response.status(200).json({ q, people: [] });
  await counted(who, "people_find");
  const found = await peopleFound(q, (account) => mayBeNamed(account, { tests }));
  // Never anybody the asker blocked (supabase/block.sql). Whoever blocked
  // the asker is offered as to anybody: missing from the @ list, they would
  // be told it; a comment names neither (api/_comments.js mention).
  const barred = found.length && who ? await blockedHandles(who) : new Set();
  return response.status(200).json({ q, people: found.filter((one) => !barred.has(one.handle)) });
}

/// The gallery's Builds tab, page N: the same for everybody, so kept briefly
/// by the CDN, as the gallery's list is; a probe's (tests=1) never.
async function builds(request, response) {
  const tests = testsAsked(request.query);
  const page = pageOf(request.query || {});
  const said = await galleryBuilds({ origin: originOf(request), page, tests, q: String(request.query?.q || ""),
    shown: shownPublicly });
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : SHARED_CACHE);
  return response.status(200).json(await withFaces({ page, ...said }));
}

async function photoServe(request, response) {
  const file = await photoFile(String(request.query?.id || ""), shownPublicly,
    { card: String(request.query?.size || "") === "card" });
  if (!file) return response.status(404).setHeader("Cache-Control", "no-store").end("");
  response.setHeader("Content-Type", "image/jpeg");
  response.setHeader("X-Content-Type-Options", "nosniff");
  // Kept at the CDN for PICTURE_KEPT seconds, never stale, so a photo
  // hidden or taken out is gone from every cache that soon.
  response.setHeader("Cache-Control", PICTURE_CACHE);
  return response.status(200).end(file);
}

async function photoHide(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const account = await signedIn(request);
  const body = request.body && typeof request.body === "object" ? request.body : {};
  if (typeof body.on !== "boolean") throw new Refusal("say on: true or on: false");
  await counted(account, "photo_hide");
  return response.status(200).json(await hidePhoto(account, String(body.photo || ""), body.on));
}

/// What [person] built that may be shown: their photos on models in the
/// gallery (a test model's only when asked for), each with its model's name.
async function builtBy(origin, person, tests) {
  const built = await photosWhere(`account=eq.${person.account}`, shownPublicly);
  const ids = [...new Set(built.map((one) => one.model))];
  const models = ids.length ? await db(`shared_models?id=in.(${ids.join(",")})&published=is.true&barred=is.false`
    + "&listed=is.true&select=id,name,test") : [];
  const named = new Map(models.filter((one) => tests || !one.test).map((one) => [one.id, one.name]));
  return built.filter((one) => named.has(one.model))
    .map((one) => ({ ...photoSaid(origin, one), model_name: named.get(one.model) }));
}

// ---------------------------------------------------------------------------
// The pages.

/// Its policy: itself, and the sign-in service for a report made signed in
/// (web/report.js, web/account.js).
function pageCsp() {
  let signIn = "";
  try {
    signIn = new URL(process.env.SUPABASE_URL || "").origin;
  } catch {
    signIn = "";
  }
  return "default-src 'none'; script-src 'self'; img-src 'self'; style-src 'self' 'unsafe-inline'; "
    + `connect-src 'self'${signIn ? ` ${signIn}` : ""}; base-uri 'none'; form-action 'none'; frame-ancestors 'none'`;
}

function html(response, status, body, { tests = false, unlisted = false, kept = null } = {}) {
  if (response.betaSaid) body = sayBeta(body, response.betaSaid);
  // A person's page, there ([kept]: {request, account}): kept minutes
  // (PAGE_KEPT), its Follow button's answer the followers and whether it
  // is the visitor's own; never asked with a session (keptFor), and filed
  // under the account, so barring or deleting it takes the page at once.
  const long = Boolean(kept) && status === 200 && !tests && !unlisted;
  if (long) {
    body = madeMarked(body);
    tagged(response, [PAGE_TAGS.account(kept.account)]);
  }
  response.setHeader("Content-Type", "text/html; charset=utf-8");
  response.setHeader("Content-Security-Policy", pageCsp());
  response.setHeader("X-Content-Type-Options", "nosniff");
  response.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
  // Kept briefly by the CDN, as a model's page is (api/share.js SHARED_CACHE);
  // never a page with test models on it. A page opened by a link of its
  // own ([unlisted]: a list shared by a link, lists2a) is kept by nobody,
  // so a link revoked opens nothing from the next request, and is never
  // indexed; nor is the page a wrong or revoked link gets.
  if (unlisted) {
    response.setHeader("Cache-Control", "private, no-store");
    response.setHeader("X-Robots-Tag", "noindex, nofollow");
  } else {
    response.setHeader("Cache-Control", tests ? TESTS_CACHE : long ? keptFor(kept.request, PAGE_KEPT) : PAGE_SHORT);
  }
  return response.status(status).end(body);
}

/// What a search engine reads of a page (seo2): [data] in schema.org's
/// words as JSON-LD, its fields left undefined left out. A data block,
/// never run, so the page's policy has nothing to allow; its "<" written
/// as \u003c, so nothing a person typed can end it.
const structuredHtml = (data) => `<script type="application/ld+json">${JSON.stringify(data).replace(/</g, "\\u003c")}</script>\n`;
/// A count of [action]s, as schema.org's InteractionCounter.
const counter = (action, n) => ({ "@type": "InteractionCounter", interactionType: `https://schema.org/${action}`,
  userInteractionCount: Number(n) || 0 });

/// A person's page, for a search engine: a ProfilePage about a Person, with
/// the numbers the page shows, as Google reads a profile: their followers as
/// interactionStatistic, what they did themselves (their models as
/// WriteAction, whom they follow) as agentInteractionStatistic. A number not
/// read is left out, never said to be 0. Their image is their picture, or
/// the tile they are shown as (?op=avatar&handle=); [links], where else they
/// are, as sameAs.
function profileData(origin, { url, person, earned, about, follows, links }) {
  const ready = follows && follows.ready;
  const made = earned ? earned.models : about?.models;
  const did = [...(made == null ? [] : [counter("WriteAction", made)]), ...(ready ? [counter("FollowAction", follows.following)] : [])];
  return structuredHtml({
    "@context": "https://schema.org", "@type": "ProfilePage", url,
    mainEntity: {
      "@type": "Person", name: person.name, alternateName: `@${person.handle}`, identifier: person.handle,
      url: `${origin}/u/${person.handle}`, description: person.bio || undefined,
      image: `${origin}${person.picture || `/api/people?op=avatar&handle=${person.handle}`}`,
      sameAs: links.length ? links.map((link) => link.href) : undefined,
      interactionStatistic: ready ? [counter("FollowAction", follows.followers)] : undefined,
      agentInteractionStatistic: did.length ? did : undefined,
    },
  });
}

/// A public list's page, for a search engine: a CollectionPage whose parts
/// are the [cards] on this page, each where its card links ([here], the
/// page's language). A set is a CreativeWork named as its own page names
/// it, never a Product (api/_sets.js). [about]: the page's description,
/// when the list has none of its own.
function listData(origin, { url, here, list, about, image, updated, follows, cards }) {
  return structuredHtml({
    "@context": "https://schema.org", "@type": "CollectionPage", name: list.name, url, description: list.description || about,
    image: image || undefined, dateModified: Number.isFinite(updated) ? new Date(updated).toISOString() : undefined,
    author: list.by ? { "@type": "Person", name: list.by.name, url: `${origin}/u/${list.by.handle}` } : undefined,
    interactionStatistic: follows && follows.ready ? [counter("FollowAction", follows.followers)] : undefined,
    hasPart: cards.map((card) => (card.library ? {
      "@type": "CreativeWork", name: say("LEGO® set {title}", { title: `${card.library.set} ${card.name}` }),
      url: `${origin}${here}${card.library.page}`, identifier: card.library.set,
      image: card.library.picture ? `${origin}${card.library.picture}` : undefined,
    } : {
      "@type": "CreativeWork", name: card.name, url: `${origin}${here}/m/${card.id}`, image: card.image || undefined,
    })),
  });
}

/// A page's <head>; in a language, [lang], with [words] for its scripts
/// (web/card.js say), [alternates], the links to its copies, and [data],
/// its structured data (structuredHtml).
/// [type] its og:type: a person's page is a profile, a list's a website
/// (seoperfect: every list said profile).
function head(origin, { title, about, url, image, robots = "", mine = false, share = false, paged = "", lang = "en", words = null,
  alternates = "", photos = false, data = "", type = "website" }) {
  const scriptWords = words ? wordsScript(lang) : "";
  // A model's picture as its link card picture, the size said below (linkPicture).
  const card = linkPicture(image || `${origin}/share.png`);
  return `<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(about)}">
${robots ? `<meta name="robots" content="${robots}">\n` : ""}${url ? `<link rel="canonical" href="${escapeHtml(url)}">\n` : ""}${alternates ? `${alternates}\n` : ""}${data}<meta property="og:type" content="${type}">
<meta property="og:site_name" content="Brickworks">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(about)}">
${url ? `<meta property="og:url" content="${escapeHtml(url)}">\n` : ""}<meta property="og:image" content="${escapeHtml(card)}">
${linkPictureSized(card) ? '<meta property="og:image:width" content="1200">\n<meta property="og:image:height" content="630">\n' : ""}<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(about)}">
<meta name="twitter:image" content="${escapeHtml(card)}">
<link rel="icon" href="/icon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" sizes="32x32" type="image/png">
${paged}${scriptWords}${siteChrome(lang).head}
<link rel="stylesheet" href="${STYLES.site}">
<link rel="stylesheet" href="${STYLES.directory}">
<script src="/report.js" type="module"></script>
<script src="/follow.js" type="module"></script>
<script src="/keep.js" type="module"></script>
<script src="/live-now.js" type="module"></script>${paged ? `
<script src="/pager.js" type="module"></script>` : ""}${mine ? `
<script src="/designs.js" type="module"></script>` : ""}${mine || share ? `
<script src="/person.js" type="module"></script>` : ""}${photos ? `
<script src="/photos.js" type="module"></script>` : ""}`;
}

/// A page of the directory. [cards]: the models its cards are drawn for,
/// whose marks that nearly all carry are left off (web/card.js quietMarks).
/// [paged]: the page before and after this one, for its head
/// (web/pager.js pagerLinks), when it holds a list that is paged.
///
/// In German, French or Spanish ([lang]) as a person's page is (/de/u/X),
/// with that copy's header and footer and [words] for its scripts.
function page(origin, { title, about, url, image, robots, main, mine = false, share = false, cards = [], paged = "", lang = "en",
  words = null, alternates = "", photos = false, data = "", type = "website" }) {
  const { header, footer } = siteChrome(lang);
  const quiet = quietMarks(cards.map(marksOf));
  return `<!doctype html>
<html lang="${lang}">
<head>
${head(origin, { title, about, url, image, robots, mine, share, paged, lang, words, alternates, photos, data, type })}
</head>
<body${quiet ? ` data-quiet="${quiet}"` : ""}>
<a class="skip" href="#main">${asText(say("Skip to content"))}</a>
${header}
<main id="main">
${main}
</main>
${footer}
</body>
</html>`;
}

function missingPage(origin, what, lang = "en", words = null) {
  const at = lang === "en" ? "" : `/${lang}`;
  return page(origin, { title: say("{what} — Brickworks", { what }), about: say("A page of the Brickworks gallery."), robots: "noindex",
    lang, words, main: `<div class="wrap gone"><h1>${escapeHtml(what)}</h1>
  <p class="lede">${asText(say("The address may be mistyped, or what was here has gone."))}</p>
  <div class="actions"><a class="cta" href="${at}/gallery">${asText(say("See the gallery"))}</a></div></div>` });
}

/// A day as the page's language writes it: "1 October 2026", "1. Oktober 2026".
const DAYS = new Map();
const daySaid = (at) => {
  const locale = globalThis.brickworksLang?.locale || "en-GB";
  if (!DAYS.has(locale)) DAYS.set(locale, new Intl.DateTimeFormat(locale, { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" }));
  return DAYS.get(locale).format(at);
};
/// A month as the page's language writes it: "October 2026", "Oktober 2026".
const MONTHS = new Map();
const sinceSaid = (at) => {
  const locale = globalThis.brickworksLang?.locale || "en-GB";
  if (!MONTHS.has(locale)) MONTHS.set(locale, new Intl.DateTimeFormat(locale, { month: "long", year: "numeric", timeZone: "UTC" }));
  return MONTHS.get(locale).format(at);
};

/// A count is said once there is one: never "0 likes" (docs/SOCIAL.md).
/// Kept on the page, hidden, where web/follow.js counts it again.
const zero = (n) => (Number(n) ? "" : " hidden");

/// The row of numbers under a person's name: what their work earned and who
/// follows them, one kind of number, each said once there is one. Builds
/// finished of their models and remixes first, as the gallery's Top builds
/// weighs them. Each is the sum of what the cards say. Followers is
/// [data-followers], which web/follow.js counts again once somebody follows.
/// Words, not links (profilepolish): in a line that wraps on a phone a count
/// cannot be a finger's 44 points without spreading the head, and the tabs
/// under it and whom they follow further down are each a press away.
function numbersHtml(earned, about, follows) {
  const stat = (kind, n, one, many, extra = "") => `<li data-stat="${kind}"${extra}${zero(n)}>`
    + `<b>${escapeHtml(number(Number(n) || 0))}</b> <span>${escapeHtml(Number(n) === 1 ? one : many)}</span></li>`;
  const ready = follows && follows.ready;
  return `<ul class="numbers" aria-label="${asText(say("Their numbers"))}">`
    + stat("builds", earned?.builds, say("build finished"), say("builds finished"))
    + stat("remixes", earned?.remixes, say("remix"), say("remixes"))
    + stat("models", earned ? earned.models : about?.models, say("model"), say("models"))
    + stat("likes", earned ? earned.likes : about?.likes, say("like"), say("likes"))
    + (ready ? stat("followers", follows.followers, say("follower"), say("followers"), " data-followers") : "")
    + (ready ? stat("following", follows.following, say("following"), say("following")) : "")
    + "</ul>";
}

/// What a person earned here (docs/SOCIAL.md U13 and section 7): each
/// challenge their models won, then their level on each track of
/// supabase/achievements.sql ([levels], from achievement_levels), the
/// highest first. Before that file is applied ([levels] null), the five
/// marks of before, worked out from what their page shows: ten builds
/// finished of their models, a model marked Tested, their first model in
/// the gallery, their first photo of a real build. Nothing of a profile not
/// shown in public, as every other part of it (personOf: none under 13,
/// none taken out).
export function achievementsOf({ about, earned, built, wins, levels = null, founder = null }) {
  // A founding builder first, for good (supabase/founders.sql, api/_village.js).
  const out = Number.isInteger(founder) && founder >= 1 ? [{ id: "founder", name: say("Founding builder · no. {n}", { n: founder }),
    said: say("One of the first {n} builders to make something public on Brickworks", { n: FOUNDERS }) }] : [];
  out.push(...(wins || []).map((win) => ({ id: "won", name: wonSaid(win), model: win.model,
    said: `${win.name}: ${countedSaid(win.votes, "vote")}` })));
  if (Array.isArray(levels)) return [...out, ...levelAwards(levels)];
  if ((Number(earned?.builds) || 0) >= 10) {
    out.push({ id: "ten", name: say("Ten builds"), said: say("Their models were built to the last step ten times or more") });
  }
  if ((Number(earned?.tested) || 0) > 0) {
    out.push({ id: "tested", name: say("Tested"), said: say("A model of theirs is marked Tested: it stands at every step") });
  }
  if ((Number(earned ? earned.models : about?.models) || 0) > 0) {
    out.push({ id: "listed", name: say("First model listed"), said: say("They shared a model in the gallery with their name on it") });
  }
  if ((built || []).length > 0) {
    out.push({ id: "built", name: say("First build finished"),
      said: say("They posted a photo of their real build of a model in the gallery") });
  }
  return out;
}

/// [account]'s level on each track (supabase/achievements.sql
/// achievement_levels), test models counted with [tests]; null before the
/// file is applied.
async function levelsOf(account, tests) {
  try {
    const levels = await db("rpc/achievement_levels", { method: "POST", body: { account, tests } });
    return Array.isArray(levels) ? levels : [];
  } catch (trouble) {
    if (NOT_THERE.test(String(trouble?.message || ""))) return null;
    throw trouble;
  }
}

/// A set of photos of real builds: [photos] each with its model's name;
/// [by] says who built each, for the photos of a designer's models. Any
/// shape, so in columns (docs/SOCIAL.md D4).
function stripHtml(photos, { by = false } = {}) {
  const at = langAt();
  return photos.map((one) => `<figure class="build" id="photo-${escapeHtml(one.id)}"><a href="${at}/m/${escapeHtml(one.model)}#photo-${escapeHtml(one.id)}">`
    + `<img ${photoAttrs(one, "columns")} alt="${escapeHtml(say("A build of {name}", { name: one.model_name }))}" `
    + `width="${Number(one.width) || 1}" height="${Number(one.height) || 1}" loading="lazy" decoding="async"></a>`
    + `<figcaption>${one.words ? `<q>${escapeHtml(one.words)}</q>` : ""}<a href="${at}/m/${escapeHtml(one.model)}">${escapeHtml(one.model_name)}</a>`
    + `${by ? sayHtml(", built by {who}", { who: one.by ? `<a href="${at}/u/${escapeHtml(one.by.handle)}">${escapeHtml(one.by.name)}</a>`
      : asText(say("a builder")) }) : ""}`
    + "</figcaption></figure>").join("");
}

/// A profile's tabs, each a page of its own (?tab=): its work, its builds,
/// its lists, the sets they own and the models they liked, those two when
/// they chose to show them, each with its count once there is one.
const TABS = ["models", "builds", "lists", "sets", "likes"];
/// A tab's name, in the page's language.
function tabSaid(id) {
  return { models: say("Models"), builds: say("Builds"), lists: say("Lists"), sets: say("Collection"), likes: say("Likes") }[id];
}

/// What the Sets tab is asked for (?q=&theme=&decade=&size=&sort=): each
/// kept only when it is one, so an address made by hand asks nothing odd.
function ownedAsked(query = {}) {
  const text = (value, most) => String(value ?? "").replace(/[\u0000-\u001f\u007f]+/g, " ").trim().slice(0, most);
  const decade = /^(19[4-9]0|20[0-9]0)$/.test(String(query.decade || "")) ? String(query.decade) : "";
  return { q: text(query.q, 80), theme: text(query.theme, 120), decade,
    size: Object.hasOwn(OWNED_SIZES, String(query.size || "")) ? String(query.size) : "",
    sort: OWNED_SORTS.includes(String(query.sort || "")) ? String(query.sort) : "added" };
}

/// The sizes, as the Sets tab's filter says them.
function sizeSaid(id) {
  return { small: say("Under 200 parts"), medium: say("200 to 999 parts"), large: say("1,000 to 2,999 parts"),
    huge: say("3,000 parts or more") }[id];
}

/// The Sets tab (lists1): the sets they own, shown because they chose to
/// (profile_shows.owned): what they add up to, filters as a form that
/// works with no script (a GET of this page), and a page of the sets.
function ownedPanel({ owned, filters, at, person, query, pageHref, name }) {
  const option = (value, words, chosen) => `<option value="${escapeHtml(value)}"${value === chosen ? " selected" : ""}>${escapeHtml(words)}</option>`;
  const stat = (n, one, many) => `<li><b>${escapeHtml(number(n))}</b> ${escapeHtml(n === 1 ? say(one) : say(many))}</li>`;
  const themes = owned.themes.map(([theme]) => option(theme, themeSaid(theme), filters.theme)).join("");
  const decades = owned.decades.map(([decade]) => option(String(decade), say("{decade}s", { decade }), filters.decade)).join("");
  const sizes = Object.keys(OWNED_SIZES).map((id) => option(id, sizeSaid(id), filters.size)).join("");
  const sorts = [["added", say("Newest added")], ["year", say("Newest sets")], ["pieces", say("Most parts")], ["name", say("Name")]]
    .map(([id, words]) => option(id, words, filters.sort)).join("");
  const filtered = Boolean(filters.q || filters.theme || filters.decade || filters.size);
  const pager = pagerHtml({ id: "models", first: owned.page, shown: owned.cards.length, more: owned.more, total: owned.total,
    noun: ["set", "sets"], href: pageHref, source: "page", skeleton: skeletonHtml() });
  const top = owned.themes.slice(0, 3).map(([theme]) => themeSaid(theme));
  // Each card is drawn with no count (owned_qty 0): the counts are the
  // profile's owner's, and each visitor's own is asked by web/keep.js
  // (web/card.js haveHtml draws a count it is given, for one's own tab).
  return `<section class="owned-sets" aria-labelledby="owned-h">
    <h2 id="owned-h" class="visually-hidden">${sayHtml("The sets and minifigures {name} has", { name })}</h2>
    <ul class="owned-stats">${stat(owned.sets, "set", "sets")}${stat(owned.pieces, "part", "parts")}${owned.figs ? stat(owned.figs, "minifigure", "minifigures") : ""}${stat(owned.themes.length, "theme", "themes")}</ul>
    ${top.length ? `<p class="note">${asText(top.length === 1 ? say("Most of all: {a}.", { a: top[0] })
      : top.length === 2 ? say("Most of all: {a} and {b}.", { a: top[0], b: top[1] })
      : say("Most of all: {a}, {b} and {c}.", { a: top[0], b: top[1], c: top[2] }))}</p>` : ""}
    <form class="owned-filters" method="get" action="${at}/u/${escapeHtml(person.handle)}" role="search" aria-label="${asText(say("Their sets"))}">
      <input type="hidden" name="tab" value="sets">${query.tests ? '<input type="hidden" name="tests" value="1">' : ""}
      <label class="grow">${asText(say("Search"))}<input type="search" name="q" value="${escapeHtml(filters.q)}" placeholder="${asText(say("A name or a number"))}" maxlength="80"></label>
      <label>${asText(say("Theme"))}<select name="theme">${option("", say("Every theme"), filters.theme)}${themes}</select></label>
      <label>${asText(say("Year"))}<select name="decade">${option("", say("Any year"), filters.decade)}${decades}</select></label>
      <label>${asText(say("Size"))}<select name="size">${option("", say("Any size"), filters.size)}${sizes}</select></label>
      <label>${asText(say("Order"))}<select name="sort">${sorts}</select></label>
      <button class="cta ghost" type="submit">${asText(say("Show"))}</button>
    </form>
    ${owned.cards.length ? `${pager.earlier}
    <div class="models" id="models" data-models data-page="${owned.page}">${owned.cards.map((card, i) => cardHtml({ ...card, owned_qty: 0 }, { eager: i < 4 })).join("")}</div>
    ${pager.after}`
      : owned.page > 1 ? pastEnd(owned.page, pageHref)
      : filtered ? `<p class="state">${sayHtml("None of {name}’s sets is that. {all}.", { name,
        all: `<a class="link" href="${at}/u/${escapeHtml(person.handle)}?tab=sets${query.tests ? "&amp;tests=1" : ""}">${asText(say("Every set they own"))}</a>` })}</p>`
      : `<p class="state">${sayHtml("No sets yet. The sets {name} owns show here, as they chose.", { name })}</p>`}
  </section>`;
}

/// How many a list has, as [n] says, when it agrees with a page of it
/// ([at], [shown] on it, [more] after it): else -1, and the pager says only
/// which are shown. A profile's numbers are counted apart from its pages.
const agreed = (n, at, shown, more) => {
  const upTo = (at - 1) * PER_PAGE + shown;
  return Number.isInteger(n) && (more ? n > upTo : n === upTo) ? n : -1;
};

/// A page of a list past its end (a list grown shorter, or an address
/// made by hand): said, with the way to its first page.
function pastEnd(at, href) {
  return `<p class="state">${sayHtml("There is no page {n} here. {back}.", { n: escapeHtml(number(at)),
    back: `<a class="link" href="${escapeHtml(href(1))}">${asText(say("Back to the first page"))}</a>` })}</p>`;
}

/// /challenge?id=N (tools/deploy.sh): the challenge page with challenge
/// N's own title, words and picture in its head (api/_challenges.js
/// challengeHead); /de/challenge?id=N its German copy's. Its security
/// policy and the rest are the route's, the same as the page served alone.
async function challengePage(request, response) {
  const origin = originOf(request);
  const tests = testsAsked(request.query);
  const id = /^[1-9][0-9]{0,15}$/.test(String(request.query?.id || "")) ? Number(request.query.id) : null;
  const { html, missing, failed } = await challengePageHtml(origin, id, tests, String(request.query?.lang || "en"));
  const body = sayBeta(html, response.betaSaid);
  response.setHeader("Content-Type", "text/html; charset=utf-8");
  // Its reads failed: the page as it is, which fetches the challenge itself,
  // as an error the CDN stands in for with the page it kept (PAGE_CACHE's
  // stale-if-error), and keeps nowhere.
  if (failed) return unDrawn(response).end(body);
  // A month's or week's page is its head on the hub's file (its entries the
  // page asks for itself), so the CDN keeps it as a profile's: minutes, and
  // a day stale while it is drawn again (seoperfect: 30 s sent most crawler
  // reads of a challenge to the function). Nothing there is ever kept long.
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : id && !missing ? keptFor(request, PAGE_KEPT) : PAGE_CACHE);
  return response.status(missing ? 404 : 200).end(body);
}

/// /u/X: a person's page, the same for everybody it shows, the house's
/// too. Their avatar, name, handle, words, links and numbers, Follow, Share
/// and More; then a tab: Models (the ones they pinned, then every one, page
/// by page, by Top builds), Builds (photos of their real builds, and other
/// people's of their models) or Lists (their public lists), the first
/// that has something unless one is asked for. Whom they follow, when they
/// chose to show it; never who follows them. The designer's own numbers are
/// not in it: web/designs.js asks for them with their sign-in and puts them
/// in #designs-mine, so this page, which the CDN keeps, is the same for
/// everybody.
async function profilePage(request, response) {
  return withReads(await profileReads(request.query || {}), () => drawnProfile(request, response));
}

/// What a person's page reads, in one round trip (supabase/page_draws.sql
/// page_profile, pagedraw): its Models tab, whose 20-22 reads went one after
/// another six times. null for another tab, read as before.
async function profileReads(query) {
  const handle = String(query.handle || "").toLowerCase();
  if (!HANDLE.test(handle) || (query.tab !== undefined && query.tab !== "models")) return null;
  const number = Number(query.page ?? 1);
  const at = Number.isInteger(number) && number >= 1 && number <= MOST_PAGES ? number : 1;
  return drawReads("page_profile", { p_handle: handle, p_page: at, p_tests: testsAsked(query) });
}

async function drawnProfile(request, response) {
  const origin = originOf(request);
  const handle = String(request.query?.handle || "").toLowerCase();
  const tests = testsAsked(request.query);
  // In German, French or Spanish (/de/u/X); a language the site has no
  // words in is no page.
  const lang = String(request.query?.lang || "en");
  const words = lang === "en" ? null : siteWords(lang);
  if (lang !== "en" && !words) return html(response, 404, missingPage(origin, say("Nobody here has that handle")), { tests });
  const speak = (draw) => inLanguage(lang, words, draw);
  const person = await personOf(handle);
  if (!person) return html(response, 404, speak(() => missingPage(origin, say("Nobody here has that handle"), lang, words)), { tests });
  // ?tab=collections, the Lists tab's name until lists2a, still lands on it.
  const named = request.query?.tab === "collections" ? "lists" : request.query?.tab;
  const asked = TABS.includes(named) ? String(named) : "";
  const number = Number(request.query?.page ?? 1);
  const at = Number.isInteger(number) && number >= 1 && number <= MOST_PAGES ? number : 1;
  // Who they are and their models are what was asked for; the rest is
  // beside them, and one not read is null (orUnknown): the page says
  // nothing of it, never none.
  const unknown = (read) => orUnknown("people", read);
  const [shown, about, built, follows, following, designer, wins, shows, liked, levels, ownedOn, founder, noted] = await Promise.all([
    models(origin, { owner: person.account, tests, sort: "top" }, asked === "models" || !asked ? at : 1),
    unknown(db("rpc/profile_page", { method: "POST", body: { wanted: handle, tests } })),
    unknown(builtBy(origin, person, tests)),
    unknown(followsOf(handle)),
    unknown(followingOf(handle)),
    unknown(designerOf(origin, handle, tests)),
    unknown(winsBy(person.account, tests)),
    unknown(showsOf(person.account)),
    likedShown(person.account, tests),
    unknown(levelsOf(person.account, tests)),
    unknown(ownedShown(person.account)),
    founderOf(person.account),
    // The owner's note on this week's pick (supabase/pick_notes.sql, oneroom): said here when it is theirs.
    db("rpc/gallery_pick_note_now", { method: "POST", body: {} }).catch(() => null),
  ]);
  const picked = noted && noted.owner === person.account && ID.test(String(noted.model || "")) && typeof noted.note === "string" ? noted : null;
  // The sets they own, when they chose to show them (lists1): the page
  // asked of them on their tab, the first page's numbers on any other.
  const filters = ownedAsked(asked === "sets" ? request.query : {});
  const owned = ownedOn === true
    ? await unknown(ownedShowcase(person.account, { ...filters, page: asked === "sets" ? at : 1, withFigs: true })) : null;
  const showcase = (await unknown(showcaseOf(origin, person, shows, tests))) || { links: [], banner: null, pins: [] };
  // Their picture, and the faces of whom they follow, in one lookup.
  await withFaces([person, following]);
  const earned = designer && designer.ready && designer.models > 0 ? designer : null;
  // Their public lists, each with how many sets it holds beside its models
  // (lists1): a list of sets alone is "3 sets", never "0 models".
  const listed = (about?.collections || []).filter((list) => ID.test(String(list.id)));
  const setsIn = listed.length ? await unknown(setCounts(listed.map((list) => list.id), { models: false })) : null;
  const lists = listed.map((list) => ({ ...list, sets: setsIn?.get(list.id)?.sets ?? 0 }));
  const theirs = earned ? earned.photos : [];
  const counts = { models: Number(about?.models) || 0, builds: (built?.length ?? 0) + theirs.length, lists: lists.length,
    sets: owned?.unique ?? 0, likes: liked ?? 0 };
  // Likes and sets only when they chose to show them: else no tab, and
  // ?tab=likes is any other profile's first tab. And a tab known to hold
  // nothing is not offered (pagefinish): on somebody's page an empty Builds
  // or Lists was a dead end, one more address for a crawler with nothing on
  // it. One not read is offered, as "nothing" below says nothing of what was
  // not read. With nothing in any, Models alone, which says what will show
  // there. Your own page (/profile) keeps its empty tabs, each saying what
  // to do (web/profile.html).
  const read = { models: Boolean(about), builds: Array.isArray(built), lists: Boolean(about), sets: true, likes: true };
  const tabs = TABS.filter((id) => (id !== "likes" || liked !== null) && (id !== "sets" || owned !== null))
    .filter((id) => counts[id] > 0 || !read[id]);
  if (!tabs.length) tabs.push("models");
  // The tab asked for; else the first with something in it.
  const tab = (tabs.includes(asked) ? asked : "") || tabs.find((id) => counts[id] > 0) || tabs[0];
  // What the tab shows, each card with its faces and wins, before the page
  // is said in its language (inLanguage draws at once).
  await withFaces(showcase.pins);
  let cards = [];
  let likedAt = null;
  let covers = new Map();
  if (tab === "models") {
    cards = (await withWins(await withFaces(shown.models), tests))
      .map((card) => ({ ...card, comments: earned?.cards[card.id]?.comments ?? 0 }));
  } else if (tab === "likes") {
    likedAt = await likedPage(origin, person, at, tests);
    cards = likedAt ? await withWins(await withFaces(likedAt.models), tests) : [];
  } else if (tab === "lists" && lists.length) {
    covers = await coversOf(lists, tests);
  }
  return html(response, 200, speak(() => profileHtml(origin, { person, tests, asked, tab, tabs, counts, shown, about, built, theirs,
    follows, following, earned, wins, levels, founder, showcase, lists, cards, likedAt, covers, owned, filters, lang, words, picked })),
  { tests, kept: { request, account: person.account } });
}

/// A person's page as profilePage gathered it, said in [lang]: its links to
/// their pages, their models' and the people they follow in it too.
function profileHtml(origin, { person, tests, asked, tab, tabs, counts, shown, about, built, theirs, follows, following, earned,
  wins, levels, founder = null, showcase, lists, cards, likedAt, covers, owned = null, filters = ownedAsked(), lang, words, picked = null }) {
  const at = lang === "en" ? "" : `/${lang}`;
  const url = `${origin}${at}/u/${person.handle}`;
  // Its copies in each language, each naming the others; English for any other.
  const alternates = [["en", ""], ...SITE_LANGS.map((code) => [code, `/${code}`]), ["x-default", ""]]
    .map(([code, where]) => `<link rel="alternate" hreflang="${code}" href="${escapeHtml(`${origin}${where}/u/${person.handle}`)}">`)
    .join("\n");
  const query = (more) => {
    const said = new URLSearchParams(more);
    if (tests) said.set("tests", "1");
    const text = said.toString();
    return text ? `?${text}` : "";
  };
  const name = escapeHtml(person.name);
  const since = Date.parse(person.created_at || "");
  // Page n of a tab's list (web/pager.js): the tab said when it was asked.
  const pageHref = (which) => (n) => `${at}/u/${person.handle}${query({ ...(asked ? { tab: which } : {}), ...(n > 1 ? { page: n } : {}) })}`;
  let paged = "";

  // The head: who they are, what they said, where else they are, their
  // numbers, and what can be done here.
  const links = showcase.links.map((link) => `<li><a href="${escapeHtml(link.href)}" rel="ugc nofollow noopener" target="_blank">`
    + `${escapeHtml(link.said)}</a></li>`).join("");
  const more = `<details class="more-menu end"><summary class="icon-btn" aria-label="${asText(say("More"))}">${iconHtml("more")}</summary>`
    + `<div class="menu-list"><button type="button" data-report="${asText(say("this profile"))}" data-report-handle="${escapeHtml(person.handle)}" hidden>`
    + `${asText(say("Report it"))}</button>`
    // Block, for whoever is signed in and not them (web/follow.js shows it
    // once it knows, and says Unblock where they blocked them already).
    + `<button type="button" data-block="${escapeHtml(person.handle)}" data-block-name="${name}" hidden>`
    + `${asText(say("Block {name}", { name: person.name }))}</button>`
    + `<a href="${langAt()}/takedown">${asText(say("Takedown requests"))}</a></div></details>`;
  // The banner is its model's picture with nothing behind the model, on
  // the theme's own ground as a card's is (web/directory.css); the server
  // gives the picture itself for a model published before cut-outs. It
  // leads the page's work, as a model's picture leads its page (pagekit).
  const banner = showcase.banner ? `<div class="banner"><img src="/m/${showcase.banner}.cutout.png" alt="" width="1200" height="630" decoding="async"></div>` : "";
  // Who they are, across the page's top (profilepolish, the owner 12-28:
  // "more elegant and more organized"): their avatar; their name, one quiet
  // line of handle, role and since, their words, links and numbers and what
  // they earned; and Follow, the page's one yellow (Edit profile, for them),
  // Share and More at its end. Their work under it, the page's width. A region named for
  // them, as the aside was (a header in main is generic, and names nothing).
  const awards = awardsHtml(achievementsOf({ about, earned, built, wins, levels, founder }));
  const head = `<section class="profile-head" aria-label="${asText(say("About {name}", { name: person.name }))}">
  ${avatarHtml({ handle: person.handle, name: person.name, picture: person.picture }, { size: "huge" })}
  <div class="who">
    <h1>${name}</h1>
    <p class="handle">@${escapeHtml(person.handle)} · <span data-role>${earned ? asText(say("Designer")) : asText(say("Builder"))}</span>${Number.isFinite(since)
      ? ` · ${asText(say("building here since {when}", { when: sinceSaid(since) }))}` : ""}</p>
    ${person.bio ? `<p class="bio">${escapeHtml(person.bio)}</p>` : ""}
    ${links ? `<ul class="links" aria-label="${asText(say("Elsewhere"))}">${links}</ul>` : ""}
    ${numbersHtml(earned, about, follows)}
    ${awards}
    ${picked ? pickNoteHtml(picked.note, { className: "pick-note profile-note", lead: `${iconHtml("award")}${sayHtml("This week’s pick: {model}", {
      model: `<a href="${at}/m/${escapeHtml(picked.model)}">${escapeHtml(String(picked.name || say("a model of theirs")))}</a>` })}` }) : ""}
  </div>
  <div class="acts">
    ${follows && follows.ready ? `<p class="follow-line"><button type="button" class="cta follow"
      data-follow="${escapeHtml(person.handle)}" hidden>${asText(say("Follow"))}</button><span class="said" role="status"></span></p>
    <a class="cta ghost" href="${at}/profile?edit=1" data-edit-own hidden>${asText(say("Edit profile"))}</a>` : ""}
    ${iconButtonHtml({ icon: "share", name: say("Share"),
      attrs: `data-share="${escapeHtml(url)}" aria-haspopup="dialog" aria-controls="share-sheet" hidden` })}
    ${more}
  </div>
  </section>`;

  // Pinned: up to three of their models, in the order they chose.
  const pinned = showcase.pins.length ? `<section class="pinned" aria-labelledby="pinned-h"><h2 id="pinned-h">${asText(say("Pinned"))}</h2>
    <div class="models scroller" role="group" aria-labelledby="pinned-h">${showcase.pins.map((card) => cardHtml({ ...card, comments: earned?.cards[card.id]?.comments ?? 0 },
      { earned: Boolean(earned), eager: true })).join("")}</div></section>` : "";

  // The tab, and the cards on the page.
  let panel = "";
  const drawn = [...showcase.pins, ...cards];
  if (tab === "models") {
    const pager = pagerHtml({ id: "models", first: shown.page, shown: cards.length, more: shown.more,
      total: agreed(counts.models, shown.page, cards.length, shown.more), href: pageHref("models"), source: "page",
      skeleton: skeletonHtml() });
    paged = pagerLinks({ at: shown.page, more: shown.more, href: pageHref("models") });
    // Their best large: on the first page with nothing pinned (else what they
    // pinned leads, over the grid), the first by Top builds leads the grid at
    // twice a card's width and height, the whole row on a phone, built or
    // not and however few (directory.css .model.lead): a lone card at half
    // the width beside nothing read as unfinished (the lead's look, 12-28).
    const lead = shown.page === 1 && !showcase.pins.length && cards.length > 0;
    panel = cards.length ? `${pager.earlier}
    <div class="models${lead ? " led" : ""}" id="models" data-models data-page="${shown.page}">${cards.map((card, i) => cardHtml(card, {
      earned: Boolean(earned), eager: i < (showcase.pins.length ? 4 : FIRST_SCREEN), lead: lead && i === 0,
      sizes: lead && i === 0 ? "" : GRID_SIZES })).join("")}</div>
    ${pager.after}`
      : shown.page > 1 ? pastEnd(shown.page, pageHref("models"))
      : `<p class="obj-empty">${sayHtml("Nothing in the gallery yet. The models {name} shares in the gallery with their name show here.", { name })}</p>`;
  } else if (tab === "builds") {
    panel = counts.builds ? `${built?.length ? `<section class="builds-made" aria-labelledby="built-h"><h2 id="built-h">${sayHtml("Built by {name}", { name })}</h2>
      <p class="note">${asText(say("Photos of their real builds of models in the gallery."))}</p>
      <div class="build-grid">${stripHtml(built)}</div></section>` : ""}
    ${theirs.length ? `<section class="builds-of" aria-labelledby="built-of-h"><h2 id="built-of-h">${asText(say("Built by others"))}</h2>
      <p class="note">${sayHtml(earned.builders === 1 ? "One person posted photos of their real builds of {name}’s models."
        : "{n} people posted photos of their real builds of {name}’s models.", { n: escapeHtml(number(earned.builders)), name })}</p>
      <div class="build-grid">${stripHtml(theirs, { by: true })}</div></section>` : ""}`
      // Their own builds not read (null): not said to be none.
      : !built ? "" : `<p class="obj-empty">${sayHtml("No builds yet. Photos of real builds show here: the ones {name} posts of what they built, "
        + "and the ones other people post of {name}’s models.", { name })}</p>`;
  } else if (tab === "likes") {
    const pager = likedAt ? pagerHtml({ id: "models", first: likedAt.page, shown: cards.length, more: likedAt.more,
      total: agreed(counts.likes, likedAt.page, cards.length, likedAt.more), href: pageHref("likes"), source: "page",
      skeleton: skeletonHtml() }) : null;
    if (likedAt) paged = pagerLinks({ at: likedAt.page, more: likedAt.more, href: pageHref("likes") });
    panel = cards.length ? `<p class="note">${sayHtml("{name} chose to show the models they liked, newest first.", { name })}</p>
    ${pager.earlier}
    <div class="models" id="models" data-models data-page="${likedAt.page}">${cards.map((card, i) => cardHtml(card, { eager: i < 4, sizes: GRID_SIZES })).join("")}</div>
    ${pager.after}`
      : likedAt && likedAt.page > 1 ? pastEnd(likedAt.page, pageHref("likes"))
      : `<p class="obj-empty">${sayHtml("No likes yet. The models {name} likes in the gallery show here, as they chose.", { name })}</p>`;
  } else if (tab === "sets" && owned) {
    // Page n of their sets, as filtered.
    const setsHref = (n) => `${at}/u/${person.handle}${query({ tab: "sets", ...(filters.q ? { q: filters.q } : {}),
      ...(filters.theme ? { theme: filters.theme } : {}), ...(filters.decade ? { decade: filters.decade } : {}),
      ...(filters.size ? { size: filters.size } : {}), ...(filters.sort !== "added" ? { sort: filters.sort } : {}), ...(n > 1 ? { page: n } : {}) })}`;
    paged = pagerLinks({ at: owned.page, more: owned.more, href: setsHref });
    panel = ownedPanel({ owned, filters, at, person, query: { tests }, pageHref: setsHref, name });
    drawn.push(...owned.cards);
  } else {
    panel = lists.length ? `<div class="list-cards">${lists.map((list, i) => listCardHtml(list, covers, { eager: i < 4 })).join("")}</div>`
      : `<p class="obj-empty">${sayHtml("No lists yet. The lists {name} makes public show here.", { name })}</p>`;
  }
  // One section left (somebody new, or with models alone): its heading and
  // count, not a row of one tab that does nothing when pressed (pagefinish,
  // the lead's look). Two or more: the tabs.
  const tabsHtml = tabs.length === 1 ? `<h2 class="work-head" data-tab="${tabs[0]}">${asText(tabSaid(tabs[0]))}`
    + `${counts[tabs[0]] ? ` <span class="n">${escapeHtml(number(counts[tabs[0]]))}</span>` : ""}</h2>`
    : `<nav class="tabs obj-tabs" aria-label="${sayHtml("{name}’s work", { name })}">${tabs.map((id) =>
    `<a href="${at}/u/${escapeHtml(person.handle)}${escapeHtml(query({ tab: id }))}" data-tab="${id}"${id === tab ? ' aria-current="page"' : ""}>`
    + `${asText(tabSaid(id))}${counts[id] ? ` <span class="n">${escapeHtml(number(counts[id]))}</span>` : ""}</a>`).join("")}</nav>`;

  const main = `<div class="wrap wide person profile${earned ? " designer" : ""}${showcase.banner ? " bannered" : ""}" data-handle="${escapeHtml(person.handle)}">
  ${banner}
  ${head}
  <div class="live-now" data-live-now data-live-handle="${escapeHtml(person.handle)}" hidden></div>
  <div class="work" id="work">
  ${tabsHtml}
  <div class="tab-panel" data-panel="${tab}">${tab === "models" ? pinned : ""}${panel}</div>
  </div>
  <!-- Under the work, not over it: drawn for its designer alone once their
       sign-in is read, it moved the whole page down as it came (site273). -->
  <section class="designs" id="designs-mine" aria-label="${asText(say("Your models, as only you see them"))}" hidden></section>
  ${following?.length ? `<section class="follows" id="follows" aria-labelledby="follows-h"><h2 id="follows-h">${asText(say("Follows"))}</h2>
    <p class="note">${sayHtml("{name} chose to show whom they follow.", { name })}</p>
    <ul class="people-list">${following.map((one) => `<li><a class="person-row" href="${at}/u/${escapeHtml(one.handle)}">`
      + `${avatarHtml({ handle: one.handle, name: one.name, picture: one.picture })}<span class="names"><b>${escapeHtml(one.name)}</b>`
      + `<small>@${escapeHtml(one.handle)}</small></span></a></li>`).join("")}</ul></section>` : ""}
  ${counts.models ? `<!-- More like them (api/_alike.js): drawn by web/follow.js for whoever
       asks, never them nor whom they follow, and shown only once somebody is close. -->
  <section class="alike" id="alike" data-alike="${escapeHtml(person.handle)}" aria-labelledby="alike-h" hidden>
    <h2 id="alike-h">${sayHtml("More like {name}", { name })}</h2>
    <p class="note">${sayHtml("Designers whose models share the most with {name}’s: themes, tags and parts.", { name })}</p>
    <ul class="people-list" id="alike-people"></ul>
  </section>` : ""}
</div>
${shareSheetHtml({ url, name: person.name, text: say("{name} on Brickworks", { name: person.name }),
    about: say("Its link opens their page: their models, their builds and their lists."),
    image: showcase.banner ? `${origin}/m/${showcase.banner}.png` : shown.models[0]?.image || "" })}`;
  const told = earned
    ? say("{models} by {name}, {builds} finished and {remixes}: designed in Brickworks.", { models: countedSaid(earned.models, "model"),
      name: person.name, builds: countedSaid(earned.builds, "build"), remixes: countedSaid(earned.remixes, "remix", "remixes") })
    : about ? say("{models} by {name}, built in Brickworks and shared in its gallery.", { models: countedSaid(about.models ?? 0, "model"),
      name: person.name })
    // How many not read: no number said.
    : say("Its link opens their page: their models, their builds and their lists.");
  const picture = showcase.banner ? `${origin}/m/${showcase.banner}.png` : shown.models[0]?.image || "";
  // A page with nothing of theirs on it yet (no model, build, list or set:
  // a new account, a check's) is no page to find (seoperfect). Said only
  // once what they have was read: a page that could not read it says
  // nothing either way.
  const nothing = Boolean(about) && Array.isArray(built) && !counts.models && !counts.builds && !counts.lists && !counts.sets
    && !(earned && earned.models);
  return page(origin, {
    // The site's words after their name only where they fit (fitTitle).
    title: fitTitle([earned ? say("{name} (@{handle}) — a designer in Brickworks", { name: person.name, handle: person.handle })
      : say("{name} (@{handle}) — models built in Brickworks", { name: person.name, handle: person.handle }),
    say("{name} (@{handle})", { name: person.name, handle: person.handle })]),
    about: person.bio ? summary(person.bio) : told, robots: nothing ? "noindex" : "", type: "profile",
    url, image: picture, main, mine: true, cards: drawn, paged, lang, words, alternates, photos: tab === "builds",
    data: profileData(origin, { url, person, earned, about, follows, links: showcase.links }),
  });
}

/// The copies of a page the server makes at /[where] (c/X, collections),
/// each naming the others; English for any other language.
function alternatesOf(origin, where) {
  return [["en", ""], ...SITE_LANGS.map((code) => [code, `/${code}`]), ["x-default", ""]]
    .map(([code, at]) => `<link rel="alternate" hreflang="${code}" href="${escapeHtml(`${origin}${at}/${where}`)}">`).join("\n");
}

/// A page that moved, answered with a permanent redirect to where it is now,
/// its query kept, so every link anyone kept still lands (tools/deploy.sh's
/// routes send it here): /collections, the gallery's lists, is
/// /gallery-lists since lists2a (/lists is your own, web/lists.html), and
/// /de/collections /de/gallery-lists. Only the pages named in MOVED.
const MOVED = new Set(["gallery-lists"]);
function moved(request, response) {
  const to = String(request.query?.to || "");
  const lang = String(request.query?.lang || "");
  if (!MOVED.has(to) || (lang && !SITE_LANGS.includes(lang))) return response.status(404).json({ error: "nothing moved from there" });
  const kept = new URLSearchParams();
  for (const [key, value] of Object.entries(request.query || {})) {
    if (["op", "to", "lang"].includes(key)) continue;
    for (const one of Array.isArray(value) ? value : [value]) kept.append(key, String(one));
  }
  const query = kept.toString();
  response.setHeader("Location", `${lang ? `/${lang}` : ""}/${to}${query ? `?${query}` : ""}`);
  response.setHeader("Cache-Control", "public, max-age=3600, s-maxage=86400");
  return response.status(301).end();
}

/// /c/X: a public list's page, or with ?link=K a list shared by a link
/// whose key is K (supabase/lists_link.sql): the same page, kept by no
/// cache and no search engine, with no Follow, its links carrying the key.
/// A private one is not shown here to anybody; its owner sees it on /lists. Its head as a playlist's or a board's
/// is (docs/SOCIAL.md U11): its cover, up to four of its pictures (or the
/// one its owner chose), beside its name, whose it is, its words and
/// numbers, Follow, Share and More; then what is in it, sets and models
/// alike, in its owner's order or the last put in first (supabase/lists.sql).
/// How many follow it, never who; Follow is shown by web/follow.js once it
/// knows who is asking. In German, French or Spanish at /de/c/X and so on,
/// as a profile is: what its owner wrote as they wrote it. A wishlist is
/// a list like this, said to be one.
async function listPage(request, response) {
  return withReads(await listReads(request.query || {}), () => drawnList(request, response));
}

/// What a public list's page reads, in one round trip (supabase/page_draws.sql
/// page_list, pagedraw), whose 9-10 reads went one after another five times.
/// null for one opened by its link, read as before.
async function listReads(query) {
  const id = String(query.id || "");
  if (!ID.test(id) || query.link !== undefined) return null;
  const asked = Number(query.page ?? 1);
  const at = Number.isInteger(asked) && asked >= 1 && asked <= MOST_PAGES ? asked : 1;
  return drawReads("page_list", { p_list: id, p_page: at, p_tests: testsAsked(query) });
}

async function drawnList(request, response) {
  const origin = originOf(request);
  const id = String(request.query?.id || "");
  const tests = testsAsked(request.query);
  const lang = String(request.query?.lang || "en");
  const words = lang === "en" ? null : siteWords(lang);
  if (lang !== "en" && !words) return html(response, 404, missingPage(origin, say("There is no collection here")), { tests });
  const speak = (draw) => inLanguage(lang, words, draw);
  // Asked with a link's key: whatever is answered is kept by nobody.
  const unlisted = request.query?.link !== undefined;
  const link = LIST_LINK.test(String(request.query?.link || "")) ? String(request.query.link) : "";
  const list = await listShown(id, null, link);
  if (!list) return html(response, 404, speak(() => missingPage(origin, say("There is no list here"), lang, words)), { tests, unlisted });
  const asked = Number(request.query?.page ?? 1);
  const at = Number.isInteger(asked) && asked >= 1 && asked <= MOST_PAGES ? asked : 1;
  // What is in it is what was asked for; its cover and its follows are
  // beside it, and drawn as none when they cannot be read (orUnknown).
  // A list shared by a link cannot be followed: no Follow, no count.
  const [shown, covers, follows] = await Promise.all([
    itemsOf(origin, list, { mine: false, tests, page: at }),
    orUnknown("people", coversOf([list], tests)).then((found) => found || new Map()),
    list.by_link ? null : orUnknown("people", listFollowsOf(id)),
  ]);
  return html(response, 200, speak(() => listHtml(origin, { id, list, shown, covers, follows, at, tests, lang, words,
    link: list.by_link ? link : "" })), { tests, unlisted });
}

/// A list's page as listPage gathered it, said in [lang]; [link], the key
/// it was opened with when it is shared by a link.
function listHtml(origin, { id, list, shown, covers, follows, at, tests, lang, words, link = "" }) {
  const here = lang === "en" ? "" : `/${lang}`;
  const url = `${origin}${here}/c/${id}${link ? `?link=${link}` : ""}`;
  const cards = shown.items.map((item) => item.card);
  const wish = list.kind === "want";
  // Page n of what is in it (web/pager.js), with the key it was opened by.
  const pageHref = (n) => {
    const said = new URLSearchParams();
    if (link) said.set("link", link);
    if (n > 1) said.set("page", String(n));
    if (tests) said.set("tests", "1");
    return `${here}/c/${id}${said.size ? `?${said}` : ""}`;
  };
  const pager = pagerHtml({ id: "models", first: shown.page, shown: cards.length, more: shown.more, total: shown.total,
    href: pageHref, source: "page", skeleton: skeletonHtml() });
  const by = list.by ? `<a href="${here}/u/${escapeHtml(list.by.handle)}">${escapeHtml(list.by.name)}</a>` : asText(say("a Brickworks builder"));
  // The picture it is shared with: the one it leads with, else its first.
  const pictureOf = (card) => (card?.library?.picture ? `${origin}${card.library.picture}` : card?.image || "");
  const image = pictureOf(cards[0]);
  const updated = Date.parse(list.updated_at || "");
  const stat = (kind, n, one, many, extra = "") => `<li data-stat="${kind}"${extra}${zero(n)}>`
    + `<b>${escapeHtml(number(Number(n) || 0))}</b> <span>${escapeHtml(Number(n) === 1 ? one : many)}</span></li>`;
  const ready = follows && follows.ready;
  const more = `<details class="more-menu end"><summary class="icon-btn" aria-label="${asText(say("More"))}" title="${asText(say("More"))}">`
    + `${iconHtml("more")}</summary><div class="menu-list">`
    + `<a href="/api/people?op=list_csv&amp;id=${id}${link ? `&amp;link=${link}` : ""}" download data-list-csv>${asText(say("Download as CSV"))}</a>`
    + `<button type="button" data-report="${asText(say("this list"))}" `
    + `data-report-collection="${id}"${link ? ` data-report-link="${link}"` : ""} hidden>${asText(say("Report it"))}</button><a href="${langAt()}/takedown">${asText(say("Takedown requests"))}</a>`
    + "</div></details>";
  const counts = [shown.sets ? countedSaid(shown.sets, "set") : "", shown.models ? countedSaid(shown.models, "model") : ""]
    .filter(Boolean).join(", ") || countedSaid(0, "model");
  // An object's page (pagekit, site.css .obj-layout): what is in it, and
  // beside it the aside, its cover over its name, whose it is, its words,
  // numbers, Follow, Share and More (the CSV first in it, as a model's
  // Download is).
  const main = `<div class="wrap wide person list obj-page" data-id="${id}"${wish ? ' data-kind="want"' : ""}>
  <div class="obj-layout">
  <aside class="obj-aside list-card-aside list-head" aria-label="${asText(say("About {name}", { name: list.name }))}">
    <div class="cover">${mosaicHtml(covers.get(id) || [], { eager: true })}</div>
    <p class="eyebrow">${asText(wish ? say("Wishlist") : say("List"))}</p>
    <h1 class="obj-title"${list.name.length > 48 ? ` title="${escapeHtml(list.name)}"` : ""}>${escapeHtml(list.name)}</h1>
    <p class="handle">${Number.isFinite(updated) ? sayHtml("Made by {who} · updated {when}", { who: by, when: escapeHtml(daySaid(updated)) })
      : sayHtml("Made by {who}", { who: by })}</p>
    ${link ? `<p class="note unlisted-said">${asText(say("Shared with you by its link: it is not on their profile or in the gallery."))}</p>` : ""}
    ${list.description ? `<p class="bio">${escapeHtml(list.description)}</p>` : ""}
    <ul class="numbers" aria-label="${asText(say("Its numbers"))}">${shown.sets ? stat("sets", shown.sets, say("set"), say("sets")) : ""}${
      shown.models || !shown.sets ? stat("models", shown.models, say("model"), say("models")) : ""}${ready
      ? stat("followers", follows.followers, say("follower"), say("followers"), ` data-list-followers="${id}"`) : ""}</ul>
    <div class="acts">
      ${ready ? `<p class="follow-line"><button type="button" class="cta follow" data-follow-list="${id}" hidden>`
        + `${asText(say("Follow"))}</button><span class="said" role="status"></span></p>` : ""}
      ${iconButtonHtml({ icon: "share", name: say("Share"),
        attrs: `data-share="${escapeHtml(url)}" aria-haspopup="dialog" aria-controls="share-sheet" hidden` })}
      ${more}
    </div>
  </aside>
  <div class="obj-main">
  ${cards.length ? `${pager.earlier}
  <div class="models" id="models">${cards.map((card, i) => cardHtml(card, { eager: i < FIRST_SCREEN, sizes: GRID_SIZES })).join("")}</div>
  ${pager.after}`
    : at > 1 ? pastEnd(at, pageHref)
    : `<p class="obj-empty">${asText(say("Nothing in it is in the gallery just now. The models put in it show here once they are."))}</p>`}
  </div>
  </div>
</div>
${shareSheetHtml({ url, name: list.name, text: wish ? say("{name}: a wishlist on Brickworks", { name: list.name })
    : say("{name}, a list on Brickworks", { name: list.name }),
    about: wish ? say("Its link opens this wishlist: the sets they want, to give or to know.")
      : say("Its link opens this list: what is in it, and who made it."),
    image })}`;
  const about = list.description ? summary(list.description)
    : list.by ? say("{things} on Brickworks, in a list by {name}.", { things: counts, name: list.by.name })
      : say("{things} on Brickworks, in a builder's list.", { things: counts });
  // Opened by its link: nothing that would list it elsewhere (its other
  // languages' addresses, what a search engine reads) and noindex.
  return page(origin, {
    title: fitTitle([wish ? say("{name} — a wishlist on Brickworks", { name: list.name })
      : say("{name} — a list on Brickworks", { name: list.name }), wish ? say("{name} — a wishlist", { name: list.name })
      : say("{name} — a list", { name: list.name })]),
    // A list with nothing in the gallery, and a page past its end, is no
    // page to find (seoperfect).
    about, url, image, main, share: true, cards, robots: link ? "noindex, nofollow" : cards.length ? "" : "noindex",
    paged: pagerLinks({ at: shown.page, more: shown.more, href: pageHref }), lang, words,
    alternates: link ? "" : alternatesOf(origin, `c/${id}`),
    data: link ? "" : listData(origin, { url, here, list, about, image, updated, follows, cards }),
  });
}

/// The gallery's Collections tab (web/collections.js): the public
/// collections anyone may see, the way Printables lists its collections,
/// Rebrickable its MOC lists and Flickr its albums (walk256 W12,
/// supabase/collection_directory.sql), a page of DIRECTORY_PAGE as JSON:
/// what was put in last first, or the most followed (&sort=followed);
/// searched by &q= (supabase/collection_search.sql: searched false before
/// it is applied, and every one listed). Each with its cover (up to four of
/// its models' pictures) and whose, with their picture. A private
/// collection never; nor one with nothing in the gallery, which would be a
/// blank card.
async function collections(request, response) {
  const tests = testsAsked(request.query);
  const sort = request.query?.sort === "followed" ? "followed" : "recent";
  const page = pageOf(request.query || {});
  const listed = await directoryOf({ sort, page, tests, q: String(request.query?.q || "") });
  const rows = await withFaces(listed.rows);
  const covers = await coversOf(rows, tests);
  response.setHeader("Cache-Control", tests ? TESTS_CACHE : SHARED_CACHE);
  return response.status(200).json({ ready: listed.ready, searched: listed.searched, sort, page, total: listed.total,
    pages: Math.max(1, Math.ceil(listed.total / DIRECTORY_PAGE)),
    // How many sets and models each holds (supabase/lists.sql list_directory;
    // models alone from a database before it).
    collections: rows.map((list) => ({ id: list.id, name: String(list.name || ""), count: Number(list.count) || 0,
      ...(list.sets === undefined ? {} : { sets: Number(list.sets) || 0, models: Number(list.models) || 0 }),
      followers: Number(list.followers) || 0, by: list.by || null, covers: covers.get(list.id) || [] })) });
}

async function handler(request, response) {
  if (request.method === "OPTIONS") {
    return response.status(204)
      .setHeader("Access-Control-Allow-Origin", "*")
      .setHeader("Access-Control-Allow-Headers", "content-type, authorization")
      .setHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
      .end();
  }
  response.setHeader("Access-Control-Allow-Origin", "*");
  const op = String(request.query?.op || "");
  // An old address sent on asks nothing of the database: /collections was a
  // static page, so it lands on Lists wherever the directory is not set up.
  if (op === "moved" && (request.method === "GET" || request.method === "HEAD")) return moved(request, response);
  if (!dbConfigured()) return response.status(503).json({ error: "the directory is not set up on this deployment" });
  try {
    // HEAD as GET, its body left off by the server.
    if (request.method === "GET" || request.method === "HEAD") {
      // A page: what it says of the beta, for its strip (api/_settings.js sayBeta).
      if (["page", "challenge_page", "list_page", "talk_page"].includes(op)) response.betaSaid = await betaSaid(request);
      if (op === "me") return await me(request, response);
      if (op === "profile") return await profile(request, response);
      if (op === "page") return await profilePage(request, response);
      if (op === "challenge_page") return await challengePage(request, response);
      if (op === "likes") return await likes(request, response);
      if (op === "avatar") return await avatarServe(request, response);
      if (op === "moulds") return await ownMoulds(request, response);
      if (op === "mould") return await mouldServe(request, response);
      if (op === "marks") return await marks(request, response);
      if (op === "favourites") return await favourites(request, response);
      if (op === "collection") return await collection(request, response);
      if (op === "list_page") return await listPage(request, response);
      if (op === "collections") return await collections(request, response);
      if (op === "comments") return await listComments(request, response);
      if (op === "photos") return await photos(request, response);
      if (op === "photo_file") return await photoServe(request, response);
      if (op === "builds") return await builds(request, response);
      if (op === "follows") return await getFollows(request, response);
      if (op === "list_follows") return await getListFollows(request, response);
      if (op === "following") return await getFollowing(request, response);
      if (op === "alike") return await alike(request, response);
      if (op === "people_find") return await peopleFind(request, response);
      if (op === "blocks") return await getBlocks(request, response);
      if (op === "feed") return await feed(request, response, { origin: originOf(request) });
      if (op === "latest") return await latest(request, response, { origin: originOf(request) });
      if (op === "feed_count") return await feedCount(request, response);
      if (op === "notifications") return await notifications(request, response, { origin: "" });
      if (op === "notification_prefs") return await notificationPrefs(request, response);
      if (op === "responses_mail") return await responsesMail(request, response);
      if (op === "digest_stop") return await digestStop(request, response);
      if (op === "studio_start") return await studioStart(request, response, { origin: "" });
      if (op === "designs") return await designs(request, response, { origin: originOf(request) });
      if (op === "challenge") return await challenge(request, response, { origin: originOf(request) });
      if (op === "challenge_card") return await challengeCard(request, response, { origin: originOf(request) });
      if (op === "challenge_entry") return await challengeEntry(request, response);
      if (op === "challenge_rules") return await challengeRules(request, response, { origin: originOf(request) });
      if (op === "prompt_of") return await promptOfAnswer(request, response, { origin: originOf(request) });
      // Your lists (api/_mylists.js, supabase/lists.sql).
      if (op === "keeps") return await keeps(request, response, { origin: originOf(request) });
      if (op === "lists") return await yourLists(request, response, { origin: originOf(request) });
      if (op === "my_collection") return await myCollection(request, response);
      if (op === "list_items") return await listItems(request, response, { origin: originOf(request) });
      if (op === "list_csv") return await listCsv(request, response, { origin: originOf(request) });
      // A news mail's unsubscribe opened in a browser: to Settings, which asks.
      if (op === "news_unsubscribe") return await newsUnsubscribe(request, response);
      // A picture the owner put in a mail (/mail/p/NAME, api/_mail_desk.js).
      if (op === "mail_picture") return await mailPicture(request, response);
      // Talk, the builders' forum (api/_talk.js, supabase/talk.sql).
      if (op === "talk_page") return await talkPage(request, response, { origin: originOf(request) });
      if (op === "talk") return await talkList(request, response);
      if (op === "talk_thread") return await talkThread(request, response, { origin: originOf(request) });
      if (op === "talk_latest") return await talkLatest(request, response);
      if (op === "talk_rss") return await talkRss(request, response, { origin: originOf(request) });
      if (op === "talk_sitemap") return await talkSitemap(response, originOf(request));
      if (op === "challenge_sitemap") return await challengeSitemap(response, originOf(request));
      if (op === "talk_model") return await talkModel(request, response);
      if (op === "talk_photo") return await talkPhoto(request, response);
      if (op === "talk_asks") return await talkAsks(request, response);
      if (op === "talk_set_asks") return await talkSetAsks(request, response);
      // This device's pushes (api/_push.js).
      if (op === "push") return await pushState(request, response);
    } else if (request.method === "POST") {
      if (op === "photo_start") return await photoStart(request, response);
      if (op === "photo") return await photoKeep(request, response);
      if (op === "photo_hide") return await photoHide(request, response);
      if (op === "profile") return await saveProfile(request, response);
      if (op === "showcase") return await saveShowcase(request, response);
      if (op === "avatar") return await saveAvatar(request, response);
      if (op === "avatar_remove") return await dropOwnAvatar(request, response);
      if (op === "mould") return await saveMould(request, response);
      if (op === "mould_remove") return await dropMould(request, response);
      if (op === "likes_choice") return await saveLikesChoice(request, response);
      if (op === "like") return await toggle(request, response, "model_likes");
      if (op === "favourite") return await toggle(request, response, "model_favourites");
      if (op === "collection") return await saveList(request, response);
      if (op === "uncollection") return await dropList(request, response);
      if (op === "collect") return await collect(request, response);
      if (op === "report") return await report(request, response);
      if (op === "digest") return await knock(request, response);
      if (op === "comment") return await addComment(request, response, { origin: originOf(request) });
      if (op === "reply") return await addReply(request, response, { origin: originOf(request) });
      if (op === "pin") return await addPin(request, response, { origin: originOf(request) });
      if (op === "pin_resolve") return await resolvePin(request, response);
      if (op === "comment_change") return await changeComment(request, response);
      if (op === "comments_open") return await setCommentsOpen(request, response);
      if (op === "mail") return await chooseMail(request, response);
      if (op === "news") return await chooseNews(request, response);
      if (op === "news_unsubscribe") return await newsUnsubscribe(request, response);
      if (op === "push") return await pushChoose(request, response);
      if (op === "push_send") return await pushSend(request, response);
      if (op === "follow") return await follow(request, response);
      if (op === "list_follow") return await listFollow(request, response);
      if (op === "follow_choice") return await followChoice(request, response);
      if (op === "block") return await setBlock(request, response);
      if (op === "notifications_read") return await notificationsRead(request, response);
      // Done, mute and what you hear of where (supabase/notification_prefs.sql).
      if (op === "notifications_done") return await notificationsDone(request, response);
      if (op === "notification_mute") return await notificationMute(request, response);
      if (op === "notification_prefs") return await chooseNotification(request, response);
      if (op === "responses_mail") return await responsesMail(request, response);
      if (op === "digest_stop") return await digestStop(request, response);
      if (op === "enter") return await enter(request, response);
      if (op === "withdraw") return await withdraw(request, response);
      if (op === "vote") return await vote(request, response);
      if (op === "keep") return await keep(request, response);
      if (op === "list_order") return await listOrder(request, response);
      if (op === "list_link") return await listLink(request, response, { origin: originOf(request) });
      if (op === "import_preview") return await importPreview(request, response);
      if (op === "owned_choice") return await ownedChoice(request, response);
      if (op === "talk_start") return await talkStart(request, response, { origin: originOf(request) });
      if (op === "talk_reply") return await talkReply(request, response, { origin: originOf(request) });
      if (op === "talk_ask") return await talkAsk(request, response, { origin: originOf(request) });
      if (op === "talk_set_ask") return await talkSetAsk(request, response, { origin: originOf(request) });
      if (op === "talk_change") return await talkChange(request, response, { origin: originOf(request) });
      if (op === "talk_follow") return await talkFollow(request, response);
      if (op === "talk_read") return await talkRead(request, response);
      if (op === "talk_answer") return await talkAnswer(request, response);
      if (op === "talk_view") return await talkView(request, response);
      if (op === "talk_photo_start") return await talkPhotoStart(request, response);
    } else {
      return response.status(405).json({ error: "GET or POST" });
    }
    return response.status(400).json({ error: `unknown op ${op}` });
  } catch (trouble) {
    if (trouble instanceof AuthError || trouble instanceof Refusal || trouble instanceof Unacceptable
        || trouble instanceof BuildRefusal || trouble instanceof AvatarRefusal || trouble instanceof MouldRefusal) {
      // A mould's refusal says what kind it is too, for the studio to say
      // in its own words, in the person's language.
      return response.status(trouble.status).json(trouble instanceof MouldRefusal
        ? { error: trouble.message, code: trouble.code } : { error: trouble.message });
    }
    console.error("people:", trouble.message);
    // A page's draw that failed among them: kept by nobody, so the CDN gives
    // the copy it kept (unDrawn).
    return unDrawn(response, 502).json({ error: "Brickworks could not reach its storage just now. Try again in a minute." });
  }
}

// Each 5xx kept for the owner's server-errors notification (api/_noted.js).
export default noted("people", handler);
