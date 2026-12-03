// Times put in order as times, never as text (web/time-order.js), for the
// functions. In a checkout this passes web/time-order.js through; a
// deployment has no web/ beside its functions, so tools/package_api.sh puts
// web/time-order.js here in its place.
export * from "../web/time-order.js";
