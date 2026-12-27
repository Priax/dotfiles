#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <wayland-client.h>
#include <xkbcommon/xkbcommon.h>
#include "virtual-keyboard.h"
static struct zwp_virtual_keyboard_manager_v1 *m; static struct wl_seat *seat; static struct wl_display *d;
static struct zwp_virtual_keyboard_v1 *k; static struct xkb_state *st; static int t;
static void g(void *x, struct wl_registry *r, uint32_t n, const char *i, uint32_t v) {
  if (!strcmp(i, zwp_virtual_keyboard_manager_v1_interface.name)) m = wl_registry_bind(r, n, &zwp_virtual_keyboard_manager_v1_interface, 1);
  if (!strcmp(i, "wl_seat")) seat = wl_registry_bind(r, n, &wl_seat_interface, 1);
}
static void gr(void *x, struct wl_registry *r, uint32_t n) {}
static const struct wl_registry_listener l = { g, gr };
static void touche(int c, int p) {
  zwp_virtual_keyboard_v1_key(k, t += 10, c, p); xkb_state_update_key(st, c + 8, p ? XKB_KEY_DOWN : XKB_KEY_UP);
  zwp_virtual_keyboard_v1_modifiers(k, xkb_state_serialize_mods(st, XKB_STATE_MODS_DEPRESSED), xkb_state_serialize_mods(st, XKB_STATE_MODS_LATCHED), xkb_state_serialize_mods(st, XKB_STATE_MODS_LOCKED), 0);
  wl_display_roundtrip(d); usleep(30000);
}
int main(void) {
  d = wl_display_connect(NULL); if (!d) return 1;
  wl_registry_add_listener(wl_display_get_registry(d), &l, NULL); wl_display_roundtrip(d);
  k = zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(m, seat);
  struct xkb_rule_names n = { .layout = "fr", .variant = "oss" };
  struct xkb_keymap *km = xkb_keymap_new_from_names(xkb_context_new(0), &n, 0); if (!km) return 2;
  char *s = xkb_keymap_get_as_string(km, XKB_KEYMAP_FORMAT_TEXT_V1); size_t z = strlen(s) + 1;
  int f = memfd_create("k", 0); if (write(f, s, z) != (ssize_t)z) return 3;
  zwp_virtual_keyboard_v1_keymap(k, 1, f, z); st = xkb_state_new(km); wl_display_roundtrip(d); usleep(300000);
  touche(69, 1); touche(69, 0);
  char b[128];
  while (fgets(b, sizeof b, stdin)) {
    int c[8], q = 0; for (char *p = strtok(b, " \n"); p; p = strtok(NULL, " \n")) sscanf(p, "%d", &c[q++]);
    for (int i = 0; i < q; i++) touche(c[i], 1);
    for (int i = q; i--;) touche(c[i], 0);
    puts("ok"); fflush(stdout);
  }
}
