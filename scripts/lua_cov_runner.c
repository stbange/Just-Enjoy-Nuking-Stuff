/* Tiny LuaJIT 5.1 line-coverage & unit test runner for game Lua scripts (MIT) */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include <luajit.h>

#define MAX_LINES 8192

static bool g_active[MAX_LINES];
static int  g_hits[MAX_LINES];
static char g_target[512];

static void mark_proto_lines(lua_State *L) {
    if (!lua_isfunction(L, -1) || lua_iscfunction(L, -1)) return;
    lua_Debug ar;
    lua_pushvalue(L, -1);
    if (lua_getinfo(L, ">SL", &ar)) {
        if (ar.source && ar.source[0] == '@' && strstr(ar.source + 1, g_target) && lua_istable(L, -1)) {
            lua_pushnil(L);
            while (lua_next(L, -2) != 0) {
                if (lua_isnumber(L, -2)) {
                    int ln = (int)lua_tointeger(L, -2);
                    if (ln > 0 && ln < MAX_LINES) g_active[ln] = true;
                }
                lua_pop(L, 1);
            }
        }
        if (lua_istable(L, -1)) lua_pop(L, 1);
    }
}

static void mark_table_fns(lua_State *L, int idx, int depth) {
    if (depth > 4 || !lua_istable(L, idx)) return;
    lua_pushnil(L);
    while (lua_next(L, idx < 0 ? idx - 1 : idx) != 0) {
        if (lua_isfunction(L, -1) && !lua_iscfunction(L, -1)) {
            mark_proto_lines(L);
        } else if (lua_istable(L, -1) && depth < 3) {
            mark_table_fns(L, -1, depth + 1);
        }
        lua_pop(L, 1);
    }
}

static void line_hook(lua_State *L, lua_Debug *ar) {
    if (ar->event != LUA_HOOKLINE || ar->currentline <= 0 || ar->currentline >= MAX_LINES) return;
    if (lua_getinfo(L, "S", ar) && ar->source && ar->source[0] == '@' && strstr(ar->source + 1, g_target)) {
        g_active[ar->currentline] = true;
        g_hits[ar->currentline]++;
    }
}

static int l_mark_fn(lua_State *L) {
    mark_proto_lines(L);
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr, "Usage: %s <target_lua> <unit_suite_lua> <out_lcov_info>\n", argv[0]);
        return 2;
    }
    snprintf(g_target, sizeof(g_target), "%s", argv[1]);
    const char *suite = argv[2];
    const char *out_info = argv[3];

    lua_State *L = luaL_newstate();
    luaL_openlibs(L);
    luaJIT_setmode(L, 0, LUAJIT_MODE_ENGINE | LUAJIT_MODE_OFF);
    lua_pushcfunction(L, l_mark_fn);
    lua_setglobal(L, "__cov_mark");
    lua_pushstring(L, g_target);
    lua_setglobal(L, "__cov_target");
    lua_sethook(L, line_hook, LUA_MASKLINE, 0);

    if (luaL_dofile(L, suite) != 0) {
        fprintf(stderr, "[UNIT FAIL] %s\n", lua_tostring(L, -1));
        lua_close(L);
        return 1;
    }

    /* Walk globals + game.api so every declared Lua function in target has its executable lines recorded */
    lua_getglobal(L, "_G");
    mark_table_fns(L, -1, 0);
    lua_pop(L, 1);

    FILE *fp = fopen(out_info, "w");
    if (!fp) {
        perror("fopen");
        lua_close(L);
        return 1;
    }
    fprintf(fp, "TN:jens_game_lua\nSF:%s\n", g_target);
    for (int i = 1; i < MAX_LINES; i++) {
        if (g_active[i]) fprintf(fp, "DA:%d,%d\n", i, g_hits[i]);
    }
    fprintf(fp, "end_of_record\n");
    fclose(fp);
    lua_close(L);
    printf("[UNIT PASS] Executed %s -> %s\n", suite, out_info);
    return 0;
}
