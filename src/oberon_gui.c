/* ============================================================================
 * oberon_gui.c — DLL glue entre le FFI Oberon et SDL2 + Nuklear.
 *
 * Objectif : exposer une API 100 % "entier/pointeur 64 bits, retour RAX",
 * SANS callback C→Oberon, compatible avec les limitations du FFI d'Oberon
 * (voir docs/FFI.md §4 dans le projet oberon).
 *
 * Toutes les fonctions sont exportees avec le prefixe OG_.
 * Convention : int = code retour / booleen (0 = non, 1 = oui), 0 = OK pour Init.
 * Les chaines sont des char* C (cote Oberon : SYSTEM.CSTR).
 * Les couleurs sont des entiers 32 bits 0xRRGGBBAA.
 * Les "VAR" Oberon sont passees par pointeur (long long* ou char*).
 *
 * Compilation Windows (winlibs MinGW) :
 *   gcc -shared -O2 -o oberon_gui.dll src/oberon_gui.c \
 *     -I"C:/Local/Tools/SDL2/include/SDL2" -I"C:/Local/Tools/Nuklear" \
 *     -I"C:/Local/Tools/Nuklear/demo/sdl_renderer" \
 *     -L"C:/Local/Tools/SDL2/lib" -lSDL2 -mwindows \
 *     -luser32 -lgdi32 -lwinmm -limm32 -lole32 -loleaut32 -lversion -luuid -lshell32
 *
 * Compilation Linux :
 *   gcc -shared -fPIC -O2 -o liboberon_gui.so src/oberon_gui.c \
 *     $(sdl2-config --cflags) -I nuklear -I nuklear/demo/sdl_renderer $(sdl2-config --libs)
 * ==========================================================================*/

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <stdarg.h>
#include <string.h>
#include <math.h>
#include <assert.h>
#include <limits.h>
#include <time.h>

#define SDL_MAIN_HANDLED
#include <SDL.h>

#define NK_INCLUDE_FIXED_TYPES
#define NK_INCLUDE_STANDARD_IO
#define NK_INCLUDE_STANDARD_VARARGS
#define NK_INCLUDE_DEFAULT_ALLOCATOR
#define NK_INCLUDE_VERTEX_BUFFER_OUTPUT
#define NK_INCLUDE_FONT_BAKING
#define NK_INCLUDE_DEFAULT_FONT
#define NK_IMPLEMENTATION
#define NK_SDL_RENDERER_IMPLEMENTATION
#include "nuklear.h"
#include "nuklear_sdl_renderer.h"

/* --- portabilite des exports --------------------------------------------- */
#if defined(_WIN32)
  #define OG_EXPORT __declspec(dllexport)
#else
  #define OG_EXPORT __attribute__((visibility("default")))
#endif

/* --- etat global ---------------------------------------------------------- */
static SDL_Window*   g_win  = NULL;
static SDL_Renderer* g_ren  = NULL;
static struct nk_context* g_ctx = NULL;
static struct nk_colorf   g_bg  = {0.10f, 0.18f, 0.24f, 1.0f};
static int g_should_close = 0;

/* ============================================================================
 * Cycle de vie
 * ==========================================================================*/

OG_EXPORT int OG_Init(int width, int height, const char* title)
{
    SDL_SetMainReady();
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_TIMER) != 0) return 1;

    g_win = SDL_CreateWindow(title ? title : "Oberon",
                             SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
                             width, height,
                             SDL_WINDOW_SHOWN | SDL_WINDOW_RESIZABLE);
    if (!g_win) { SDL_Quit(); return 2; }

    g_ren = SDL_CreateRenderer(g_win, -1,
                               SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
    if (!g_ren) /* fallback software (headless, VM, etc.) */
        g_ren = SDL_CreateRenderer(g_win, -1, SDL_RENDERER_SOFTWARE);
    if (!g_ren) { SDL_DestroyWindow(g_win); SDL_Quit(); return 3; }

    g_ctx = nk_sdl_init(g_win, g_ren);
    if (!g_ctx) { SDL_DestroyRenderer(g_ren); SDL_DestroyWindow(g_win); SDL_Quit(); return 4; }

    {
        struct nk_font_atlas* atlas = NULL;
        nk_sdl_font_stash_begin(&atlas);
        nk_sdl_font_stash_end();
    }
    g_should_close = 0;
    return 0;
}

OG_EXPORT void OG_Shutdown(void)
{
    if (g_ctx) { nk_sdl_shutdown(); g_ctx = NULL; }
    if (g_ren) { SDL_DestroyRenderer(g_ren); g_ren = NULL; }
    if (g_win) { SDL_DestroyWindow(g_win); g_win = NULL; }
    SDL_Quit();
}

/* 1 si l'utilisateur a demande la fermeture (SDL_QUIT ou bouton fermer) */
OG_EXPORT int OG_ShouldClose(void) { return g_should_close; }

/* ============================================================================
 * Boucle de frame : a appeler une fois par iteration de la boucle principale
 * ==========================================================================*/

OG_EXPORT void OG_BeginFrame(void)
{
    SDL_Event e;
    if (!g_ctx) return;
    nk_input_begin(g_ctx);
    while (SDL_PollEvent(&e)) {
        if (e.type == SDL_QUIT) g_should_close = 1;
        nk_sdl_handle_event(&e);
    }
    nk_input_end(g_ctx);
}

OG_EXPORT void OG_EndFrame(void)
{
    if (!g_ctx || !g_ren) return;
    SDL_SetRenderDrawColor(g_ren,
        (Uint8)(g_bg.r * 255), (Uint8)(g_bg.g * 255), (Uint8)(g_bg.b * 255), 255);
    SDL_RenderClear(g_ren);
    nk_sdl_render(NK_ANTI_ALIASING_ON);
    SDL_RenderPresent(g_ren);
}

/* Couleur de fond, entier 0xRRGGBBAA */
OG_EXPORT void OG_SetBgColor(unsigned int rgba)
{
    g_bg.r = ((rgba >> 24) & 0xFF) / 255.0f;
    g_bg.g = ((rgba >> 16) & 0xFF) / 255.0f;
    g_bg.b = ((rgba >>  8) & 0xFF) / 255.0f;
    g_bg.a = ((rgba      ) & 0xFF) / 255.0f;
}

/* ============================================================================
 * Fenetres Nuklear
 * flags : combinaison de NK_WINDOW_* (BORDER=1, MOVABLE=2, SCALABLE=4,
 *         CLOSABLE=8, MINIMIZABLE=16, NO_SCROLLBAR=32, TITLE=64)
 * Retourne 1 si la fenetre est visible (non reduite), 0 sinon.
 * ==========================================================================*/

OG_EXPORT int OG_WindowBegin(const char* name, int x, int y, int w, int h, int flags)
{
    if (!g_ctx) return 0;
    return nk_begin(g_ctx, name ? name : "", nk_rect((float)x, (float)y, (float)w, (float)h),
                    (nk_flags)flags) ? 1 : 0;
}

OG_EXPORT void OG_WindowEnd(void)
{
    if (g_ctx) nk_end(g_ctx);
}

/* ============================================================================
 * Layout
 * ==========================================================================*/

OG_EXPORT void OG_LayoutRowStatic(int height, int itemWidth, int cols)
{
    if (g_ctx) nk_layout_row_static(g_ctx, (float)height, itemWidth, cols);
}

OG_EXPORT void OG_Spacing(int cols)
{
    if (g_ctx) nk_spacing(g_ctx, cols);
}

/* Ligne dynamique : Begin(h) puis Push(w) avant chaque widget, puis End().
 * Permet de mettre plusieurs labels de largeurs differentes sur UNE ligne. */
OG_EXPORT void OG_LayoutRowBegin(int height, int cols)
{
    /* cols = nombre de widgets de la ligne : l'espace utilisable est
     * width - padding - spacing*(cols-1), donc un cols trop grand reduit
     * la largeur allouee a chaque widget. */
    if (g_ctx) nk_layout_row_begin(g_ctx, NK_DYNAMIC, (float)height, cols);
}

OG_EXPORT void OG_LayoutRowPush(int width)
{
    /* En NK_DYNAMIC, nk_layout_row_push attend une RATIO (0..1) de la largeur
     * de la zone de contenu, pas des pixels : on convertit. */
    if (g_ctx) {
        struct nk_rect r = nk_window_get_content_region(g_ctx);
        float ratio = (r.w > 0) ? (float)width / r.w : 0.0f;
        nk_layout_row_push(g_ctx, ratio);
    }
}

OG_EXPORT void OG_LayoutRowEnd(void)
{
    if (g_ctx) nk_layout_row_end(g_ctx);
}

/* ============================================================================
 * Widgets
 * ==========================================================================*/

/* Bouton : retourne 1 si clique cette frame */
OG_EXPORT int OG_Button(const char* label)
{
    if (!g_ctx) return 0;
    return nk_button_label(g_ctx, label ? label : "") ? 1 : 0;
}

OG_EXPORT void OG_Label(const char* text)
{
    if (g_ctx) nk_label_colored(g_ctx, text ? text : "", NK_TEXT_LEFT, nk_rgb(255,255,255));
}

/* Texte colore, couleur 0xRRGGBBAA */
OG_EXPORT void OG_LabelColored(const char* text, unsigned int rgba)
{
    if (!g_ctx) return;
    nk_label_colored(g_ctx, text ? text : "", NK_TEXT_LEFT,
        nk_rgba((rgba>>24)&0xFF, (rgba>>16)&0xFF, (rgba>>8)&0xFF, rgba&0xFF));
}

/* Case a cocher. checkedPtr = adresse d'un LONGINT Oberon (0/1).
 * Propage la valeur dans *checkedPtr. Retourne 1 UNIQUEMENT si la valeur
 * a change cette frame (clic), 0 sinon. */
OG_EXPORT int OG_Checkbox(const char* label, long long* checkedPtr)
{
    int v, changed;
    if (!g_ctx || !checkedPtr) return 0;
    v = (*checkedPtr != 0) ? 1 : 0;
    changed = nk_checkbox_label(g_ctx, label ? label : "", &v) ? 1 : 0;
    *checkedPtr = (long long)v;
    return changed;
}

/* Slider entier. valPtr = adresse d'un LONGINT. Retourne 1 si modifie. */
OG_EXPORT int OG_SliderInt(const char* label, int min, int max, long long* valPtr, int step)
{
    int v, changed;
    if (!g_ctx || !valPtr) return 0;
    v = (int)(*valPtr);
    changed = nk_slider_int(g_ctx, min, &v, max, step) ? 1 : 0;
    *valPtr = (long long)v;
    return changed;
}

/* Barre de progression : value / max. modifiable=1 → draggable a la souris
 * (la valeur modifiee est ecrite dans *valuePtr). */
OG_EXPORT void OG_Progress(unsigned long long* valuePtr, unsigned long long max, int modifiable)
{
    nk_size cur;
    if (!g_ctx || !valuePtr) return;
    cur = (nk_size)(*valuePtr);
    nk_progress(g_ctx, &cur, (nk_size)(max ? max : 1), modifiable ? 1 : 0);
    *valuePtr = (unsigned long long)cur;
}

/* Champ de texte. bufPtr = adresse d'un ARRAY OF CHAR Oberon (modifie in-place).
 * bufSize = taille du tableau en octets.
 * Retourne 1 UNIQUEMENT si le contenu a change depuis le dernier appel. */
static char g_lastEdit[1024];
static int g_editInit = 0;
OG_EXPORT int OG_EditString(char* bufPtr, int bufSize)
{
    nk_flags f;
    int changed;
    if (!g_ctx || !bufPtr || bufSize <= 1) return 0;
    f = nk_edit_string_zero_terminated(g_ctx, NK_EDIT_FIELD, bufPtr, bufSize - 1, nk_filter_default);
    if (!g_editInit) { changed = 0; g_editInit = 1; }
    else changed = (strncmp(bufPtr, g_lastEdit, sizeof(g_lastEdit)) != 0) ? 1 : 0;
    if (bufSize < (int)sizeof(g_lastEdit))
        memcpy(g_lastEdit, bufPtr, bufSize), g_lastEdit[bufSize] = 0;
    else {
        memcpy(g_lastEdit, bufPtr, sizeof(g_lastEdit) - 1);
        g_lastEdit[sizeof(g_lastEdit) - 1] = 0;
    }
    return changed;
}

/* Editeur de texte MULTILIGNE (NK_EDIT_BOX : multiligne + selection + copier/coller + tab).
 * bufPtr = buffer C, modifie in-place. Retourne 1 si le contenu a change. */
OG_EXPORT int OG_TextEdit(char* bufPtr, int bufSize)
{
    nk_flags f;
    int changed;
    if (!g_ctx || !bufPtr || bufSize <= 1) return 0;
    f = nk_edit_string_zero_terminated(g_ctx, NK_EDIT_BOX, bufPtr, bufSize - 1, nk_filter_default);
    if (!g_editInit) { changed = 0; g_editInit = 1; }
    else changed = (strncmp(bufPtr, g_lastEdit, sizeof(g_lastEdit)) != 0) ? 1 : 0;
    if (bufSize < (int)sizeof(g_lastEdit))
        memcpy(g_lastEdit, bufPtr, bufSize), g_lastEdit[bufSize] = 0;
    else {
        memcpy(g_lastEdit, bufPtr, sizeof(g_lastEdit) - 1);
        g_lastEdit[sizeof(g_lastEdit) - 1] = 0;
    }
    return changed;
}

/* Largeur en pixels d'un texte avec la font courante (pour LayoutRowPush). */
OG_EXPORT int OG_TextWidth(const char* text)
{
    if (!g_ctx || !g_ctx->style.font || !text) return 0;
    return (int)g_ctx->style.font->width(g_ctx->style.font->userdata,
                                         g_ctx->style.font->height, text, (int)strlen(text));
}

/* Label multiligne (retours a la ligne affiches, texte wrappe). */
OG_EXPORT void OG_LabelWrap(const char* text)
{
    if (g_ctx) nk_label_wrap(g_ctx, text ? text : "");
}

/* Fenetre racine plein ecran : la menubar Nuklear exige d'etre appelee
 * a l'interieur d'une fenetre (ctx->current). A appeler en premier dans la
 * frame, avant OG_MenuBarBegin. */
static int g_rootW = 0, g_rootH = 0;
OG_EXPORT int OG_RootBegin(int w, int h)
{
    if (!g_ctx) return 0;
    g_rootW = w; g_rootH = h;
    return nk_begin(g_ctx, "##root", nk_rect(0, 0, (float)w, (float)h),
                    NK_WINDOW_NO_SCROLLBAR | NK_WINDOW_BACKGROUND) ? 1 : 0;
}

OG_EXPORT void OG_RootEnd(void)
{
    if (g_ctx) nk_end(g_ctx);
}

/* ---- listing de repertoire (Windows: FindFirstFileA) ----------------------
 * Remplit outBuf avec les noms separes par '\n' (dirs avec '/' final).
 * Retourne le nombre d'entrees, 0 si erreur. */
#if defined(_WIN32)
#include <windows.h>
OG_EXPORT int OG_ListDir(const char* path, char* outBuf, int bufSize)
{
    WIN32_FIND_DATAA fd;
    HANDLE h;
    int n = 0, len = 0;
    char pattern[1024];
    if (!path || !outBuf || bufSize <= 0) return 0;
    snprintf(pattern, sizeof(pattern), "%s\\*", path);
    h = FindFirstFileA(pattern, &fd);
    if (h == INVALID_HANDLE_VALUE) return 0;
    do {
        int isDir = (fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0;
        int wlen;
        if (strcmp(fd.cFileName, ".") == 0 || strcmp(fd.cFileName, "..") == 0) continue;
        wlen = (int)strlen(fd.cFileName) + (isDir ? 1 : 0);
        if (len + wlen + 1 < bufSize) {
            strcpy(outBuf + len, fd.cFileName);
            len += (int)strlen(fd.cFileName);
            if (isDir) outBuf[len++] = '/';
            outBuf[len++] = '\n';
            n++;
        }
    } while (FindNextFileA(h, &fd));
    FindClose(h);
    outBuf[len] = 0;
    return n;
}
#else
#include <dirent.h>
OG_EXPORT int OG_ListDir(const char* path, char* outBuf, int bufSize)
{
    DIR* d = opendir(path ? path : ".");
    struct dirent* e;
    int n = 0, len = 0;
    if (!d || !outBuf || bufSize <= 0) return 0;
    while ((e = readdir(d))) {
        int isDir = (e->d_type == DT_DIR);
        int wlen = (int)strlen(e->d_name) + (isDir ? 1 : 0);
        if (strcmp(e->d_name, ".") == 0 || strcmp(e->d_name, "..") == 0) continue;
        if (len + wlen + 1 < bufSize) {
            strcpy(outBuf + len, e->d_name);
            len += (int)strlen(e->d_name);
            if (isDir) outBuf[len++] = '/';
            outBuf[len++] = '\n';
            n++;
        }
    }
    closedir(d);
    outBuf[len] = 0;
    return n;
}
#endif

/* Item selectionnable (liste de fichiers...) : retourne 1 si clique cette frame */
OG_EXPORT int OG_Selectable(const char* label, int selected)
{
    nk_bool v;
    if (!g_ctx) return 0;
    v = (nk_bool)selected;
    return nk_selectable_label(g_ctx, label ? label : "", NK_TEXT_LEFT, &v) ? 1 : 0;
}

/* Groupe scrollable : row de hauteur fixe puis groupe (nk_group_begin n'a pas
 * de parametre de hauteur, il prend celle de la row courante). */
OG_EXPORT int OG_GroupBegin(const char* title, int height)
{
    struct nk_rect r;
    if (!g_ctx) return 0;
    r = nk_window_get_content_region(g_ctx);
    nk_layout_row_static(g_ctx, (float)height, (int)r.w, 1);
    return nk_group_begin(g_ctx, title ? title : "", NK_WINDOW_BORDER) ? 1 : 0;
}

OG_EXPORT void OG_GroupEnd(void)
{
    if (g_ctx) nk_group_end(g_ctx);
}

/* ---- barre de menus -------------------------------------------------------
 * A appeler juste apres OG_BeginFrame, AVANT les fenetres :
 *   OG_MenuBarBegin();
 *   if (OG_MenuBegin("Fichier", 120, 100)) {
 *       if (OG_MenuItem("Nouveau")) ...
 *       OG_MenuEnd();
 *   }
 *   OG_MenuBarEnd();
 * OG_MenuBegin retourne 1 si le menu est ouvert cette frame.
 * OG_MenuItem retourne 1 uniquement dans la frame du clic. */
OG_EXPORT void OG_MenuBarBegin(void)
{
    /* une SEULE row pour toute la menubar : les menus se suivent horizontalement */
    if (g_ctx) {
        nk_menubar_begin(g_ctx);
        nk_layout_row_begin(g_ctx, NK_STATIC, 25, 16);
    }
}

OG_EXPORT void OG_MenuBarEnd(void)
{
    if (g_ctx) {
        nk_layout_row_end(g_ctx);
        nk_menubar_end(g_ctx);
    }
}

OG_EXPORT int OG_MenuBegin(const char* label, int w, int h)
{
    int open;
    if (!g_ctx) return 0;
    nk_layout_row_push(g_ctx, 80);  /* largeur fixe du bouton de menu */
    open = nk_menu_begin_label(g_ctx, label ? label : "", NK_TEXT_LEFT, nk_vec2((float)w, (float)h)) ? 1 : 0;
    if (open) nk_layout_row_dynamic(g_ctx, 25, 1);  /* row pour les items du popup (cf. demo overview.c) */
    return open;
}

OG_EXPORT int OG_MenuItem(const char* label)
{
    if (!g_ctx) return 0;
    return nk_menu_item_label(g_ctx, label ? label : "", NK_TEXT_LEFT) ? 1 : 0;
}

OG_EXPORT void OG_MenuEnd(void)
{
    if (g_ctx) nk_menu_end(g_ctx);  /* nk_menu_end ferme aussi la row du popup */
}

/* Combo box. itemsCsv = "item1\nitem2\nitem3" (separateur \n).
 * selectedPtr = adresse d'un LONGINT contenant l'index courant.
 * w, h = taille du popup. Retourne 1 si le popup est ouvert. */
OG_EXPORT int OG_ComboBegin(const char* itemsCsv, long long* selectedPtr, int w, int h)
{
    const char* sel = "";
    char buf[256];
    int idx = 0, selIdx;
    if (!g_ctx || !itemsCsv || !selectedPtr) return 0;
    selIdx = (int)(*selectedPtr);
    /* extrait l'item selIdx de la liste \n-separee */
    {
        const char* p = itemsCsv;
        while (idx < selIdx && *p) { if (*p == '\n') idx++; p++; }
        if (*p && *p != '\n') {
            int i = 0;
            while (p[i] && p[i] != '\n' && i < 255) { buf[i] = p[i]; i++; }
            buf[i] = 0;
            sel = buf;
        }
    }
    return nk_combo_begin_label(g_ctx, sel, nk_vec2((float)w, (float)h)) ? 1 : 0;
}

/* Item de combo. Si clique, *selectedPtr = index et retourne 1. */
OG_EXPORT int OG_ComboItem(const char* label, int index, long long* selectedPtr)
{
    if (!g_ctx) return 0;
    if (nk_combo_item_label(g_ctx, label ? label : "", NK_TEXT_LEFT)) {
        if (selectedPtr) *selectedPtr = (long long)index;
        return 1;
    }
    return 0;
}

OG_EXPORT void OG_ComboEnd(void)
{
    if (g_ctx) nk_combo_end(g_ctx);
}

/* DEBUG temporaire : dump du framebuffer en PPM apres EndFrame */
OG_EXPORT int OG_DumpFrame(const char* path)
{
    SDL_Surface* big;
    FILE* f;
    int x, y, w, h;
    if (!g_ren) return 1;
    SDL_GetRendererOutputSize(g_ren, &w, &h);
    big = SDL_CreateRGBSurfaceWithFormat(0, w, h, 32, SDL_PIXELFORMAT_RGB24);
    if (!big) return 2;
    if (SDL_RenderReadPixels(g_ren, NULL, SDL_PIXELFORMAT_RGB24, big->pixels, big->pitch) != 0) {
        SDL_FreeSurface(big); return 3;
    }
    f = fopen(path, "wb");
    if (!f) { SDL_FreeSurface(big); return 4; }
    fprintf(f, "P6\n%d %d\n255\n", w, h);
    for (y = 0; y < h; y++)
        for (x = 0; x < w; x++) {
            Uint8* p = (Uint8*)big->pixels + y * big->pitch + x * 3;
            fputc(p[0], f); fputc(p[1], f); fputc(p[2], f);
        }
    fclose(f);
    SDL_FreeSurface(big);
    return 0;
}
